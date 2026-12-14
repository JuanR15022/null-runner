"""Pruebas del generador de voces con ElevenLabs de NULL//RUNNER, con la API simulada (no gasta créditos ni usa red).

    py -3.13 -X utf8 tools/voces/prueba_elevenlabs.py
"""
from __future__ import annotations

import base64
import http.client
import io
import json
import subprocess
import sys
import tempfile
from contextlib import ExitStack, redirect_stderr, redirect_stdout
from pathlib import Path
from unittest.mock import patch

DIR_VOCES = Path(__file__).resolve().parent
sys.path.insert(0, str(DIR_VOCES))
import elevenlabs as el  # noqa: E402
import generar_voces as gv  # noqa: E402

CLAVE = "sk_prueba_SECRETA_123456"
fallos: list[str] = []


def ok(nombre: str, cond: bool) -> None:
    print(("  ok    " if cond else "  FALLA ") + nombre)
    if not cond:
        fallos.append(nombre)


def mp3_de_prueba() -> bytes:
    r = subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "sine=f=220:d=1.2", "-ac", "1", "-f", "mp3", "pipe:1"],
                       capture_output=True)
    return r.stdout


class Api:
    def __init__(self, libres: int = 100000, tier: str = "creator", rechazar_v3: bool = False):
        self.libres, self.tier, self.rechazar_v3 = libres, tier, rechazar_v3
        self.tts: list[dict] = []
        self.cabeceras: list[dict] = []
        self.rutas: list[tuple[str, str]] = []
        self.respuestas: dict[str, list] = {}
        self.disenos = 0
        self.creaciones = 0
        self.audio = mp3_de_prueba()

    def __call__(self, metodo, url, cabeceras, cuerpo, espera):
        self.cabeceras.append(dict(cabeceras))
        ruta = url.removeprefix(el.BASE).split("?", 1)[0]
        self.rutas.append((metodo, ruta))
        if self.respuestas.get(ruta):
            respuesta = self.respuestas[ruta].pop(0)
            if isinstance(respuesta, Exception):
                raise respuesta
            if respuesta is not None:
                return respuesta
        if url.endswith("/v1/user/subscription"):
            return 200, {}, json.dumps({"tier": self.tier, "character_limit": 100000,
                                        "character_count": 100000 - self.libres, "status": "active"}).encode()
        if "/v1/voices/" in url:
            vid = url.rsplit("/", 1)[-1]
            return 200, {}, json.dumps({"voice_id": vid, "category": "premade" if vid.startswith("pre_") else ("generated" if vid.startswith("voz_") else "cloned")}).encode()
        if ruta == "/v2/voices":
            return 200, {}, b'{"voices": [{"voice_id": "pre_1", "category": "premade"}]}'
        if ruta == "/v1/text-to-voice/design":
            self.disenos += 1
            coste = len(json.loads(cuerpo)["text"]) * 3
            self.libres -= coste
            preview = {"generated_voice_id": f"diseno_{self.disenos}", "audio_base_64": base64.b64encode(self.audio).decode()}
            return 200, {"character-cost": str(coste)}, json.dumps({"previews": [preview]}).encode()
        if ruta == "/v1/text-to-voice":
            self.creaciones += 1
            return 200, {}, json.dumps({"voice_id": f"voz_creada_{self.creaciones}"}).encode()
        if "/v1/text-to-speech/" in url:
            datos = json.loads(cuerpo.decode("utf-8"))
            if self.rechazar_v3 and datos["model_id"] == "eleven_v3":
                return 422, {}, b'{"detail": {"status": "invalid", "message": "no"}}'
            self.tts.append(datos)
            self.libres -= len(datos["text"])
            return 200, {"character-cost": str(len(datos["text"]))}, self.audio
        return 404, {}, b"{}"


def preparar(tmp: Path, api: Api, clave: str = CLAVE) -> tuple[dict, dict, el.Cliente]:
    gv.SALIDA = tmp / "assets"
    gv.INDICE = tmp / "indice.json"
    gv.CANDIDATAS = tmp / "tomas"
    gv.TOMAS = tmp / "tomas.json"
    cfg = json.loads(gv.CONFIG.read_text(encoding="utf-8"))
    for nombre, p in cfg["personajes"].items():
        p["voice_id"] = "voz_" + nombre
    inventario = {"lineas": [
        {"clave": "JEFE3_1", "personaje": "arconte", "contexto": "jefe", "texto_es": "Rutina NULL. Te escribí."},
        {"clave": "GC_1", "personaje": "gc", "contexto": "muerte", "texto_es": "gc: copia guardada."},
        {"clave": "ECO_1", "personaje": "eco", "contexto": "hub", "texto_es": "Soy una copia de respaldo."},
        {"clave": "CINE_INTRO_1", "personaje": "terminal", "contexto": "intro", "texto_es": "03:00:00 — OBELISCO."},
    ]}
    cliente = el.Cliente(clave=clave, transporte=api, dormir=lambda s: None, cache=tmp / "cache", registro=tmp / "reg.jsonl")
    return cfg, inventario, cliente


