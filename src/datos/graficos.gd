class_name DatosGraficos
extends RefCounted

## V2.2 (rendimiento): presets de calidad gráfica, detección de la GPU, escala de resolución, brillo/gamma y
## renderizador. Solo datos: la lógica está en Ajustes (aplicar y guardar), InfoGpu (detección) y los nodos de arte.

## Presets en orden de menos a más calidad. «Alto» es el aspecto de siempre (los valores de serie de Guardado.nuevo).
const PRESETS_ORDEN: Array[String] = ["bajo", "medio", "alto", "ultra"]
## Al tocar a mano un ajuste que gobierna un preset y no coincidir con ninguno.
const PERSONALIZADO: String = "personalizado"
const PRESET_DEFECTO: String = "alto"
## Sin datos de la GPU (o desconocida) se recomienda este.
const PRESET_DESCONOCIDA: String = "medio"

## Qué gobierna cada preset:
## - luces_max: PointLight2D encendidas a la vez (Luces.tope); destellos_luz: destellos de luz breves vivos a la vez.
## - particulas: % de partículas por sistema; brillo_calidad: glow del WorldEnvironment (DatosArte.GLOW_PERFILES).
## - fondo_animado: «completo» redibuja el fondo de la zona cada fotograma; «reducido» a FONDO_REDUCIDO_HZ.
## - onda: distorsión de la onda de choque (explosiones, jefes); sombras: LightOccluder2D de las paredes (sala nueva).
## - escala_resolucion: % de la resolución de render (100 = nativa; menos = render interno reducido).
const PRESETS: Dictionary[String, Dictionary] = {
	"bajo": {"luces_max": 8, "destellos_luz": 0, "particulas": 50, "brillo_calidad": "apagado", "fondo_animado": "reducido",
		"onda": false, "sombras": false, "escala_resolucion": 67},
	"medio": {"luces_max": 20, "destellos_luz": 5, "particulas": 75, "brillo_calidad": "medio", "fondo_animado": "completo",
		"onda": true, "sombras": false, "escala_resolucion": 100},
	"alto": {"luces_max": 40, "destellos_luz": 10, "particulas": 100, "brillo_calidad": "alto", "fondo_animado": "completo",
		"onda": true, "sombras": false, "escala_resolucion": 100},
	"ultra": {"luces_max": 60, "destellos_luz": 14, "particulas": 100, "brillo_calidad": "alto", "fondo_animado": "completo",
		"onda": true, "sombras": true, "escala_resolucion": 100},
}
## Claves que gobierna un preset (tocar una a mano lo deja en «Personalizado» si ya no coincide con ninguno).
const CLAVES_PRESET: Array[String] = ["luces_max", "destellos_luz", "particulas", "brillo_calidad", "fondo_animado", "onda",
	"sombras", "escala_resolucion"]

## Opciones sueltas de Gráficos (cada valor de un preset está en su lista).
const LUCES_OPCIONES: Array[int] = [8, 20, 40, 60]
const DESTELLOS_OPCIONES: Array[int] = [0, 5, 10, 14]
const PARTICULAS_OPCIONES: Array[int] = [25, 50, 75, 100]
const BRILLO_OPCIONES: Array[String] = ["apagado", "bajo", "medio", "alto"]
const FONDO_OPCIONES: Array[String] = ["completo", "reducido"]
## Hz a los que se redibuja el fondo animado en «reducido».
const FONDO_REDUCIDO_HZ: float = 20.0

## Escala de resolución (%). 100 = nativa (estiramiento canvas_items: todo se dibuja a la resolución de la ventana).
## Por debajo de 100 el juego se dibuja a su resolución lógica (1280×720, ampliada al aspecto de la ventana) y se
## escala a la ventana: el porcentaje real depende de la ventana (1080p → 67 %, 1440p → 50 %, 720p → 100 %).
## Godot no permite una escala 2D fraccionaria en la ventana raíz sin meter todo el juego en un SubViewport.
const ESCALA_NATIVA: int = 100
const ESCALA_MIN: int = 50

