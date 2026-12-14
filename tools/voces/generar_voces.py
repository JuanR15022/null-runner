"""Generador de voces de NULL//RUNNER con ElevenLabs (v2.6).

Lee el inventario real del juego (logs/voces_inventario.json, lo escribe tools/voces/inventario.gd) y la configuración
tools/voces/elevenlabs_voces.json (sin secretos), y deja assets/voces/es/<clave en minúsculas>.ogg, que el juego ya
sabe reproducir (docs/VOCES.md). La clave de la API se lee del entorno de usuario de Windows en cada ejecución y nunca
se escribe ni se imprime (cliente en elevenlabs.py, copia del de VECTOR ZERO).

Uso (desde la raíz):
    py -3.13 -X utf8 tools/voces/generar_voces.py --suscripcion            plan, créditos libres, reserva y renovación
    py -3.13 -X utf8 tools/voces/generar_voces.py --presupuesto [--prioridad=N]   cuánto costaría (sin gastar ni red)
    py -3.13 -X utf8 tools/voces/generar_voces.py casting [personaje...]   candidatas de Voice Design (cobra)
    py -3.13 -X utf8 tools/voces/generar_voces.py crear <personaje> <n>    se queda con la candidata n y anota su voice_id
    py -3.13 -X utf8 tools/voces/generar_voces.py fijar <personaje> <voice_id>   usa una voz predeterminada de ElevenLabs
    py -3.13 -X utf8 tools/voces/generar_voces.py [--prioridad=N] [--solo=CLAVE,..] [--tope=N] [--sin-red] [--modelo=ID]

El lote es incremental: una línea cuyo texto, voz, modelo, ajustes y toma no cambiaron no se vuelve a pedir (caché por
hash en tools/voces/cache_elevenlabs/, fuera de git) ni a escribir. Antes de pagar consulta la suscripción y no gasta si
el lote dejaría menos del 10 % de la cuota (o pasa de --tope). Créditos por lote en tools/voces/elevenlabs_creditos.jsonl.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

DIR_VOCES = Path(__file__).resolve().parent
RAIZ = DIR_VOCES.parents[1]
sys.path.insert(0, str(DIR_VOCES))
import elevenlabs as el  # noqa: E402

CONFIG = DIR_VOCES / "elevenlabs_voces.json"
TOMAS = DIR_VOCES / "elevenlabs_tomas.json"
INDICE = DIR_VOCES / "indice_voces.json"
INVENTARIO = RAIZ / "logs" / "voces_inventario.json"
SALIDA = RAIZ / "assets" / "voces" / "es"
CANDIDATAS = RAIZ / "logs" / "voces_tomas"
CASTING = RAIZ / "logs" / "voces_casting"


def leer_json(ruta: Path, defecto: dict | None = None) -> dict:
    if defecto is not None and not ruta.exists():
        return defecto
    try:
        datos = json.loads(ruta.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        raise ValueError(f"{ruta.name}: no se pudo leer el JSON ({e})") from None
    if not isinstance(datos, dict):
        raise ValueError(f"{ruta.name}: se esperaba un objeto JSON")
    return datos


def guardar_json(ruta: Path, datos) -> None:
    descriptor, nombre = tempfile.mkstemp(dir=ruta.parent)
    temporal = Path(nombre)
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as f:
            f.write(json.dumps(datos, ensure_ascii=False, indent=1) + "\n")
        temporal.replace(ruta)
    finally:
        temporal.unlink(missing_ok=True)


def texto_valido(valor) -> bool:
    return isinstance(valor, str) and bool(valor.strip())


def entero_positivo(valor) -> bool:
    return type(valor) is int and valor > 0


def lista_textos(valor) -> bool:
    return isinstance(valor, list) and all(texto_valido(x) for x in valor)


def id_valido(valor) -> bool:
    return isinstance(valor, str) and re.fullmatch(r"[a-zA-Z0-9_-]+", valor) is not None


def validar_archivo(ruta: Path, valido: bool, campo: str) -> None:
    if not valido:
        raise ValueError(f"{ruta.name}: {campo} tiene un valor inválido")


def leer_config() -> dict:
    cfg = leer_json(CONFIG)
    for campo in ("modelo", "modelo_respaldo", "modelo_diseno", "formato"):
        validar_archivo(CONFIG, id_valido(cfg.get(campo)), campo)
    for campo in ("lufs", "pico_db", "calidad_ogg"):
        v = cfg.get(campo)
        validar_archivo(CONFIG, type(v) in (float, int) and -100 <= v <= 100 and math.isfinite(v), campo)
    for campo in ("frecuencia", "previews_por_diseno"):
        validar_archivo(CONFIG, entero_positivo(cfg.get(campo)), campo)
    for campo in ("ajustes", "prioridades", "tomas", "personajes", "direccion"):
        validar_archivo(CONFIG, isinstance(cfg.get(campo, {} if campo == "direccion" else None), dict), campo)
    validar_archivo(CONFIG, lista_textos(cfg.get("sin_voz")), "sin_voz")
    validar_archivo(CONFIG, all(k.isascii() and k.isdigit() and lista_textos(v)
                               for k, v in cfg["prioridades"].items()), "prioridades")
    validar_archivo(CONFIG, all(texto_valido(v) for v in cfg.get("direccion", {}).values()), "direccion")
    tomas = cfg["tomas"]
    dobles = tomas.get("dobles", {})
    validar_archivo(CONFIG, entero_positivo(tomas.get("por_defecto", 1)) and isinstance(dobles, dict)
                    and all(lista_textos(dobles.get(k, [])) for k in ("contextos", "personajes")), "tomas")
    for nombre, p in cfg["personajes"].items():
        validar_archivo(CONFIG, id_valido(nombre) and isinstance(p, dict)
                        and all(texto_valido(p.get(k)) for k in ("nombre_voz", "descripcion", "frase_casting"))
                        and (p.get("voice_id") in (None, "") or id_valido(p["voice_id"])), f"personajes.{nombre}")
    return cfg


def leer_inventario() -> dict:
    inv = leer_json(INVENTARIO)
    lineas = inv.get("lineas")
    validar_archivo(INVENTARIO, isinstance(lineas, list), "lineas")
    claves = set()
    for linea in lineas:
        validar_archivo(INVENTARIO, isinstance(linea, dict) and id_valido(linea.get("clave"))
                        and all(isinstance(linea.get(k), str) for k in ("personaje", "contexto", "texto_es")), "linea")
        clave = linea["clave"].lower()
        validar_archivo(INVENTARIO, clave not in claves, f"clave duplicada {clave}")
        claves.add(clave)
    return inv


def preparar_logs() -> None:
    INVENTARIO.parent.mkdir(parents=True, exist_ok=True)
    (INVENTARIO.parent / ".gdignore").touch()


def prioridad_de(cfg: dict, contexto: str) -> int:
    for n, contextos in cfg["prioridades"].items():
        if contexto in contextos:
            return int(n)
    return 9


def tomas_de(cfg: dict, linea: dict) -> int:
    t = cfg["tomas"]
    d = t.get("dobles", {})
    if linea["contexto"] in d.get("contextos", []) and linea["personaje"] in d.get("personajes", []):
        return 2
    return int(t.get("por_defecto", 1))


def quitar_etiquetas(texto: str) -> str:
    return re.sub(r"\s+", " ", re.sub(r"\[[^\]]*\]", "", texto)).strip()


def trabajos(cfg: dict, inventario: dict, prioridad: int, solo: set[str]) -> list[dict]:
    salida = []
    for linea in inventario["lineas"]:
        if linea["personaje"] in cfg["sin_voz"] or linea["personaje"] not in cfg["personajes"]:
            continue
        if solo and linea["clave"] not in solo:
            continue
        if not re.search(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9]", str(linea.get("texto_es", ""))):
            continue  # solo puntos suspensivos o signos: no hay nada que decir (la API devolvería audio vacío)
        p = prioridad_de(cfg, linea["contexto"])
        if not solo and p > prioridad:
            continue
        texto = cfg.get("direccion", {}).get(linea["clave"], linea["texto_es"])
        salida.append({**linea, "prioridad": p, "texto": texto, "tomas": tomas_de(cfg, linea)})
    return salida


def texto_para(t: dict, modelo: str) -> str:
    """Fuera de eleven_v3 las etiquetas de actuación [..] no se entienden: se quitan (también con --modelo forzado)."""
    return t["texto"] if modelo == "eleven_v3" else (quitar_etiquetas(t["texto"]) or t["texto"])


def hash_toma(cfg: dict, t: dict, voz: str, modelo: str, toma: int) -> str:
    return el.hash_peticion(texto_para(t, modelo), voz, modelo, cfg["ajustes"], cfg["formato"], semilla(t["clave"], toma),
                            None)


def costo(lista: list[dict], cliente: el.Cliente, cfg: dict, modelo: str) -> int:
    """Créditos por pagar: lo que ya está en caché (también lo resuelto antes con el modelo de respaldo) no cuenta."""
    total = 0
    for t in lista:
        p = cfg["personajes"][t["personaje"]]
        for toma in range(1, t["tomas"] + 1):
            h = hash_toma(cfg, t, p.get("voice_id", ""), modelo, toma)
            resuelta = cliente.resuelta_por(h)
            ya_pagada = cliente.en_cache(h) or (resuelta and resuelta == hash_toma(cfg, t, p.get("voice_id", ""),
                                                                                    cfg["modelo_respaldo"], toma))
            if not p.get("voice_id") or not ya_pagada:
                total += max(len(texto_para(t, modelo)), len(texto_para(t, cfg["modelo_respaldo"])))
    return total


def semilla(clave: str, toma: int) -> int:
    return int(hashlib.sha1(f"{clave}#{toma}".encode("utf-8")).hexdigest()[:8], 16) % 4294967295


def mezclar(audio: bytes, destino: Path, cfg: dict) -> float:
    """mp3 de la API -> Ogg Vorbis mono normalizado (LUFS y pico de la config). Devuelve la duración en s."""
    destino.parent.mkdir(parents=True, exist_ok=True)
    filtro = (f"highpass=f=70,loudnorm=I={cfg['lufs']}:TP={cfg['pico_db']}:LRA=11,"
              "silenceremove=start_periods=1:start_threshold=-50dB,areverse,"
              "silenceremove=start_periods=1:start_threshold=-50dB,areverse,apad=pad_dur=0.08")
    temporal = destino.with_name(destino.name + ".tmp")  # en la misma unidad que el destino: replace() no falla
    with tempfile.TemporaryDirectory() as tmp:
        origen = Path(tmp) / "in.mp3"
        origen.write_bytes(audio)
        r = subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(origen), "-af", filtro, "-f", "ogg", "-ac", "1",
                            "-ar", str(cfg["frecuencia"]), "-c:a", "libvorbis", "-q:a", str(cfg["calidad_ogg"]),
                            "-map_metadata", "-1", str(temporal)], capture_output=True, text=True)
        if r.returncode != 0:
            temporal.unlink(missing_ok=True)
            raise RuntimeError(f"ffmpeg falló con {destino.name}: {r.stderr[:300]}")
        temporal.replace(destino)
    r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(destino)],
                       capture_output=True, text=True)
    try:
        return round(float(r.stdout.strip()), 3)
    except ValueError:
        return 0.0


def tts(cliente: el.Cliente, cfg: dict, t: dict, voz: str, modelo: str, toma: int) -> tuple[bytes, str, str]:
    """Devuelve (audio, hash, modelo usado). Si eleven_v3 rechaza la línea (400/422), usa el respaldo sin etiquetas y
    anota a qué audio quedó resuelta, para que --sin-red y el presupuesto lo reutilicen sin volver a pedir v3."""
    respaldo = cfg["modelo_respaldo"]
    sem = semilla(t["clave"], toma)
    h_req = hash_toma(cfg, t, voz, modelo, toma)
    # Solo si la marca apunta al respaldo ACTUAL (si cambió modelo_respaldo, la marca vieja no vale y se presupuesta).
    h_respaldo = hash_toma(cfg, t, voz, respaldo, toma)
    if not cliente.en_cache(h_req) and (cliente.resuelta_por(h_req) == h_respaldo
            or (cliente.cache / (h_respaldo + ".incierto")).exists()):
        audio, h, _ = cliente.tts(texto_para(t, respaldo), voz, respaldo, cfg["ajustes"], cfg["formato"], sem)
        return audio, h, respaldo
    try:
        audio, h, _ = cliente.tts(texto_para(t, modelo), voz, modelo, cfg["ajustes"], cfg["formato"], sem)
        return audio, h, modelo
    except el.ErrorElevenLabs as e:
        if e.estado not in (400, 422) or modelo == respaldo:
            raise
    audio, h, _ = cliente.tts(texto_para(t, respaldo), voz, respaldo, cfg["ajustes"], cfg["formato"], sem)
    cliente.anotar_respaldo(h_req, h)
    return audio, h, respaldo


def lote(cfg: dict, lista: list[dict], cliente: el.Cliente, modelo: str, tope: int | None, sin_red: bool) -> int:
    sin_voz = sorted({t["personaje"] for t in lista if not cfg["personajes"][t["personaje"]].get("voice_id")})
    if sin_voz:
        print("Sin voice_id (se saltan hasta cerrar su casting): " + ", ".join(sin_voz))
    lista = [t for t in lista if cfg["personajes"][t["personaje"]].get("voice_id")]
    if not lista:
        print("Nada que generar.")
        return 0
    faltan = [h for h in ("ffmpeg", "ffprobe") if shutil.which(h) is None]
    if faltan:  # antes de pedir audio de pago: sin esto el audio pagado no se podría mezclar
        print(f"Falta {', '.join(faltan)} en el PATH. No se pidió nada.")
        return 1
    a_pagar = costo(lista, cliente, cfg, modelo)
    el.comprobar_tope(a_pagar, tope)
    elegidas = leer_json(TOMAS, {})
    validar_archivo(TOMAS, all(entero_positivo(toma) for toma in elegidas.values()), "números de toma")
    indice = leer_json(INDICE, {})
    validar_archivo(INDICE, all(isinstance(linea, dict) and texto_valido(linea.get("hash"))
                               and isinstance(linea.get("mezcla", {}), dict) for linea in indice.values()), "entradas")
    if not sin_red and a_pagar:
        try:  # licencia: solo voces diseñadas para el juego o predeterminadas (nada clonado ni de la Voice Library)
            for vid in sorted({cfg["personajes"][t["personaje"]]["voice_id"] for t in lista}):
                categoria = str(cliente.voz(vid).get("category", "")).strip().lower()
                if categoria not in el.CATEGORIAS_PERMITIDAS:
                    print(f"La voz {vid} es de categoría '{categoria or '?'}'; solo se aceptan "
                          f"{', '.join(sorted(el.CATEGORIAS_PERMITIDAS))}. No se pidió nada.")
                    return 1
        except el.ErrorElevenLabs as e:
            print(f"No se pudo comprobar la categoría de las voces: {e}")
            return 1
    antes = None
    if a_pagar and not sin_red:
        antes = cliente.comprobar_presupuesto(a_pagar)
        print(f"Lote: {len(lista)} líneas, ~{a_pagar} créditos (libres {antes['libres']}, reserva {antes['reserva']}).")
    hechas = 0
    fallidas: list[str] = []
    # La mezcla entra en la comparación: si cambian LUFS, pico, frecuencia o calidad se rehace el .ogg desde la caché.
    mezcla = {k: cfg[k] for k in ("lufs", "pico_db", "frecuencia", "calidad_ogg")}
    try:  # el cierre registra el gasto aunque falle la mezcla (FFmpeg) o la escritura tras un cobro
        for posicion, t in enumerate(lista):
            voz = cfg["personajes"][t["personaje"]]["voice_id"]
            elegida = int(elegidas.get(t["clave"], 1))
            elegida = elegida if 1 <= elegida <= t["tomas"] else 1
            audio_elegido, h_elegido, modelo_usado = b"", "", modelo
            try:
                for toma in range(1, t["tomas"] + 1):
                    audio, h, mod = tts(cliente, cfg, t, voz, modelo, toma)
                    if t["tomas"] > 1:
                        CANDIDATAS.mkdir(parents=True, exist_ok=True)
                        (CANDIDATAS / f"{t['clave'].lower()}_{toma}.mp3").write_bytes(audio)
                    if toma == elegida:
                        audio_elegido, h_elegido, modelo_usado = audio, h, mod
            except el.ErrorElevenLabs as e:
                print(f"  {t['clave']}: {e}")
                fallidas.append(t["clave"])
                if e.estado in (401, 402, 403, 429) or el.estado_incierto(e.estado):
                    print("Lote interrumpido. Repite el mismo comando tras resolver el error para usar la caché.")
                    fallidas.extend(pendiente["clave"] for pendiente in lista[posicion + 1:])
                    break
                continue
            destino = SALIDA / f"{t['clave'].lower()}.ogg"
            previo = indice.get(t["clave"], {})
            if previo.get("hash") == h_elegido and previo.get("mezcla") == mezcla and destino.exists():
                continue
            duracion = mezclar(audio_elegido, destino, cfg)
            indice[t["clave"]] = {"hash": h_elegido, "personaje": t["personaje"], "voz": voz, "modelo": modelo_usado,
                                  "toma": elegida, "tomas": t["tomas"], "duracion": duracion, "texto": t["texto"],
                                  "mezcla": mezcla}
            hechas += 1
            guardar_json(INDICE, dict(sorted(indice.items())))
    finally:
        despues = None
        if antes and (cliente.peticiones or cliente.cobros_inciertos):
            try:
                despues = cliente.resumen_suscripcion(cliente.suscripcion())
            except BaseException:  # saldo final ilegible o consulta interrumpida (Ctrl+C): el gasto se registra igual
                pass  # el registro del lote se escribe igual, con los cobros ya hechos
        if cliente.peticiones or cliente.cobros_inciertos:
            fila = cliente.registrar("lote", antes, despues, len(lista))
            coste_txt = str(fila["creditos_reales"]) if fila["creditos_reales"] is not None else "desconocido"
            mov = fila["movimiento_saldo_cuenta"]
            mov_txt = f" (movimiento saldo cuenta: {mov})" if fila["creditos_reales"] is None and mov is not None else ""
            print(f"Créditos reales: {coste_txt}{mov_txt}; libres después: {fila['libres_despues']}")
    print(f"Archivos escritos: {hechas}; peticiones pagadas: {cliente.peticiones}; de caché: {cliente.de_cache}.")
    if fallidas:
        print(f"Quedaron {len(fallidas)} líneas sin generar: {', '.join(fallidas[:12])}{' …' if len(fallidas) > 12 else ''}")
        return 1
    return 0


def leer_casting() -> dict:
    ruta = CASTING / "casting.json"
    ficha = leer_json(ruta, {})
    for nombre, candidatas in ficha.items():
        validar_archivo(ruta, isinstance(candidatas, list)
                        and all(isinstance(c, dict) and entero_positivo(c.get("n"))
                                and id_valido(c.get("generated_voice_id")) for c in candidatas), nombre)
        validar_archivo(ruta, len({c["n"] for c in candidatas}) == len(candidatas), f"candidatas duplicadas para {nombre}")
    return ficha


def seleccionar_casting(cfg: dict, ficha: dict, nombres: list[str], rehacer: bool) -> list[str]:
    nombres = list(dict.fromkeys(nombres)) or [n for n, p in cfg["personajes"].items() if not p.get("voice_id")]
    desconocidos = [n for n in nombres if n not in cfg["personajes"]]
    if desconocidos:
        raise ValueError(f"Personaje(s) desconocido(s): {', '.join(desconocidos)}")
    if rehacer:
        return nombres
    ya = [n for n in nombres if ficha.get(n) or cfg["personajes"][n].get("voice_id")]
    if ya:
        print(f"Ya tienen voz o candidatas (usa --rehacer para volver a diseñar): {', '.join(ya)}")
    return [n for n in nombres if n not in ya]


def costo_casting(cfg: dict, nombres: list[str]) -> int:
    # Voice Design usa tres candidatas por defecto. La estimación local puede reservar más.
    previews = max(3, cfg["previews_por_diseno"])
    return sum(len(cfg["personajes"][n]["frase_casting"]) for n in nombres) * previews


def casting(cfg: dict, cliente: el.Cliente, nombres: list[str], tope: int | None = None, *,
            rehacer: bool = False, presupuesto: bool = False) -> int:
    ficha = leer_casting()
    nombres = seleccionar_casting(cfg, ficha, nombres, rehacer)
    costo_max = costo_casting(cfg, nombres)
    el.comprobar_tope(costo_max, tope)
    if presupuesto:
        print(f"Casting de {len(nombres)} personajes: ~{costo_max} créditos (no se pidió nada).")
        return 0
    if not nombres:
        return 0
    pendientes = [n for n in nombres if (CASTING / f"{n}.disenar.incierto").exists()]
    if pendientes:  # un diseño anterior falló sin saber si cobró: no se repite a ciegas (ni se consulta la API)
        print(f"Hay un intento de casting sin confirmar para: {', '.join(pendientes)}. Revisa el saldo en ElevenLabs y, si "
              f"no se cobró, borra logs/voces_casting/<nombre>.disenar.incierto. No se pidió nada.")
        return 1
    antes = cliente.comprobar_presupuesto(costo_max)
    print(f"Casting de {len(nombres)} personajes: como mucho ~{costo_max} créditos.")
    CASTING.mkdir(parents=True, exist_ok=True)
    hechos = 0
    salida = 0
    try:
        for nombre in nombres:
            p = cfg["personajes"][nombre]
            marca = CASTING / f"{nombre}.disenar.incierto"
            previas = cliente.disenar(p["descripcion"], p["frase_casting"], cfg["modelo_diseno"], marca=marca)
            previas = [pv for pv in previas if id_valido(pv["generated_voice_id"]) and pv["audio"]]
            if not previas:  # cobrado y sin ninguna candidata útil: la marca queda para no volver a pagar a ciegas
                print(f"  {nombre}: la respuesta no trajo candidatas válidas. Revisa el saldo y, si no se cobró, borra "
                      f"logs/voces_casting/{nombre}.disenar.incierto.")
                salida = 1
                break
            nuevas = []
            ficha[nombre] = []
            for n, previa in enumerate(previas, 1):
                # El índice anterior sigue apuntando a las candidatas anteriores hasta el guardado atómico.
                ruta = CASTING / f"{nombre}_{n}-{previa['generated_voice_id']}.mp3"
                tmp = ruta.with_name(ruta.name + ".nuevo")
                tmp.write_bytes(previa["audio"])
                nuevas.append((tmp, ruta))
                ficha[nombre].append({"n": n, "generated_voice_id": previa["generated_voice_id"], "archivo": ruta.name,
                                      "duracion": previa["duration_secs"]})
            for tmp, ruta in nuevas:
                tmp.replace(ruta)
            print(f"  {nombre}: {len(previas)} candidatas en logs/voces_casting/")
            guardar_json(CASTING / "casting.json", ficha)
            marca.unlink(missing_ok=True)
            hechos += 1
    finally:
        if cliente.peticiones > 0 or cliente.cobros_inciertos > 0:
            despues = None
            try:
                despues = cliente.resumen_suscripcion(cliente.suscripcion())
            except BaseException:  # saldo final ilegible o consulta interrumpida (Ctrl+C): el gasto se registra igual
                pass
            cliente.registrar("casting:" + ",".join(nombres), antes, despues, hechos)
    return salida


def crear(cfg: dict, cliente: el.Cliente, nombre: str, n: int) -> int:
    """Guarda en la cuenta la candidata n de un personaje (ocupa una ranura). Una marca por candidata evita repetir a
    ciegas un POST que pudo crear la voz aunque la respuesta fallara."""
    if nombre not in cfg["personajes"]:
        print(f"Personaje desconocido: {nombre}")
        return 1
    candidata = next((c for c in leer_casting().get(nombre, []) if c["n"] == n), None)
    if candidata is None:
        print(f"No existe la candidata {n} para {nombre}")
        return 1
    marca = CASTING / f"{nombre}_{n}.crear.incierto"
    if marca.exists():
        print(f"Hay un intento de crear la voz {nombre} {n} sin confirmar. Mira en ElevenLabs si la voz existe (y fíjala con "
              f"'fijar') o, si no existe, borra logs/voces_casting/{marca.name}. No se pidió nada.")
        return 1
    p = cfg["personajes"][nombre]
    if p.get("voice_id") and p.get("generated_voice_id") == candidata["generated_voice_id"]:
        print(f"{nombre}: esta candidata ya está guardada.")
        return 0
    voice_id = cliente.crear_voz(p["nombre_voz"], p["descripcion"], candidata["generated_voice_id"], marca=marca)
    p["voice_id"] = voice_id
    p["candidata"] = n
    p["generated_voice_id"] = candidata["generated_voice_id"]
    guardar_json(CONFIG, cfg)
    marca.unlink(missing_ok=True)
    print(f"{nombre}: voz creada y anotada")
    return 0


def numero(texto: str) -> int:
    if not texto.isascii() or not texto.isdecimal():
        raise argparse.ArgumentTypeError("se esperaba un entero no negativo")
    try:
        return int(texto)
    except ValueError:
        raise argparse.ArgumentTypeError("número demasiado largo") from None


def identificador(texto: str) -> str:
    if not id_valido(texto):
        raise argparse.ArgumentTypeError("se esperaba un identificador sin espacios")
    return texto


def claves(texto: str) -> set[str]:
    return {identificador(clave) for clave in texto.split(",")}


def analizar(args: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter,
        allow_abbrev=False, add_help=False)
    parser.add_argument("-h", "--help", "--ayuda", action="help")
    parser.add_argument("--prioridad", type=numero)
    parser.add_argument("--solo", type=claves)
    parser.add_argument("--modelo", type=identificador)
    parser.add_argument("--tope", type=numero)
    parser.add_argument("--sin-red", action="store_true")
    parser.add_argument("--rehacer", action="store_true")
    modos = parser.add_mutually_exclusive_group()
    modos.add_argument("--presupuesto", action="store_true")
    modos.add_argument("--suscripcion", action="store_true")
    parser.add_argument("orden", nargs="?", choices=("casting", "crear", "fijar"))
    parser.add_argument("valores", nargs="*")
    # Cada opción debe tener un único valor inequívoco.
    opciones = [a.split("=", 1)[0] for a in args if a.startswith("--")]
    if len(opciones) != len(set(opciones)):
        parser.error("no repitas opciones")
    o = parser.parse_intermixed_args(args)
    if o.orden in ("fijar", "crear") and len(o.valores) != 2:
        parser.error(f"{o.orden} necesita un personaje y {'una candidata' if o.orden == 'crear' else 'un voice_id'}")
    if o.orden == "crear":
        n = o.valores[1]
        if not n.isascii() or not n.isdecimal() or len(n) > 9 or int(n) == 0:
            parser.error("crear necesita un número de candidata positivo")
    if o.orden == "fijar" and not id_valido(o.valores[1]):
        parser.error("fijar necesita un voice_id válido")
    if o.suscripcion and (o.orden or o.sin_red or o.tope is not None):
        parser.error("--suscripcion consulta la cuenta, requiere red y no usa --tope")
    if (o.orden or o.suscripcion) and any(v is not None for v in (o.prioridad, o.solo, o.modelo)):
        parser.error("--prioridad, --solo y --modelo solo se usan con el lote")
    if o.rehacer and (o.orden != "casting" or not o.valores):
        parser.error("--rehacer requiere casting y al menos un personaje explícito")
    if o.presupuesto and o.orden in ("crear", "fijar"):
        parser.error("--presupuesto solo se usa con el lote o con casting")
    if o.prioridad == 0:
        parser.error("--prioridad debe ser mayor que cero")
    return o


def main(args: list[str]) -> int:
    """Lote, casting, crear y fijar comparten el cerrojo de la cuenta."""
    try:
        o = analizar(args)
    except SystemExit as e:
        return int(e.code)
    try:
        if not o.orden and (o.presupuesto or o.suscripcion):
            return ejecutar(o)
        with el.CerrojoLote():
            return ejecutar(o)
    except el.SinPresupuesto as e:
        print(f"No se hace: {e}")
    except el.ErrorElevenLabs as e:
        print(f"ElevenLabs: {e}")
    except (ValueError, OSError, RuntimeError) as e:
        print(f"No se pudo completar: {e}")
    return 1


def ejecutar(o: argparse.Namespace) -> int:
    cliente = el.Cliente(clave="" if o.sin_red or o.presupuesto else None, sin_red=o.sin_red or o.presupuesto)
    if o.suscripcion:
        el.comprobar_tope(0, o.tope)
        r = cliente.resumen_suscripcion(cliente.suscripcion())
        print("Suscripción: " + ", ".join(f"{k} {v}" for k, v in r.items()))
        return 0
    cfg = leer_config()
    preparar_logs()
    if o.orden == "casting":
        return casting(cfg, cliente, o.valores, o.tope, rehacer=o.rehacer, presupuesto=o.presupuesto)
    if o.orden == "crear":
        # Guardar un diseño ya pagado ocupa una ranura. El coste se aplica en casting.
        el.comprobar_tope(0, o.tope)
        return crear(cfg, cliente, o.valores[0], int(o.valores[1]))
    if o.orden == "fijar":
        el.comprobar_tope(0, o.tope)
        nombre, vid = o.valores
        if nombre not in cfg["personajes"]:
            raise ValueError(f"Personaje desconocido: {nombre}")
        categoria = cliente.voz(vid)["category"].strip().lower()
        if categoria not in el.CATEGORIAS_PERMITIDAS:
            print(f"{nombre}: la voz {vid} es de categoría '{categoria}'; solo se aceptan "
                  f"{', '.join(sorted(el.CATEGORIAS_PERMITIDAS))}. No se guardó.")
            return 1
        personaje = cfg["personajes"][nombre]
        personaje["voice_id"] = vid
        personaje["candidata"] = "predeterminada" if categoria == "premade" else "diseñada"
        personaje.pop("generated_voice_id", None)
        guardar_json(CONFIG, cfg)
        return 0
    if not INVENTARIO.exists():
        print("Falta logs/voces_inventario.json: córrelo primero con tools/voces/inventario.gd (docs/VOCES.md).")
        return 1
    modelo = o.modelo or cfg["modelo"]
    lista = trabajos(cfg, leer_inventario(), o.prioridad or 9, o.solo or set())
    desconocidas = (o.solo or set()) - {t["clave"] for t in lista}
    if desconocidas:
        raise ValueError("Claves desconocidas o sin voz: " + ", ".join(sorted(desconocidas)))
    if o.presupuesto:
        total = costo(lista, cliente, cfg, modelo)
        print(f"ElevenLabs: {len(lista)} líneas, {sum(t['tomas'] for t in lista)} tomas, "
              f"~{total} créditos por pagar.")
        for n in sorted({t["prioridad"] for t in lista}):
            sub = [t for t in lista if t["prioridad"] == n]
            print(f"  prioridad {n}: {len(sub):4d} líneas  {costo(sub, cliente, cfg, modelo):6d} créditos")
        if not o.solo:
            pendientes = seleccionar_casting(cfg, leer_casting(), [], False)
            if pendientes:
                print(f"Casting pendiente ({len(pendientes)} personajes sin candidatas): ~{costo_casting(cfg, pendientes)} créditos.")
        el.comprobar_tope(total, o.tope)
        return 0
    return lote(cfg, lista, cliente, modelo, o.tope, o.sin_red)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