def probar_cobros_inciertos() -> None:
    """Un POST que falla con 5xx pudo cobrar: el gasto del lote queda desconocido. Una respuesta 200 con audio inválido
    también cobró: su cabecera de coste se cuenta antes de rechazar el audio."""
    with tempfile.TemporaryDirectory() as t:
        b = Path(t)
        c503 = el.Cliente(clave="k", transporte=lambda *a: (503, {}, b"caido"), dormir=lambda s: None,
                          cache=b / "c503", registro=b / "r503.jsonl")
        try:
            c503.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
        except el.ErrorElevenLabs:
            pass
        fila = c503.registrar("incierto", {"usados": 10, "libres": 0, "plan": "creator"},
                              {"usados": 14, "libres": 0, "plan": "creator"}, 1)
        ok("un 5xx en un POST deja el gasto del lote desconocido (no 0)",
           c503.cobros_inciertos == 1 and fila["creditos_reales"] is None and fila["movimiento_saldo_cuenta"] == 4)
        for estado in (408, 409):
            peticiones = []

            def responder(*a):
                peticiones.append(a[0])
                return estado, {}, b"{}"

            cache = b / f"c{estado}"
            cliente = el.Cliente(clave="k", transporte=responder, dormir=lambda s: None, cache=cache, registro=b / "r.jsonl")
            recibidos = []
            for _ in range(2):
                try:
                    cliente.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
                except el.ErrorElevenLabs as error:
                    recibidos.append(error.estado)
            condicion = (recibidos == [estado, 0] and peticiones == ["POST"] and cliente.cobros_inciertos == 1
                         and len(list(cache.glob("*.incierto"))) == 1)
            ok(f"un POST con {estado} conserva el cobro incierto y no vuelve a enviarse", condicion)

        cvac = el.Cliente(clave="k", transporte=lambda *a: (200, {"character-cost": "9"}, b""), dormir=lambda s: None,
                          cache=b / "cvac", registro=b / "rvac.jsonl")
        try:
            cvac.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
            rechazado = False
        except el.ErrorElevenLabs:
            rechazado = True
        ok("un 200 con audio vacío se rechaza pero su coste de cabecera se cuenta",
           rechazado and cvac.peticiones == 1 and cvac.registrar("vacio", None, None, 1)["creditos_reales"] == 9)

        def truncada(*a):
            raise http.client.IncompleteRead(b"parcial", 100)
        ctr = el.Cliente(clave="k", transporte=truncada, dormir=lambda s: None, cache=b / "ctr", registro=b / "rtr.jsonl")
        try:
            ctr.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
        except el.ErrorElevenLabs:
            pass
        ok("una respuesta truncada (IncompleteRead) en un POST cuenta como cobro incierto",
           ctr.cobros_inciertos == 1 and ctr.registrar("trunc", None, None, 1)["creditos_reales"] is None)
        cxc = el.Cliente(clave="k", transporte=lambda *a: (200, {"x-character-count": "99"}, b""), dormir=lambda s: None,
                         cache=b / "cxc", registro=b / "rxc.jsonl")
        try:
            cxc.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
        except el.ErrorElevenLabs:
            pass
        ok("x-character-count no es el coste: sin character-cost el gasto queda desconocido",
           cxc.registrar("xcc", None, None, 1)["creditos_reales"] is None)
        malas = []
        for resp in (None, [], {}, {"character_limit": 100}, {"character_limit": "100", "character_count": 5},
                     {"character_limit": 100, "character_count": 5, "tier": None},
                     {"character_limit": 100, "character_count": 5, "tier": {}}):
            try:
                el.Cliente.resumen_suscripcion(resp)
                malas.append(repr(resp))
            except ValueError:
                pass
        ok("un saldo mal formado (null, lista, sin cuota, sin plan) se rechaza en vez de leerse como cero " + str(malas), not malas)
        cnull = el.Cliente(clave="k", transporte=lambda *a: (200, {}, b'{"voice_id": null}'), dormir=lambda s: None,
                           cache=b / "cnull", registro=b / "rnull.jsonl")
        try:
            cnull.crear_voz("n", "d", "g")
            null_ok = False
        except el.ErrorElevenLabs:
            null_ok = True
        ok("crear voz con voice_id nulo no devuelve un ID inválido", null_ok)
        posts = []
        def api_cast(metodo, url, cab, cuerpo, espera):
            if metodo == "GET":
                return 200, {}, json.dumps({"tier": "creator", "character_limit": 100000, "character_count": 0}).encode()
            posts.append(url)
            return 503, {}, b"caido"
        cfg_c = {"personajes": {"px": {"descripcion": "d" * 30, "frase_casting": "f" * 120}},
                 "previews_por_diseno": 3, "modelo_diseno": "eleven_ttv_v3"}
        with patch.object(gv, "CASTING", b / "cast"):
            rc = []
            for _ in range(2):
                cc = el.Cliente(clave="k", transporte=api_cast, dormir=lambda s: None, cache=b / "ccast", registro=b / "rcast.jsonl")
                try:
                    rc.append(gv.casting(cfg_c, cc, ["px"]))
                except el.ErrorElevenLabs:
                    rc.append("error")
        ok("repetir un casting tras un 503 no vuelve a cobrar (marca de intento por personaje)",
           len(posts) == 1 and rc == ["error", 1] and (b / "cast" / "px.disenar.incierto").exists())
        # Con la marca de intento puesta, el casting no consulta la API (ni siquiera el saldo).
        llamadas = []
        def api_cuenta(metodo, url, cab, cuerpo, espera):
            llamadas.append(url)
            return 200, {}, b"{}"
        with patch.object(gv, "CASTING", b / "cast"):
            cm = el.Cliente(clave="k", transporte=api_cuenta, dormir=lambda s: None, cache=b / "cm", registro=b / "rm.jsonl")
            rm = gv.casting(cfg_c, cm, ["px"])
        ok("con una marca de casting pendiente no se contacta la API", rm == 1 and not llamadas)
        audio_b64 = __import__("base64").b64encode(b"\xff\xfb\x90\x00" + b"\x00" * 64).decode()
        def api_previews(previews):
            posts_p = []
            def api(metodo, url, cab, cuerpo, espera):
                if metodo == "GET":
                    return 200, {}, json.dumps({"tier": "creator", "character_limit": 100000, "character_count": 0}).encode()
                posts_p.append(url)
                return 200, {"character-cost": "360"}, json.dumps({"previews": previews}).encode()
            return api, posts_p
        api0, posts0 = api_previews([])
        with patch.object(gv, "CASTING", b / "cast0"):
            r0 = [gv.casting(cfg_c, el.Cliente(clave="k", transporte=api0, dormir=lambda s: None, cache=b / "c0",
                                              registro=b / "r0.jsonl"), ["px"]) for _ in range(2)]
        ok("un casting cobrado sin candidatas no se da por bueno ni se repite",
           r0 == [1, 1] and len(posts0) == 1 and (b / "cast0" / "px.disenar.incierto").exists())
        apim, postsm = api_previews([None, {"generated_voice_id": "g1", "audio_base_64": audio_b64, "duration_secs": 1.0}])
        with patch.object(gv, "CASTING", b / "castm"):
            rmal = gv.casting(cfg_c, el.Cliente(clave="k", transporte=apim, dormir=lambda s: None, cache=b / "cmal",
                                                registro=b / "rmal.jsonl"), ["px"])
            ficha_m = json.loads((b / "castm" / "casting.json").read_text(encoding="utf-8"))
        ok("una candidata malformada no hace perder la válida de la misma respuesta",
           rmal == 0 and [c["generated_voice_id"] for c in ficha_m["px"]] == ["g1"]
           and not (b / "castm" / "px.disenar.incierto").exists())
        apid, postsd = api_previews([{"generated_voice_id": "g1", "audio_base_64": audio_b64}])
        with patch.object(gv, "CASTING", b / "castd"):
            rd = gv.casting(cfg_c, el.Cliente(clave="k", transporte=apid, dormir=lambda s: None, cache=b / "cd",
                                              registro=b / "rd.jsonl"), ["px", "px"])
        ok("un personaje repetido en el mismo casting cobra un solo diseño", rd == 0 and len(postsd) == 1)
        apix, postsx = api_previews([{"generated_voice_id": "g", "audio_base_64": "WA=="},
                                     {"generated_voice_id": "g2", "audio_base_64": audio_b64, "duration_secs": 10 ** 400}])
        with patch.object(gv, "CASTING", b / "castx"):
            rx = gv.casting(cfg_c, el.Cliente(clave="k", transporte=apix, dormir=lambda s: None, cache=b / "cx",
                                              registro=b / "rx.jsonl"), ["px"])
            fx = json.loads((b / "castx" / "casting.json").read_text(encoding="utf-8"))
        ok("bytes que no son MP3 no se guardan como candidata y una duración 10**400 no tumba la respuesta",
           rx == 0 and [c["generated_voice_id"] for c in fx["px"]] == ["g2"])
        gets = []
        def api_ctrlc(metodo, url, cab, cuerpo, espera):
            if metodo == "GET":
                gets.append(url)
                if len(gets) > 1:
                    raise KeyboardInterrupt
                return 200, {}, json.dumps({"tier": "creator", "character_limit": 100000, "character_count": 0}).encode()
            return 200, {"character-cost": "360"}, json.dumps({"previews": [{"generated_voice_id": "g1", "audio_base_64": audio_b64}]}).encode()
        with patch.object(gv, "CASTING", b / "castk"):
            rk = gv.casting(cfg_c, el.Cliente(clave="k", transporte=api_ctrlc, dormir=lambda s: None, cache=b / "ck",
                                              registro=b / "rk.jsonl"), ["px"])
        filas_k = (b / "rk.jsonl").read_text(encoding="utf-8").splitlines() if (b / "rk.jsonl").exists() else []
        ok("Ctrl+C en la consulta final de saldo no pierde el registro del gasto",
           rk == 0 and len(filas_k) == 1 and json.loads(filas_k[0])["creditos_reales"] == 360)
        apiw, _ = api_previews([{"generated_voice_id": "gw", "audio_base_64": "WA==", "media_type": "audio/wav"},
                                {"generated_voice_id": "gi", "audio_base_64": __import__("base64").b64encode(bytes.fromhex("49443304000000000000")).decode()}])
        with patch.object(gv, "CASTING", b / "castw"):
            rw = gv.casting(cfg_c, el.Cliente(clave="k", transporte=apiw, dormir=lambda s: None, cache=b / "cw",
                                              registro=b / "rw.jsonl"), ["px"])
        ok("ni un WAV de un byte ni una ID3 sin tramas se guardan como MP3", rw == 1 and not list((b / "castw").glob("*.mp3")))
        def api_kb(metodo, url, cab, cuerpo, espera):
            if metodo == "GET":
                return 200, {}, json.dumps({"tier": "creator", "character_limit": 100000, "character_count": 0}).encode()
            raise KeyboardInterrupt
        with patch.object(gv, "CASTING", b / "castkb"):
            try:
                gv.casting(cfg_c, el.Cliente(clave="k", transporte=api_kb, dormir=lambda s: None, cache=b / "ckb",
                                             registro=b / "rkb.jsonl"), ["px"])
            except KeyboardInterrupt:
                pass
        filas_kb = [json.loads(x) for x in (b / "rkb.jsonl").read_text(encoding="utf-8").splitlines()] if (b / "rkb.jsonl").exists() else []
        ok("Ctrl+C esperando el POST del casting deja el gasto registrado como desconocido",
           any(f.get("lote", "").startswith("casting") and f.get("creditos_reales") is None for f in filas_kb))
        posts_c = []
        def api_crear(metodo, url, cab, cuerpo, espera):
            posts_c.append(url)
            return 200, {}, b'{"voice_id": null}'
        cfg_cr = {"personajes": {"px": {"descripcion": "d" * 30, "nombre_voz": "NR Px"}}}
        with patch.object(gv, "CASTING", b / "castm"), patch.object(gv, "CONFIG", b / "cfg_cr.json"):
            rcr = []
            for _ in range(2):
                ccr = el.Cliente(clave="k", transporte=api_crear, dormir=lambda s: None, cache=b / "ccr", registro=b / "rcr.jsonl")
                try:
                    rcr.append(gv.crear(cfg_cr, ccr, "px", 1))
                except el.ErrorElevenLabs:
                    rcr.append("error")
        ok("repetir 'crear' tras una respuesta inválida no envía otro POST",
           rcr == ["error", 1] and len(posts_c) == 1 and (b / "castm" / "px_1.crear.incierto").exists()
           and not (b / "cfg_cr.json").exists())
        fechas = [el.Cliente.resumen_suscripcion({"character_limit": 100, "character_count": 5, "tier": "creator",
                                                  "next_character_count_reset_unix": v})["renueva"] for v in (-1, 10 ** 30, "x")]
        ok("una fecha de renovación fuera de rango no rompe el resumen del saldo", fechas == ["?", "?", "?"])
        chtml = el.Cliente(clave="k", transporte=lambda *a: (200, {"character-cost": "5"}, b"<html>" + b"x" * 300), dormir=lambda s: None,
                           cache=b / "chtml", registro=b / "rhtml.jsonl")
        try:
            chtml.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
            html_ok = False
        except el.ErrorElevenLabs:
            html_ok = not list((b / "chtml").glob("*.bin")) and chtml.registrar("html", None, None, 1)["creditos_reales"] == 5
        ok("un 200 con HTML no se guarda como audio pagado pero su coste se registra", html_ok)


