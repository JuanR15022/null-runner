# NULL//RUNNER en Steam — checklist (V2.2)

Estado al 25 nov 2026, build 2.2.0. Basado en `docs/investigacion/steam.md` (páginas oficiales de Steamworks leídas por un
subagente). Lo marcado **verificar en Steamworks** no salió confirmado en esa lectura: comprobarlo allí antes de usarlo.

## 1. HECHO (en el juego y en el repositorio)

| Qué | Dónde |
|---|---|
| Audio: maestro, música, efectos, interfaz y voces (buses propios), silenciar sin foco | Opciones > Sonido · `DatosSonido.BUSES`, `Sonido.bus_de` · `tests/test_buses_audio.gd` |
| Pausa automática al perder el foco (ajuste, de serie activo; nunca en --bot/--perf/headless) | `src/plataforma/vigia.gd` · `tests/test_errores.gd` |
| Controles: remapeo de todas las acciones de teclado, ratón y mando (también los sticks), «Restaurar valores» | Opciones > Teclado / Mando · `tests/test_remapeo.gd` |
| Sensibilidad e inversión X/Y del stick derecho, zonas muertas, vibración sí/no + intensidad 0–100 %, ataque fijo | Opciones > Mando y Accesibilidad · `ControlHumano.ajustar_apuntado` |
| Accesibilidad: texto 100/115/130/150 %, contraste alto, tamaño y fondo de subtítulos, rótulos de sonidos ([Alarma]), daltonismo (paleta + filtro), reducir destellos, sacudida, velocidad 70–100 %, modo asistido (−30/−50 % daño, más invulnerabilidad, auto-apuntado; marcado en récords) | Opciones > Accesibilidad · `src/ui/accesibilidad.gd`, `DatosAccesibilidad` · `tests/test_accesibilidad.gd` |
| Español e inglés completos (ninguna clave vacía ni sin fila; sin textos a pelo) | `i18n/textos.csv` · `tests/test_i18n.gd` |
| Guardado en la ruta estándar y ajustes de máquina fuera de la nube (`ajustes.json`, migrado del guardado) | §3 · `Ajustes.cargar_archivo` · `tests/test_ajustes_archivo.gd` |
| Logros preparados para Steam: 37 con API name, capa de plataforma nula/Steam | `src/plataforma/`, `DatosPlataforma.STEAM_LOGROS`, `store/logros.csv` · `tests/test_plataforma.gd` |
| Steam Deck: paneles caben en 1280x800 y 1280x720, letra mínima 12 px, con mando nunca se ven teclas | `Tema.encajar`, `Tema.tamano_letra` · `tests/test_steam_deck.gd` |
| Créditos desplazables (con declaración de IA) y Licencias del motor; versión 2.2.0 en el menú y en Opciones | `src/ui/creditos.gd` · `tests/test_creditos.gd` |
| Errores sin cierre brusco: guardado ilegible → aviso con opciones; fallo de escritura → aviso y reintento; mando desconectado → pausa; cinemática con errores → se salta; registro `user://logs/errores.log` rotado (~200 KB) | `src/plataforma/vigia.gd`, `registro_errores.gd`, `Guardado.fallo_escritura` · `tests/test_errores.gd` |
| Botón «Abrir carpeta de guardado y registros» | Opciones (raíz) |
| Página de tienda: descripciones es/en, características, etiquetas, requisitos, guion del tráiler, lista de capturas, cápsulas e iconos | `store/` |

## 2. FALTA y SOLO JUAN puede hacerlo (en este orden)

1. **Cuenta de Steamworks**: entrar en https://partner.steamgames.com con su cuenta de Steam, firmar el acuerdo de
   distribución (NDA) y rellenar identidad, **datos fiscales** (formulario de impuestos; el titular debe coincidir con el
   nombre legal; la verificación puede tardar hasta 30 días) y **datos bancarios**.
2. **Steam Direct**: pagar la cuota de **100 USD** por el juego. Se crea el **App ID** (anotarlo; hace falta abajo).
   Desde el pago hay que esperar **21 días** antes de poder lanzar.
3. **Página de tienda** (Steamworks > App > Store page): pegar `store/descripcion_es.md` / `descripcion_en.md`, subir
   las cápsulas de `store/capsulas/` (verificar en Steamworks las «Graphical Asset Rules»: solo logo y arte), las
   capturas (§ `store/capturas/LEEME.md`), el tráiler y los requisitos (`store/requisitos.md`). Etiquetas: `store/etiquetas.md`.
   La página «Próximamente» debe estar pública **al menos 2 semanas** antes del lanzamiento. Revisión de Valve: 1–5 días.
