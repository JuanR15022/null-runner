"""Cliente mínimo de ElevenLabs para las voces de NULL//RUNNER (copia del de VECTOR ZERO v1.6, mismo comportamiento) (solo biblioteca estándar: urllib).

- La clave NUNCA se escribe, se imprime ni se guarda: se lee en cada ejecución del entorno de usuario de Windows
  (clave Environment de HKCU, donde la deja 'setx ELEVENLABS_API_KEY'), porque setx no llega a los procesos ya abiertos.
- Caché por hash (texto, voz, modelo, ajustes, formato, semilla y toma) en tools/voces/cache_elevenlabs/ (fuera de git):
  lo ya pagado no se vuelve a pedir.
- Reintentos con espera creciente ante 429 y ante 5xx o cortes en consultas GET.
- Presupuesto: antes de un lote se consulta GET /v1/user/subscription y se rechaza lo que deje menos de la reserva
  (10 % de la cuota del mes). Nunca compra créditos ni cambia el plan (no existe código que lo haga).
- Registro de créditos por lote en tools/voces/elevenlabs_creditos.jsonl (sin secretos).

Endpoints usados (documentación oficial leída el 1 dic 2026): POST /v1/text-to-speech/{voice_id}?output_format=...,
GET /v1/user/subscription, POST /v1/text-to-voice/design, POST /v1/text-to-voice, GET /v2/voices.
"""
from __future__ import annotations

import base64
import datetime
import http.client
import hashlib
import json
import math
import os
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

DIR_VOCES = Path(__file__).resolve().parent
DIR_CACHE = DIR_VOCES / "cache_elevenlabs"
REGISTRO = DIR_VOCES / "elevenlabs_creditos.jsonl"
BASE = "https://api.elevenlabs.io"
NOMBRE_CLAVE = "ELEVENLABS_API_KEY"
RESERVA_PCT = 10.0
# Licencia: predeterminadas de ElevenLabs ("premade") o creadas con Voice Design en esta cuenta ("generated").
CATEGORIAS_PERMITIDAS = frozenset({"premade", "generated"})



def es_mp3(audio: bytes) -> bool:
    """Firma MP3: tras la etiqueta ID3 (si la hay) tiene que empezar una trama MPEG; una ID3 sola no es audio."""
    inicio = 0
    if audio[:3] == b"ID3" and len(audio) >= 10:
        tam = (audio[6] & 0x7F) << 21 | (audio[7] & 0x7F) << 14 | (audio[8] & 0x7F) << 7 | (audio[9] & 0x7F)
        inicio = 10 + tam + (10 if audio[5] & 0x10 else 0)
    return len(audio) >= inicio + 4 and audio[inicio] == 0xFF and (audio[inicio + 1] & 0xE0) == 0xE0

class ErrorElevenLabs(Exception):
    """Error de la API ya sin datos sensibles (nunca lleva la clave)."""

    def __init__(self, estado: int, mensaje: str):
        super().__init__(f"ElevenLabs {estado}: {mensaje}")
        self.estado = estado
        self.mensaje = mensaje


class SinPresupuesto(Exception):
    pass


class LoteOcupado(SinPresupuesto):
    """Otro lote local está gastando de la misma cuenta: la reserva se comprueba con un solo lote a la vez."""


def comprobar_tope(costo: int, tope: int | None) -> None:
    if tope is not None and costo > tope:
        raise SinPresupuesto(f"el lote cuesta ~{costo} créditos y el tope pedido es {tope}")


def ruta_cerrojo_cuenta() -> Path:
    """Un solo cerrojo por PC para la cuenta de ElevenLabs, compartido por VECTOR ZERO y NULL//RUNNER (fuera de los
    repos): dos lotes de proyectos distintos no pueden aprobar el mismo saldo y comerse juntos la reserva."""
    return Path(os.environ.get("LOCALAPPDATA") or Path.home()) / "elevenlabs-voces" / "lote.lock"