def main() -> int:
    # La suite nunca usa el cerrojo real de %LOCALAPPDATA% (lo comparte con VECTOR ZERO): un lote en curso no la hace
    # fallar y la suite no impide que arranque un lote. Se comprueba aparte que la ruta real queda fuera del repo.
    real = el.ruta_cerrojo_cuenta()
    ok("el cerrojo real es uno por cuenta en el PC (compartido con VECTOR ZERO), fuera del repo",
       real.parent.name == "elevenlabs-voces" and el.DIR_VOCES not in real.parents)
    with tempfile.TemporaryDirectory() as tc, \
         patch.object(el, "ruta_cerrojo_cuenta", lambda: Path(tc) / "elevenlabs-voces" / "lote.lock"):
        ok("la suite aísla el cerrojo en un directorio temporal", el.CerrojoLote().ruta == Path(tc) / "elevenlabs-voces" / "lote.lock")
        probar_cobros_inciertos()
        probar_cli()
        return _main()


def probar_cli() -> None:
    """La CLI, FFmpeg y los archivos son reales, con transporte, clave, espera y rutas aislados."""
    with tempfile.TemporaryDirectory() as t, ExitStack() as entorno:
        tmp = Path(t)
        api = Api()
        for nombre in ("SALIDA", "INDICE", "CANDIDATAS", "TOMAS"):
            entorno.enter_context(patch.object(gv, nombre))
        cfg, inv, _ = preparar(tmp, api)
        cfg["personajes"]["gc"]["voice_id"] = ""
        logs = tmp / "logs"
        entorno.enter_context(patch.multiple(gv, CONFIG=tmp / "config.json", CASTING=logs / "voces_casting",
                                            INVENTARIO=logs / "inventario.json"))
        gv.guardar_json(gv.CONFIG, cfg)
        clave = CLAVE
        cliente_real = el.Cliente
        esperas = []

        def cliente_falso(**opciones):
            opciones.setdefault("clave", clave)
            if opciones["clave"] is None:
                opciones["clave"] = clave
            return cliente_real(**opciones, transporte=api, dormir=esperas.append, cache=tmp / "cache",
                                registro=tmp / "registro.jsonl", reintentos=1)

        entorno.enter_context(patch.object(el, "Cliente", cliente_falso))

        def cli(*args):
            salida = io.StringIO()
            with redirect_stdout(salida), redirect_stderr(salida):
                codigo = gv.main(list(args))
            return codigo, salida.getvalue()

        invalidos = [
            ("--sin_red",), ("--tope=",), ("--tope=-1",), ("--tope=10", "--tope=20"), ("--top=3",),
            ("--solo=",), ("--solo=GC_1,",), ("--modelo=",), ("--prioridad=x",), ("--prioridad=0",), ("--sin-red=0",),
            ("casting", "gc", "--solo=GC_1"), ("casting", "--rehacer"), ("crear", "gc", "0"),
            ("fijar", "gc", "id", "--presupuesto"), ("--presupuesto", "--suscripcion"), ("--suscripcion", "--tope=10"),
        ]
        ok("la CLI rechaza opciones incorrectas antes de consultar o crear logs",
           all(cli(*args)[0] == 2 for args in invalidos) and not api.rutas and not logs.exists())
        ok("la CLI de casting no rediseña una voz asignada si falta logs",
           cli("casting", "arconte")[0] == 0 and (logs / ".gdignore").exists() and not api.rutas)
        coste = gv.costo_casting(cfg, ["gc"])
        rc, texto = cli("casting", "gc", "--presupuesto", "gc")
        ok("el presupuesto de casting deduplica y rechaza desconocidos sin red",
           rc == 0 and f"1 personajes: ~{coste}" in texto
           and cli("casting", "desconocido", "--presupuesto")[0] == 1 and not api.rutas)
        rc, texto = cli("casting", "gc", "--tope=0")
        ok("el tope de casting corta antes de llamar a la API", rc == 1 and "tope pedido" in texto and not api.rutas)
        ok("casting sin red no deja marca", cli("casting", "gc", "--sin-red")[0] == 1
           and not api.rutas and not list(logs.rglob("*.incierto")))
        ok("casting guarda candidatas, las reutiliza y acepta --rehacer desde la CLI",
           cli("casting", "gc", f"--tope={coste}")[0] == 0 and cli("casting", "gc")[0] == 0
           and api.disenos == 1 and cli("casting", "gc", "--rehacer", f"--tope={coste}")[0] == 0 and api.disenos == 2)
        ok("cada casting conserva los MP3 anteriores con su ID",
           sorted(p.name for p in gv.CASTING.glob("gc_1-*.mp3")) == ["gc_1-diseno_1.mp3", "gc_1-diseno_2.mp3"]
           and gv.leer_casting()["gc"][0]["archivo"] == "gc_1-diseno_2.mp3")
        antes = len(api.rutas)
        clave = ""
        rc, texto = cli("crear", "gc", "1")
        ok("crear sin clave o en modo sin red y TTS sin clave no dejan marcas",
           rc == 1 and "falta ELEVENLABS_API_KEY" in texto and cli("crear", "gc", "1", "--sin-red")[0] == 1)
        try:
            cliente_falso().tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
            sin_marca = False
        except el.ErrorElevenLabs:
            sin_marca = not list(tmp.rglob("*.incierto"))
        ok("ninguna de esas operaciones sin clave llega al transporte", sin_marca and len(api.rutas) == antes)
        clave = CLAVE
        ok("crear fija la candidata una vez, y el listado de voces usa la API simulada",
           cli("crear", "gc", "1", "--tope=0")[0] == cli("crear", "gc", "1")[0] == 0 and api.creaciones == 1
           and cliente_falso().voces()[0]["voice_id"] == "pre_1")
        gv.guardar_json(gv.INVENTARIO, inv)
        antes = len(api.rutas)
        ok("el presupuesto y una clave errónea se resuelven sin peticiones",
           cli("--presupuesto", "--solo=GC_1")[0] == 0 and cli("--solo=GC_1,TIPO")[0] == 1
           and cli("--solo=GC_1", "--tope=0")[0] == 1 and len(api.rutas) == antes)
        gestion = "/v1/user/subscription"
        api.respuestas[gestion] = [(401, {}, b"{}"), (200, {}, b"[]"), (200, {}, b"{}"),
                                    (503, {}, b"{}")]
        ok("la CLI explica el 401, el JSON no objeto y el saldo inválido",
           "Autenticación rechazada" in cli("--suscripcion")[1] and "objeto JSON" in cli("--suscripcion")[1]
           and "character_limit" in cli("--suscripcion")[1])
        ok("un 503 de consulta se reintenta", cli("--suscripcion")[0] == 0 and esperas == [2.0])

        ruta_gc = "/v1/text-to-speech/voz_creada_1"
        api.respuestas[ruta_gc] = [(429, {"retry-after": "3"}, b"{}")] * 2
        args = ("--prioridad=1", "--tope=100")
        rc, texto = cli(*args)
        ok("el lote se corta tras el 429, conserva el primer Ogg y no marca el rechazo",
           rc == 1 and "Límite de peticiones" in texto and esperas[-1] == 3.0
           and sorted(p.name for p in gv.SALIDA.glob("*.ogg")) == ["jefe3_1.ogg"] and not list(tmp.rglob("*.incierto")))
        ok("reanudar el lote tras el 429 solo pide la línea pendiente",
           cli(*args)[0] == 0 and len(api.tts) == 3 and (gv.SALIDA / "gc_1.ogg").exists())
        antes = len(api.rutas)
        ok("el lote repetido con tope cero y sin red usa las tres tomas en caché",
           cli("--prioridad=1", "--sin-red", "--tope=0")[0] == 0 and len(api.rutas) == antes)

        ruta_eco = "/v1/text-to-speech/voz_eco"
        api.respuestas[ruta_eco] = [TimeoutError("corte")]
        rc, texto = cli("--solo=ECO_1")
        ok("un corte de POST deja marca y no vuelve a pedir el mismo audio al reanudar",
           rc == 1 and "Se cortó la conexión" in texto and len(list(tmp.rglob("*.incierto"))) == 1
           and cli("--solo=ECO_1")[0] == 1 and api.rutas.count(("POST", ruta_eco)) == 1)
        antes = len(api.rutas)
        gv.INVENTARIO.write_text('{"lineas": [42]}', encoding="utf-8")
        rc, texto = cli("--presupuesto")
        ok("el inventario con esquema inválido tiene diagnóstico sin traceback ni peticiones",
           rc == 1 and "inventario.json" in texto and "Traceback" not in texto and len(api.rutas) == antes)