4. **Encuesta de contenido** (clasificación por edades): declarar violencia de fantasía (sin sangre), sin lenguaje adulto ni
   contenido sexual, sin compras dentro del juego, sin funciones en línea.
5. **Declaración de uso de IA** (dentro de la encuesta): contenido pre-generado con IA durante el desarrollo (código, arte
   por código, música y efectos sintetizados, textos y traducción), revisado por una persona; nada generado en vivo. Texto
   listo al final de `store/descripcion_es.md`.
6. **Precio y fecha** de lanzamiento (y si habrá descuento de lanzamiento).
7. **Logros** (Steamworks > Stats & Achievements): crear los 37 de `store/logros.csv` con su API name exacto, nombre y
   descripción en los dos idiomas y «oculto» según la columna. Iconos 256x256 conseguido/no conseguido (formato exacto:
   verificar en Steamworks); la columna `icono` sugiere el nombre de archivo (falta dibujarlos).
8. **Steam Cloud**: configurar Auto-Cloud como en §3 y publicar los cambios.
9. **Depots y subida con SteamPipe** (verificar en Steamworks el detalle; es el proceso estándar):
   1. Exportar: `bash tools/exportar.sh` (deja `build/`).
   2. Descargar el **Steamworks SDK** desde Steamworks > SDK (incluye `tools/ContentBuilder` con `steamcmd`).
   3. En `ContentBuilder/scripts/` crear `app_build_<APPID>.vdf` y `depot_build_<DEPOTID>.vdf` (el depot de Windows lo crea
      Steamworks al registrar la app; ver Steamworks > SteamPipe > Depots). Ejemplo:
      ```
      "AppBuild" { "AppID" "<APPID>" "Desc" "NULL//RUNNER 2.2.0" "ContentRoot" "..\content\" "BuildOutput" "..\output\"
        "Depots" { "<DEPOTID>" "depot_build_<DEPOTID>.vdf" } }
      "DepotBuild" { "DepotID" "<DEPOTID>" "FileMapping" { "LocalPath" "*" "DepotPath" "." "Recursive" "1" } }
      ```
   4. Copiar el contenido de `build/` a `ContentBuilder/content/`.
   5. `steamcmd +login <usuario> +run_app_build ..\scripts\app_build_<APPID>.vdf +quit` (pide Steam Guard la primera vez).
   6. En Steamworks > SteamPipe > Builds, poner la build en la rama `default` y configurar el **launch option**
      (ejecutable `NULL--RUNNER.exe` o el nombre que deje `tools/exportar.sh`).
10. **Revisión de la build** por Valve (1–5 días) y botón de lanzamiento cuando pasen los 21 días y las 2 semanas.

## 3. Guardado en la nube (Auto-Cloud)