class CerrojoLote:
    """Cerrojo de archivo para que solo corra un lote de pago a la vez en este PC (dos lotes podrían aprobar el mismo
    saldo y comerse la reserva). Lo suelta el sistema si el proceso muere, así que nunca queda pegado."""

    def __init__(self, ruta: Path | None = None):
        self.ruta = ruta or ruta_cerrojo_cuenta()
        self._f = None

    def __enter__(self):
        self.ruta.parent.mkdir(parents=True, exist_ok=True)
        f = open(self.ruta, "a+b")
        try:
            if os.name == "nt":
                import msvcrt
                f.seek(0)
                msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
            else:
                import fcntl
                fcntl.flock(f.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError:
            f.close()
            raise LoteOcupado("ya hay otro lote de ElevenLabs corriendo en este PC; espera a que termine")
        self._f = f
        return self

    def __exit__(self, *_):
        if self._f is not None:
            try:
                if os.name == "nt":
                    import msvcrt
                    self._f.seek(0)
                    msvcrt.locking(self._f.fileno(), msvcrt.LK_UNLCK, 1)
            except OSError:
                pass
            self._f.close()
            self._f = None
        return False


def leer_clave() -> str:
    """La clave del entorno de usuario de Windows (registro) o, si no, del entorno del proceso. "" si no está."""
    if os.name == "nt":
        try:
            import winreg
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Environment") as k:
                valor, _ = winreg.QueryValueEx(k, NOMBRE_CLAVE)
                if str(valor).strip():
                    return str(valor).strip()
        except OSError:
            pass
    return os.environ.get(NOMBRE_CLAVE, "").strip()


class _SinRedireccion(urllib.request.HTTPRedirectHandler):
    """Nunca sigue una redirección: urllib reenviaría la cabecera xi-api-key a otro host."""

    def redirect_request(self, *args, **kwargs):
        return None


_ABRIDOR = urllib.request.build_opener(_SinRedireccion)


def _transporte_urllib(metodo: str, url: str, cabeceras: dict, cuerpo: bytes | None, espera: float):
    """Devuelve (estado, cabeceras en minúscula, cuerpo). No lanza por estados HTTP de error."""
    peticion = urllib.request.Request(url, data=cuerpo, method=metodo, headers=cabeceras)
    try:
        with _ABRIDOR.open(peticion, timeout=espera) as r:
            return r.status, {k.lower(): v for k, v in r.headers.items()}, r.read()
    except urllib.error.HTTPError as e:
        return e.code, {k.lower(): v for k, v in (e.headers or {}).items()}, e.read()


def estado_incierto(estado: int) -> bool:
    """Una petición de escritura pudo completarse antes de este error."""
    return estado in (408, 409) or estado >= 500


def hash_peticion(texto: str, voice_id: str, modelo: str, ajustes: dict, formato: str, semilla: int | None,
                  extra: dict | None = None) -> str:
    datos = {"texto": texto, "voz": voice_id, "modelo": modelo, "ajustes": ajustes, "formato": formato,
             "semilla": semilla, "extra": extra or {}}
    return hashlib.sha256(json.dumps(datos, sort_keys=True, ensure_ascii=False).encode("utf-8")).hexdigest()


def _parece_audio(audio: bytes, formato: str) -> bool:
    """Firma mínima del formato pedido (MP3: etiqueta ID3 o sincronía de trama MPEG)."""
    if formato.startswith("mp3"):
        return es_mp3(audio)
    return True


def _fecha_renovacion(valor) -> str:
    """Dato informativo: una fecha ilegible o fuera de rango no puede impedir registrar un cobro."""
    try:
        return datetime.datetime.fromtimestamp(int(valor)).strftime("%Y-%m-%d") if valor else "?"
    except (OSError, OverflowError, ValueError, TypeError):
        return "?"


class Cliente:
    def __init__(self, clave: str | None = None, transporte=None, dormir=time.sleep, cache: Path | None = None,
                 registro: Path | None = None, reintentos: int = 6, sin_red: bool = False):
        self._clave = leer_clave() if clave is None else clave
        self._transporte = transporte or _transporte_urllib
        self._dormir = dormir
        self.cache = cache or DIR_CACHE
        self.registro = registro or REGISTRO
        self.reintentos = reintentos
        self.sin_red = sin_red
        # Contadores del lote en curso.
        self.peticiones = 0
        self.peticiones_con_coste = 0
        self.de_cache = 0
        self.caracteres_pagados = 0
        self.creditos_cabecera = 0
        self.reintentos_hechos = 0
        self.cobros_inciertos = 0

    def __repr__(self) -> str:  # nunca muestra la clave
        return f"Cliente(clave={'sí' if self._clave else 'no'})"

    def hay_clave(self) -> bool:
        return bool(self._clave)

    # --- HTTP ---------------------------------------------------------------------------------------------------
    def pedir(self, metodo: str, ruta: str, cuerpo: dict | None = None, consulta: dict | None = None,
              espera: float = 180.0, *, marca: Path | None = None) -> tuple[dict, bytes]:
        if self.sin_red:
            raise ErrorElevenLabs(0, "modo --sin-red: esta petición no está en la caché")
        if not self._clave:
            raise ErrorElevenLabs(0, f"falta {NOMBRE_CLAVE} (Juan la guarda con setx; ver docs/VOCES.md)")
        url = BASE + ruta + ("?" + urllib.parse.urlencode(consulta) if consulta else "")
        cabeceras = {"xi-api-key": self._clave, "accept": "*/*", "user-agent": "generar-voces/1.0"}
        datos = None
        if cuerpo is not None:
            datos = json.dumps(cuerpo, ensure_ascii=False).encode("utf-8")
            cabeceras["content-type"] = "application/json"
        pausa = 2.0
        ultimo = ""
        for intento in range(self.reintentos + 1):
            if marca is not None:
                # Justo antes del envío, una vez superadas todas las validaciones locales.
                # Si el proceso muere durante la petición, queda constancia del posible cobro.
                marca.parent.mkdir(parents=True, exist_ok=True)
                marca.write_text("en vuelo", encoding="utf-8")
            try:
                estado, cab, contenido = self._transporte(metodo, url, cabeceras, datos, espera)
            except (urllib.error.URLError, TimeoutError, ConnectionError, http.client.HTTPException, OSError) as e:
                # También una respuesta truncada (IncompleteRead): el servidor pudo procesar y cobrar un POST.
                estado, cab, contenido = 599, {}, str(getattr(e, "reason", e)).encode("utf-8", "replace")
            except BaseException:
                if metodo == "POST":  # Ctrl+C esperando la respuesta: el servidor pudo cobrar; queda como cobro incierto
                    self.cobros_inciertos += 1
                raise
            if 200 <= estado < 300:
                return cab, contenido
            if marca is not None and 300 <= estado < 500 and not estado_incierto(estado):
                marca.unlink(missing_ok=True)
            ultimo = self._detalle(contenido)
            # Un POST cobra (o crea una voz) en el servidor: tras un 5xx o un corte no se sabe si ya se cobró, así que
            # solo se repite ante 429 (rechazado antes de procesar). Los GET se repiten también ante 5xx y cortes.
            reintentable = estado == 429 or (metodo == "GET" and estado >= 500)
            if metodo == "POST" and estado_incierto(estado):
                # El servidor pudo procesar (y cobrar) la petición antes de fallar: queda constancia, no se repite sola.
                self.cobros_inciertos += 1
                try:
                    self.registro.parent.mkdir(parents=True, exist_ok=True)
                    with open(self.registro, "a", encoding="utf-8") as f:
                        f.write(json.dumps({"fecha": datetime.datetime.now().isoformat(timespec="seconds"),
                                            "aviso": "cobro_incierto", "ruta": ruta, "estado": estado}) + "\n")
                except OSError:
                    pass
            if not reintentable or intento == self.reintentos:
                accion = {
                    401: f"Autenticación rechazada. Revisa {NOMBRE_CLAVE} en docs/VOCES.md.",
                    402: "Saldo insuficiente. Revisa la suscripción y los créditos disponibles.",
                    403: "Acceso denegado. Revisa los permisos de la clave para esta operación.",
                    408: "La petición agotó su tiempo de espera.",
                    409: "La API reportó un conflicto para esta petición.",
                    429: "Límite de peticiones alcanzado. Espera antes de reanudar.",
                    599: "Se cortó la conexión con ElevenLabs.",
                }.get(estado, "El servidor de ElevenLabs falló." if estado >= 500 else "")
                if metodo == "POST" and estado_incierto(estado):
                    accion += " Comprueba si se procesó antes de repetir."
                raise ErrorElevenLabs(estado, f"{accion} {ultimo}".strip())
            try:
                indicada = float(cab.get("retry-after", "")) if cab.get("retry-after") else 0.0
            except ValueError:
                indicada = 0.0
            self.reintentos_hechos += 1
            self._dormir(min(120.0, max(pausa, indicada)))
            pausa = min(60.0, pausa * 2.0)
        raise ErrorElevenLabs(0, ultimo)

    def _detalle(self, contenido: bytes) -> str:
        texto = contenido.decode("utf-8", "replace")
        if self._clave:  # la clave se oculta ANTES de recortar: un recorte no puede dejar un trozo visible
            texto = texto.replace(self._clave, "***")
        texto = texto[:600]
        try:
            d = json.loads(texto).get("detail", texto)
            if isinstance(d, dict):
                texto = f"{d.get('status', '')}: {d.get('message', '')}".strip(": ")
            else:
                texto = json.dumps(d, ensure_ascii=False)[:600]
        except (ValueError, AttributeError):
            pass
        # Por si un intermediario devolviera la cabecera en el cuerpo: la clave no sale nunca en un mensaje.
        return texto.replace(self._clave, "***") if self._clave else texto

    # --- Cuenta -------------------------------------------------------------------------------------------------
    def suscripcion(self) -> dict:
        _, contenido = self.pedir("GET", "/v1/user/subscription", espera=30.0)
        return self.objeto_json(contenido, "suscripción")

    @staticmethod
    def objeto_json(contenido: bytes, origen: str) -> dict:
        try:
            datos = json.loads(contenido.decode("utf-8"))
        except ValueError:
            raise ErrorElevenLabs(200, f"la respuesta de {origen} no es JSON válido") from None
        if not isinstance(datos, dict):
            raise ErrorElevenLabs(200, f"la respuesta de {origen} debe ser un objeto JSON")
        return datos

    @staticmethod
    def resumen_suscripcion(s: dict) -> dict:
        # Una respuesta mal formada (null, lista, sin cuota) no se toma como saldo cero: se rechaza con ValueError y
        # quien llama registra el gasto con el saldo final desconocido.
        if not isinstance(s, dict):
            raise ValueError("respuesta de suscripción no es un objeto")
        cuota = s.get("character_limit")
        usados_api = s.get("character_count")
        if not all(isinstance(v, int) and not isinstance(v, bool) and v >= 0 for v in (cuota, usados_api)):
            raise ValueError("respuesta de suscripción sin character_limit/character_count válidos")
        plan = s.get("tier")
        if not isinstance(plan, str) or not plan.strip():
            raise ValueError("respuesta de suscripción sin plan (tier) válido")
        limite = int(cuota)
        usados = int(usados_api)
        reserva = int(math.ceil(limite * RESERVA_PCT / 100.0))
        renueva = s.get("next_character_count_reset_unix")
        return {
            "plan": plan,
            "estado": s.get("status", "?"),
            "limite": limite,
            "usados": usados,
            "libres": max(0, limite - usados),
            "reserva": reserva,
            "gastables": max(0, limite - usados - reserva),
            "renueva": _fecha_renovacion(renueva),
            "voces_usadas": s.get("voice_slots_used"),
            "voces_limite": s.get("voice_limit"),
        }

    def comprobar_presupuesto(self, costo: int, tope: int | None = None) -> dict:
        """Lanza SinPresupuesto si 'costo' créditos dejarían menos de la reserva (o pasan del tope del lote)."""
        comprobar_tope(costo, tope)
        r = self.resumen_suscripcion(self.suscripcion())
        if str(r.get("plan", "")).strip().lower() in ("free", "", "?"):
            raise SinPresupuesto("la cuenta está en el plan gratis o desconocido: sin uso comercial, no se genera nada")
        if costo > r["gastables"]:
            raise SinPresupuesto(f"el lote cuesta ~{costo} créditos y solo se pueden gastar {r['gastables']} "
                                 f"(libres {r['libres']}, reserva {r['reserva']})")
        return r

    # --- Texto a voz ---------------------------------------------------------------------------------------------
    def en_cache(self, h: str) -> bool:
        """Misma regla que tts(): un archivo vacío no cuenta como pagado."""
        archivo = self.cache / (h + ".bin")
        return archivo.exists() and archivo.stat().st_size > 0

    # Respaldo de modelo: si eleven_v3 rechazó una petición y la resolvió el modelo de respaldo, se anota a qué hash
    # quedó resuelta, para que el presupuesto y --sin-red usen ese audio ya pagado sin volver a pedir v3.
    def resuelta_por(self, h: str) -> str:
        marca = self.cache / (h + ".respaldo")
        if not marca.exists():
            return ""
        destino = marca.read_text(encoding="utf-8").strip()
        return destino if destino and self.en_cache(destino) else ""

    def anotar_respaldo(self, h: str, h_respaldo: str) -> None:
        self.cache.mkdir(parents=True, exist_ok=True)
        (self.cache / ".gdignore").touch()
        (self.cache / (h + ".respaldo")).write_text(h_respaldo, encoding="utf-8")

    def tts(self, texto: str, voice_id: str, modelo: str, ajustes: dict, formato: str, semilla: int | None = None,
            extra: dict | None = None) -> tuple[bytes, str, bool]:
        """Devuelve (audio en 'formato', hash, vino_de_cache). 'extra' entra en el hash y en el cuerpo (language_code...)."""
        h = hash_peticion(texto, voice_id, modelo, ajustes, formato, semilla, extra)
        archivo = self.cache / (h + ".bin")
        if self.en_cache(h):
            self.de_cache += 1
            return archivo.read_bytes(), h, True
        cuerpo: dict = {"text": texto, "model_id": modelo}
        if ajustes:
            cuerpo["voice_settings"] = ajustes
        if semilla is not None:
            cuerpo["seed"] = int(semilla)
        cuerpo.update({k: v for k, v in (extra or {}).items() if k not in ("text", "model_id", "voice_settings", "seed")})
        marca = archivo.with_suffix(".incierto")
        if marca.exists():
            raise ErrorElevenLabs(0, f"un intento anterior de esta toma falló sin saber si se cobró: no se repite solo. "
                                     f"Revisa el saldo y, si no se cobró, borra {marca.name} de la caché.")
        cab, audio = self.pedir("POST", f"/v1/text-to-speech/{urllib.parse.quote(voice_id, safe='')}", cuerpo,
                                {"output_format": formato}, marca=marca)
        # La respuesta 200 ya cobró: se cuenta (y su cabecera de coste) antes de validar el audio.
        self.peticiones += 1
        self.caracteres_pagados += len(texto)
        self._anotar_coste_cabecera(cab)
        if len(audio) < 200:
            raise ErrorElevenLabs(200, "respuesta de audio vacía")
        if not _parece_audio(audio, formato):  # p. ej. HTML de un proxy: no se guarda como audio pagado
            raise ErrorElevenLabs(200, "la respuesta no es audio")
        self.cache.mkdir(parents=True, exist_ok=True)
        (self.cache / ".gdignore").touch()
        temporal = archivo.with_suffix(".tmp")
        temporal.write_bytes(audio)
        temporal.replace(archivo)
        archivo.with_suffix(".incierto").unlink(missing_ok=True)
        archivo.with_suffix(".json").write_text(json.dumps({
            "voz": voice_id, "modelo": modelo, "formato": formato, "semilla": semilla, "caracteres": len(texto),
            "texto": texto, "fecha": datetime.datetime.now().isoformat(timespec="seconds"),
            "peticion": cab.get("request-id", "")}, ensure_ascii=False), encoding="utf-8")
        return audio, h, False

    # --- Voces ---------------------------------------------------------------------------------------------------
    def voces(self, categoria: str = "") -> list[dict]:
        consulta = {"page_size": 100}
        if categoria:
            consulta["category"] = categoria
        _, contenido = self.pedir("GET", "/v2/voices", consulta=consulta, espera=30.0)
        voces = self.objeto_json(contenido, "voces").get("voices")
        if not isinstance(voces, list) or any(not isinstance(voz, dict)
                or not isinstance(voz.get("voice_id"), str) or not voz["voice_id"].strip() for voz in voces):
            raise ErrorElevenLabs(200, "la respuesta de voces no trae una lista válida")
        return voces

    def voz(self, voice_id: str) -> dict:
        """Ficha de una voz (category: premade, generated, cloned, professional...)."""
        _, contenido = self.pedir("GET", f"/v1/voices/{urllib.parse.quote(voice_id, safe='')}", espera=30.0)
        voz = self.objeto_json(contenido, "una voz")
        if not isinstance(voz.get("category"), str) or not voz["category"].strip():
            raise ErrorElevenLabs(200, "la ficha de voz no trae una categoría válida")
        return voz

    def disenar(self, descripcion: str, texto: str, modelo: str = "eleven_ttv_v3", semilla: int | None = None,
                extra: dict | None = None, *, marca: Path | None = None) -> list[dict]:
        """Voice Design: devuelve previews [{generated_voice_id, audio (bytes), media_type, duration_secs}]. Cobra créditos."""
        cuerpo: dict = {"voice_description": descripcion, "text": texto, "model_id": modelo}
        if semilla is not None:
            cuerpo["seed"] = int(semilla)
        cuerpo.update(extra or {})
        cab, contenido = self.pedir("POST", "/v1/text-to-voice/design", cuerpo, marca=marca)
        self.peticiones += 1
        self._anotar_coste_cabecera(cab)
        try:
            datos = json.loads(contenido.decode("utf-8"))
        except (UnicodeDecodeError, ValueError):
            raise ErrorElevenLabs(200, "la respuesta de diseño no es JSON válido")
        previews = datos.get("previews") if isinstance(datos, dict) else None
        if not isinstance(previews, list):
            raise ErrorElevenLabs(200, "la respuesta de diseño no trae lista de candidatas")
        salida = []
        for p in previews:  # una candidata rota no hace perder las demás de la misma respuesta pagada
            if not isinstance(p, dict):
                continue
            gvid = p.get("generated_voice_id")
            gvid = gvid.strip() if isinstance(gvid, str) else ""
            raw_b64 = p.get("audio_base_64")
            try:
                audio = base64.b64decode(raw_b64, validate=True) if isinstance(raw_b64, str) and raw_b64 else b""
            except (ValueError, TypeError):
                audio = b""
            media = p.get("media_type")
            media = media if isinstance(media, str) and media else "audio/mpeg"
            dur = p.get("duration_secs", 0.0)
            try:  # 10**400 no cabe en float: se toma como 0 sin perder las demás candidatas
                dur = float(dur) if isinstance(dur, (int, float)) and not isinstance(dur, bool) else 0.0
            except OverflowError:
                dur = 0.0
            dur = dur if math.isfinite(dur) else 0.0
            if not es_mp3(audio):
                audio = b""  # bytes que no son MP3 (Voice Design siempre devuelve MP3): la candidata se descarta
            salida.append({"generated_voice_id": gvid, "audio": audio, "media_type": media, "duration_secs": dur})
        return salida

    def crear_voz(self, nombre: str, descripcion: str, generated_voice_id: str, *, marca: Path | None = None) -> str:
        """Guarda en la cuenta una voz diseñada (ocupa una ranura). Devuelve su voice_id."""
        _, contenido = self.pedir("POST", "/v1/text-to-voice", {
            "voice_name": nombre, "voice_description": descripcion, "generated_voice_id": generated_voice_id}, marca=marca)
        try:
            datos = json.loads(contenido.decode("utf-8"))
        except (UnicodeDecodeError, ValueError):
            datos = None
        voice_id = datos.get("voice_id") if isinstance(datos, dict) else None
        if not isinstance(voice_id, str) or not voice_id.strip():
            # La voz pudo crearse igual: no se guarda un ID inválido y la marca de intento queda para reconciliar.
            raise ErrorElevenLabs(200, "la respuesta de crear voz no trae un voice_id válido")
        return voice_id

    # --- Registro ------------------------------------------------------------------------------------------------
    def _anotar_coste_cabecera(self, cab: dict) -> None:
        # Solo character-cost es el coste cobrado; x-character-count cuenta caracteres, no créditos.
        if cab.get("character-cost", "").isdigit():
            self.creditos_cabecera += int(cab["character-cost"])
            self.peticiones_con_coste += 1

    def registrar(self, lote: str, antes: dict | None, despues: dict | None, lineas: int, notas: str = "") -> dict:
        if self.cobros_inciertos > 0:
            # Un POST falló tras poder cobrar: el gasto exacto del lote no se conoce.
            creditos_reales: int | None = None
        elif self.peticiones == 0:
            creditos_reales = 0
        elif self.peticiones_con_coste == self.peticiones:
            creditos_reales = self.creditos_cabecera
        else:
            creditos_reales = None
        fila = {
            "fecha": datetime.datetime.now().isoformat(timespec="seconds"),
            "lote": lote,
            "lineas": lineas,
            "peticiones": self.peticiones,
            "de_cache": self.de_cache,
            "caracteres_pagados": self.caracteres_pagados,
            "creditos_cabecera": self.creditos_cabecera,
            "usados_antes": antes["usados"] if antes else None,
            "usados_despues": despues["usados"] if despues else None,
            # Créditos de ESTE lote: solo si todas las peticiones pagadas trajeron cabecera de coste. Si falta en alguna,
            # queda None (desconocido): nunca se atribuye al lote el movimiento global de la cuenta ni una suma parcial.
            # El movimiento del saldo de la cuenta va aparte (incluye cualquier otro uso simultáneo de la cuenta).
            "creditos_reales": creditos_reales,
            "movimiento_saldo_cuenta": (despues["usados"] - antes["usados"]) if antes and despues else None,
            "libres_despues": despues["libres"] if despues else None,
            "plan": (despues or antes or {}).get("plan"),
            "reintentos": self.reintentos_hechos,
            "notas": notas,
        }
        with open(self.registro, "a", encoding="utf-8") as f:
            f.write(json.dumps(fila, ensure_ascii=False) + "\n")
        return fila