## Brillo y gamma de la imagen final (Opciones > Pantalla). Neutros = el aspecto de siempre (la capa ni se crea).
const BRILLO_MIN: float = 0.5
const BRILLO_MAX: float = 1.5
const BRILLO_NEUTRO: float = 1.0
const GAMMA_MIN: float = 0.6
const GAMMA_MAX: float = 1.6
const GAMMA_NEUTRO: float = 1.0
## Capa de la corrección final (por encima de menús, HUD, cinemáticas, filtro de daltonismo y velo de precalentado).
const CAPA_IMAGEN: int = 126
## Patrón de referencia de Opciones: grises en sRGB de casi negro a blanco (el 2.º apenas debe verse sobre el 1.º).
const PATRON_GRISES: Array[float] = [0.0, 0.03, 0.08, 0.16, 0.3, 0.5, 0.75, 1.0]
const PATRON_CASILLA: Vector2 = Vector2(36, 28)

## Límites de FPS que se ofrecen (0 = sin límite).
const LIMITES_FPS: Array[int] = [0, 30, 60, 90, 120, 144, 165, 240]

## Renderizador: auto (Forward+ con el respaldo del motor), vulkan (Forward+) o compatibilidad (OpenGL 3.3).
const RENDERIZADORES: Array[String] = ["auto", "vulkan", "compatibilidad"]
const RENDERIZADOR_DEFECTO: String = "auto"
const METODO_COMPATIBILIDAD: String = "gl_compatibility"
const ARGS_COMPATIBILIDAD: Array[String] = ["--rendering-method", "gl_compatibility", "--rendering-driver", "opengl3"]
## Argumentos del motor que eligen el renderizador (se quitan al relanzar con otro), con valor detrás.
const ARGS_RENDER_CON_VALOR: Array[String] = ["--rendering-method", "--rendering-driver", "--gpu-index"]
## Marca (argumento de usuario) de un proceso ya relanzado: nunca se relanza dos veces seguidas.
const ARG_RELANZADO: String = "--relanzado"
## Argumentos de usuario con los que nunca se relanza (bot, rendimiento, pruebas).
const ARGS_SIN_RELANZAR: Array[String] = ["--bot", "--perf", "--solo=", "--sin-relanzar"]

## Detección de la GPU por el nombre del adaptador (en minúsculas). Se mira en este orden: software → bajo,
## integrada antigua → bajo, integrada moderna o dedicada modesta → medio, dedicada → alto.
const GPU_SOFTWARE: Array[String] = ["llvmpipe", "swiftshader", "microsoft basic", "softpipe", "lavapipe"]
const GPU_BAJA: Array[String] = ["intel(r) hd", "intel hd", "uhd graphics", "intel(r) uhd", "gma ", "radeon r2", "radeon r3",
	"radeon r4", "radeon r5", "radeon hd", "geforce 9", "geforce gt 6", "geforce gt 7", "geforce 8", "mali", "adreno", "powervr"]
const GPU_MEDIA: Array[String] = ["iris", "intel(r) arc(tm) graphics", "intel arc graphics", "radeon(tm) graphics",
	"radeon graphics", "radeon vega", "vega 8", "vega 11", "radeon 6", "radeon 7", "radeon 8", "geforce mx", "geforce gt 10",
	"geforce gtx 6", "geforce gtx 7", "geforce gtx 9", "940mx", "930mx", "920mx", "radeon rx 4", "radeon rx 550", "radeon rx 560",
	"radeon r7", "radeon r9"]

## Números de daño ocultos que se guardan para reutilizar (Efectos.numero_dano).
const POOL_NUMEROS: int = 32
## V2.4: tamaños máximos de pools por sala para eliminar picos de creación/liberación durante dashes y hordas.
const POOL_PARTICULAS: int = 24
const POOL_FX: int = 32
const POOL_ESTELAS: int = 24
const POOL_DESTELLOS: int = 12