El juego guarda en la ruta estándar de Godot: `%APPDATA%\Godot\app_userdata\NULL--RUNNER\` (no se mueve: es estándar y
moverla arriesga las partidas de Juan).

| Archivo | ¿Nube? | Por qué |
|---|---|---|
| `guardado.json` | **Sí** | Progreso: meta, historia, partida en curso, récords, logros del juego |
| `guardado.json.bak`, `guardado.v1.bak`, `guardado.v2.bak` | Opcional (sí) | Copias de seguridad de migraciones y de un guardado ilegible |
| `ajustes.json`, `ajustes.json.bak` | **No** | Ajustes de esta máquina: vídeo, audio, teclas, accesibilidad |
| `guardado.json.tmp`, `ajustes.json.tmp` | No | Temporales de la escritura atómica |
| `logs/` (errores.log, godot.log) | No | Registros locales |

Configuración (Steamworks > App > Cloud > Auto-Cloud; nombres de los campos: verificar en Steamworks):
- Cuota por usuario: 1 MB · Número máximo de archivos: 10.
- Ruta raíz 1: Root = `WinAppDataRoaming`, Subdirectory = `Godot/app_userdata/NULL--RUNNER`, Pattern = `guardado.json`, Recursive = No.
- Ruta raíz 2 (opcional): misma raíz y subcarpeta, Pattern = `guardado*.bak`, Recursive = No.
- No añadir `ajustes.json` ni `*.tmp` ni `logs`.

Detalle: el guardado conserva por compatibilidad una copia de los ajustes (el esquema la exige y así las versiones
anteriores siguen cargando), pero al arrancar mandan los de `ajustes.json` de la máquina; solo en una máquina sin
`ajustes.json` (primera vez) se toman los del guardado y la resolución se ajusta sola si no cabe.

## 4. Logros y capa de plataforma

- Capa: `Plataforma` (`src/plataforma/plataforma.gd`): `iniciar`, `hay_plataforma`, `desbloquear_logro(id)`,
  `fijar_estadistica`, `nombre_usuario`, `procesar`, `cerrar`. Sin Steam es nula (cero errores y avisos).
- `PlataformaSteam` (`steam.gd`) solo se activa si en tiempo de ejecución existe el singleton `Steam`
  (`Engine.has_singleton("Steam")`); todas las llamadas van por `call` tras `has_method`, así el proyecto compila sin el plugin.
  Métodos usados (GodotSteam 4.x, **verificar con la versión instalada**): `steamInitEx` (o `steamInit`), `setAchievement`,
  `storeStats`, `setStatInt`, `getPersonaName`, `run_callbacks`, `steamShutdown`.
- Al desbloquear un logro en el juego (`Logros.desbloquear`) se envía a Steam; al arrancar se re-sincronizan los ya logrados
  (los ganados sin Steam o en otra máquina) y las estadísticas `STAT_PARTIDAS` y `STAT_VICTORIAS` (crearlas en Steamworks
  como enteros si se quieren; si no existen, no pasa nada).
- Tabla de API names: `DatosPlataforma.STEAM_LOGROS` (los nuevos sin fila usan `ACH_<ID>`); `store/logros.csv` se regenera con
  `./tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . -s tools/gen_logros_steam.gd` y
  `tests/test_plataforma.gd` falla si se queda atrás.

## 5. OPCIONAL

### GodotSteam (no instalado en esta versión)
- Escaneo hecho por el arquitecto (25 nov): GDExtension **4.24** para Godot 4.4+, sha256
  `d4358888959a03f4df0c71aafbcdca8f34b8cb9d4522aa5c8454f0e9e3debbf7`, descargada en `tools/dl/godotsteam` (fuera del
  proyecto, con `.gdignore`). SkillSpector `--no-llm`: CRITICAL 89/100 «DO NOT INSTALL», pero los 21 hallazgos HIGH son todos
  SC9/AE7 (binarios .dll/.so que no puede analizar por dentro); ningún hallazgo de patrones en los .gd ni en el manifiesto.
- **Veredicto a mano del arquitecto: NO instalado en la 2.2.0**; la capa de plataforma funciona sin él. Instalarlo es
  **decisión de Juan cuando tenga el App ID**.
- Pasos para cuando se decida:
  1. Volver a pasar SkillSpector a la versión que se vaya a usar (y comparar el sha256 con el publicado en Codeberg:
     codeberg.org/godotsteam/godotsteam; el repositorio de GitHub está archivado). Licencia MIT.
  2. Copiar la carpeta `addons/godotsteam/` de la GDExtension al proyecto (con su `.gdextension` y los binarios de Windows).
  3. Para probar desde el editor o la build sin pasar por Steam: un `steam_appid.txt` con el App ID junto al ejecutable (y en
     la raíz del proyecto para el editor). **No** subir `steam_appid.txt` al depot de Steam.
  4. El App ID también puede pasarse a `steamInitEx` si la versión lo pide (verificar la firma en la documentación de GodotSteam).
  5. Correr `tests/test_plataforma.gd` y una partida: con Steam abierto, `Plataforma.nombre()` debe dar «steam».
  6. Añadir los binarios de GodotSteam y `steam_api64.dll` a la exportación (`export_presets.cfg`) y revisar CREDITS.md (licencia MIT de GodotSteam y aviso del Steamworks SDK).

### Steam Input
El juego ya entiende Xbox y PlayStation de forma nativa (SDL de Godot). En Steamworks > Steam Input se puede marcar «el
juego usa la API de entrada nativa / soporte de mando completo» y opcionalmente publicar una configuración por defecto.
Verificar en Steamworks qué opción evita que Steam Input traduzca el mando a teclado.

### Cromos, emoticonos y fondos
Steam los habilita tras cierto volumen de ventas (verificar en Steamworks). Se pueden generar con `tools/arte/` cuando toque.

## 6. Pendiente técnico (no es de Juan)
- Tomar las 10 capturas a 1920x1080 (`store/capturas/LEEME.md`) y regenerar las cápsulas con ellas.
- Dibujar los iconos de logro 256x256 (conseguido / no conseguido).
- Medir requisitos mínimos y recomendados (`docs/REQUISITOS.md`, agente de rendimiento) y pasarlos a `store/requisitos.md`.
- Probar en un Steam Deck real (o Proton) a 1280x800 con los ajustes por defecto (30 fps estables).
- Probar a mano un mando físico desconectándolo en plena partida y Alt+Tab (foco) con ventana.