def _main() -> int:
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        api = Api()
        cfg, inv, cliente = preparar(tmp, api)
        lista = gv.trabajos(cfg, inv, 1, set())
        ok("prioridad 1 deja fuera hub y la consola (terminal)", [x["clave"] for x in lista] == ["JEFE3_1", "GC_1"])
        ok("2 tomas en jefe de ARCONTE, 1 en muerte de gc", [x["tomas"] for x in lista] == [2, 1])
        ok("gc se dice con su dirección (susurro, sin «gc:»)", lista[1]["texto"] == "[whispers] Copia guardada.")
        ok("el presupuesto no usa la red", gv.costo(lista, cliente, cfg, "eleven_v3") > 0 and not api.cabeceras)
        salida = gv.lote(cfg, lista, cliente, "eleven_v3", None, False)
        ok("el lote termina bien", salida == 0)
        ok("salen los .ogg en minúsculas", sorted(p.name for p in gv.SALIDA.glob("*.ogg")) == ["gc_1.ogg", "jefe3_1.ogg"])
        r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=codec_name,sample_rate,channels", "-of", "csv=p=0",
                            str(gv.SALIDA / "jefe3_1.ogg")], capture_output=True, text=True)
        ok("Ogg Vorbis mono a 32000 Hz", r.stdout.strip() == "vorbis,32000,1")
        ok("3 peticiones (2 tomas + 1)", len(api.tts) == 3)
        ok("candidatas de la toma doble guardadas", len(list(gv.CANDIDATAS.glob("jefe3_1_*.mp3"))) == 2)
        indice = json.loads(gv.INDICE.read_text(encoding="utf-8"))
        ok("índice con duración y toma", indice["JEFE3_1"]["toma"] == 1 and indice["JEFE3_1"]["duracion"] > 0.5)
        ok("registro de créditos del lote", json.loads((tmp / "reg.jsonl").read_text(encoding="utf-8").splitlines()[-1])["creditos_reales"] > 0)
        n = len(api.tts)
        cliente2 = el.Cliente(clave=CLAVE, transporte=api, dormir=lambda s: None, cache=tmp / "cache", registro=tmp / "reg.jsonl")
        gv.lote(cfg, lista, cliente2, "eleven_v3", None, False)
        ok("repetir el lote no paga nada", len(api.tts) == n and gv.costo(lista, cliente2, cfg, "eleven_v3") == 0)
        gv.TOMAS.write_text('{"JEFE3_1": 2}', encoding="utf-8")
        gv.lote(cfg, lista, cliente2, "eleven_v3", None, False)
        ok("la toma elegida a mano manda (sin pagar)", json.loads(gv.INDICE.read_text(encoding="utf-8"))["JEFE3_1"]["toma"] == 2 and len(api.tts) == n)
        texto_todo = "".join(p.read_text(encoding="utf-8", errors="replace") for p in tmp.rglob("*.json*")) + repr(cliente2)
        ok("la clave no queda en índice, caché ni registro", CLAVE not in texto_todo)
        ok("la clave solo va en la cabecera xi-api-key", all(c.get("xi-api-key") == CLAVE for c in api.cabeceras))

    with tempfile.TemporaryDirectory() as t:
        api = Api(libres=50)
        cfg, inv, cliente = preparar(Path(t), api)
        try:
            gv.lote(cfg, gv.trabajos(cfg, inv, 9, set()), cliente, "eleven_v3", None, False)
            ok("sin presupuesto no pide ni una línea", False)
        except el.SinPresupuesto:
            ok("sin presupuesto no pide ni una línea", not api.tts)

    with tempfile.TemporaryDirectory() as t:
        api = Api(tier="free")
        cfg, inv, cliente = preparar(Path(t), api)
        try:
            gv.lote(cfg, gv.trabajos(cfg, inv, 9, set()), cliente, "eleven_v3", None, False)
            ok("plan gratis (sin uso comercial): no genera", False)
        except el.SinPresupuesto:
            ok("plan gratis (sin uso comercial): no genera", not api.tts)

    with tempfile.TemporaryDirectory() as t:
        api = Api()
        cfg, inv, cliente = preparar(Path(t), api)
        try:
            gv.lote(cfg, gv.trabajos(cfg, inv, 9, set()), cliente, "eleven_v3", 5, False)
            ok("respeta --tope", False)
        except el.SinPresupuesto:
            ok("respeta --tope", not api.tts)

    with tempfile.TemporaryDirectory() as t:
        api = Api(rechazar_v3=True)
        cfg, inv, cliente = preparar(Path(t), api)
        gv.lote(cfg, gv.trabajos(cfg, inv, 1, {"GC_1"}), cliente, "eleven_v3", None, False)
        ok("si eleven_v3 da 422 usa el respaldo sin etiquetas",
           api.tts and api.tts[0]["model_id"] == "eleven_multilingual_v2" and api.tts[0]["text"] == "Copia guardada.")

    with tempfile.TemporaryDirectory() as t:
        api = Api()
        cfg, inv, cliente = preparar(Path(t), api, clave="")
        try:
            gv.lote(cfg, gv.trabajos(cfg, inv, 9, set()), cliente, "eleven_v3", None, False)
        except el.ErrorElevenLabs:
            pass
        ok("sin clave no llama a la red", not api.cabeceras)

    # Correcciones de la revisión de Codex (v2.6): respaldo reutilizable, modelo forzado sin etiquetas, fijar con
    # licencia, --sin-red sin red y un solo lote a la vez.
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        api = Api(rechazar_v3=True)
        cfg, inv, cliente = preparar(tmp, api)
        lista = gv.trabajos(cfg, inv, 1, {"GC_1"})
        gv.lote(cfg, lista, cliente, "eleven_v3", None, False)
        n = len(api.tts)
        sin_red = el.Cliente(clave=CLAVE, transporte=api, cache=tmp / "cache", registro=tmp / "reg.jsonl", sin_red=True)
        audio, _h, modelo = gv.tts(sin_red, cfg, lista[0], cfg["personajes"]["gc"]["voice_id"], "eleven_v3", 1)
        ok("lo resuelto con el respaldo sale de la caché con --sin-red", modelo == "eleven_multilingual_v2" and len(api.tts) == n)
        ok("lo resuelto con el respaldo no se vuelve a presupuestar", gv.costo(lista, sin_red, cfg, "eleven_v3") == 0)
        cfg_otro = dict(cfg, modelo_respaldo="eleven_turbo_v2_5")
        ok("si cambia modelo_respaldo la marca vieja no vale: se presupuesta", gv.costo(lista, sin_red, cfg_otro, "eleven_v3") > 0)
        ok("un lote con líneas sin generar devuelve error",
           gv.lote(cfg_otro, lista, sin_red, "eleven_v3", None, True) == 1)
        ogg = gv.SALIDA / "gc_1.ogg"
        marca = ogg.stat().st_mtime_ns
        gv.lote(cfg, lista, sin_red, "eleven_v3", None, True)
        sin_cambio = ogg.stat().st_mtime_ns == marca
        gv.lote(dict(cfg, lufs=cfg["lufs"] - 2), lista, sin_red, "eleven_v3", None, True)
        ok("cambiar la mezcla rehace el .ogg desde la caché (sin pagar)", sin_cambio and ogg.stat().st_mtime_ns != marca
           and len(api.tts) == n)
    with tempfile.TemporaryDirectory() as t:
        api = Api()
        cfg, inv, cliente = preparar(Path(t), api)
        gv.lote(cfg, gv.trabajos(cfg, inv, 1, {"GC_1"}), cliente, "eleven_multilingual_v2", None, False)
        ok("con --modelo=eleven_multilingual_v2 van sin etiquetas", api.tts and api.tts[0]["text"] == "Copia guardada.")
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        api = Api()
        config_real = gv.CONFIG
        gv.CONFIG = tmp / "voces.json"
        gv.CONFIG.write_text(config_real.read_text(encoding="utf-8"), encoding="utf-8")
        leer, transporte = el.leer_clave, el._transporte_urllib
        el.leer_clave, el._transporte_urllib = (lambda: CLAVE), api
        try:
            nombre = next(iter(json.loads(gv.CONFIG.read_text(encoding="utf-8"))["personajes"]))
            rc_clon = gv.main(["fijar", nombre, "clonada_1"])
            guardada = json.loads(gv.CONFIG.read_text(encoding="utf-8"))["personajes"][nombre].get("voice_id")
            rc_pre = gv.main(["fijar", nombre, "pre_1"])
            guardada_pre = json.loads(gv.CONFIG.read_text(encoding="utf-8"))["personajes"][nombre].get("voice_id")
            ok("fijar rechaza voces clonadas o de la Voice Library", rc_clon == 1 and guardada != "clonada_1")
            ok("fijar acepta una voz predeterminada", rc_pre == 0 and guardada_pre == "pre_1")
            antes = len(api.cabeceras)
            ok("--sin-red --suscripcion no toca la red", gv.main(["--sin-red", "--suscripcion"]) == 2 and len(api.cabeceras) == antes)
            with el.CerrojoLote():
                ok("con otro lote corriendo no arranca un segundo", gv.main(["--solo=GC_1"]) == 1)
            with el.CerrojoLote():
                ok("casting con --presupuesto también respeta el cerrojo", gv.main(["casting", "gc", "--presupuesto"]) == 1)
                ok("fijar también respeta el cerrojo", gv.main(["fijar", nombre, "pre_1"]) == 1)
        finally:
            gv.CONFIG = config_real
            el.leer_clave, el._transporte_urllib = leer, transporte
        cli = el.Cliente(clave=CLAVE, transporte=api, cache=tmp / "c2", registro=tmp / "r2.jsonl")
        trozo = cli._detalle(("x" * 590 + CLAVE).encode())
        ok("la clave se oculta antes de recortar el error", "sk_prueba" not in trozo and "SECRETA" not in trozo)
        sr = el.Cliente(clave=CLAVE, transporte=api, cache=tmp / "c3", registro=tmp / "r3.jsonl", sin_red=True)
        try:
            sr.tts("Falta en caché.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
            ok("--sin-red no pide una toma que falta", False)
        except el.ErrorElevenLabs:
            ok("--sin-red: una toma que falta no deja marca .incierto", not list((tmp / "c3").glob("*.incierto")))
        ruta = el.CerrojoLote().ruta
        ok("el cerrojo es uno por cuenta en el PC (compartido con VECTOR ZERO), fuera del repo",
           ruta == el.ruta_cerrojo_cuenta() and ruta.parent.name == "elevenlabs-voces" and el.DIR_VOCES not in ruta.parents)
        cli.peticiones, cli.peticiones_con_coste, cli.creditos_cabecera = 2, 2, 40
        fila = cli.registrar("atr", {"usados": 100, "libres": 0, "plan": "creator"}, {"usados": 190, "libres": 0, "plan": "creator"}, 2)
        ok("el registro separa el gasto del lote del movimiento del saldo de la cuenta",
           fila["creditos_reales"] == 40 and fila["movimiento_saldo_cuenta"] == 90)
        cli.peticiones, cli.peticiones_con_coste, cli.creditos_cabecera = 2, 0, 0
        fila = cli.registrar("sin_cab", {"usados": 100, "libres": 0, "plan": "creator"}, {"usados": 190, "libres": 0, "plan": "creator"}, 2)
        ok("sin cabecera de coste el gasto del lote es desconocido (no toma el movimiento de la cuenta)",
           fila["creditos_reales"] is None and fila["movimiento_saldo_cuenta"] == 90)
        cli.peticiones, cli.peticiones_con_coste, cli.creditos_cabecera = 2, 1, 20
        fila = cli.registrar("cab_parcial", {"usados": 100, "libres": 0, "plan": "creator"}, {"usados": 190, "libres": 0, "plan": "creator"}, 2)
        ok("con cabecera solo en parte de las peticiones el gasto del lote es desconocido (no una suma parcial)",
           fila["creditos_reales"] is None)
        cli.peticiones, cli.peticiones_con_coste, cli.creditos_cabecera = 0, 0, 0
        ok("un lote sin peticiones pagadas cuesta 0", cli.registrar("vacio", None, None, 0)["creditos_reales"] == 0)

    cfg = json.loads(gv.CONFIG.read_text(encoding="utf-8"))
    malos = [k for k, p in cfg["personajes"].items()
             if not (20 <= len(p["descripcion"]) <= 1000 and 100 <= len(p["frase_casting"]) <= 1000) or p.get("voice_id", None) is None]
    ok("descripciones (20..1000) y frases de casting (100..1000) válidas " + str(malos), not malos)
    ok("la configuración no guarda secretos", "sk_" not in gv.CONFIG.read_text(encoding="utf-8"))
    print("PRUEBAS ELEVENLABS: " + ("OK" if not fallos else f"{len(fallos)} FALLOS"))
    return 0 if not fallos else 1


if __name__ == "__main__":
    sys.exit(main())
