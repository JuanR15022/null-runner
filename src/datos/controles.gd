class_name DatosControles
extends RefCounted

## Fase 6: acciones que se pueden reasignar (teclado/ratón y mando), sus nombres y los números de las opciones.
## Los valores por defecto son los de project.godot (se copian al arrancar, antes de aplicar lo guardado).

## Acciones de juego reasignables, en el orden en que salen en Opciones.
const ACCIONES: Array[StringName] = [&"mover_arriba", &"mover_abajo", &"mover_izq", &"mover_der", &"atacar", &"habilidad",
	&"dash", &"interactuar", &"usar_objeto", &"cambiar_arma", &"mapa", &"pausa"]
## Solo en el mando: stick derecho y pulsaciones de stick.
const ACCIONES_MANDO: Array[StringName] = [&"apuntar_arriba", &"apuntar_abajo", &"apuntar_izq", &"apuntar_der",
	&"auto_apuntado", &"minimapa"]
## Clave de texto de cada acción.
const NOMBRES: Dictionary[StringName, String] = {&"mover_arriba": "ACCION_MOVER_ARRIBA", &"mover_abajo": "ACCION_MOVER_ABAJO",
	&"mover_izq": "ACCION_MOVER_IZQ", &"mover_der": "ACCION_MOVER_DER", &"atacar": "TECLA_ATACAR", &"habilidad": "TECLA_HABILIDAD",
	&"dash": "TECLA_DASH", &"interactuar": "TECLA_USAR", &"usar_objeto": "ACCION_USAR_OBJETO", &"cambiar_arma": "ACCION_CAMBIAR_ARMA", &"mapa": "TECLA_MAPA",
	&"pausa": "TECLA_PAUSA", &"apuntar_arriba": "ACCION_APUNTAR_ARRIBA", &"apuntar_abajo": "ACCION_APUNTAR_ABAJO",
	&"apuntar_izq": "ACCION_APUNTAR_IZQ", &"apuntar_der": "ACCION_APUNTAR_DER",
	&"auto_apuntado": "ACCION_AUTO_APUNTADO", &"minimapa": "ACCION_MINIMAPA"}
## Dispositivos de una asignación.
const TECLADO: StringName = &"teclado"
const MANDO: StringName = &"mando"
## Tipos de dispositivo activo y familias de mando.
const TIPO_TECLADO: StringName = &"teclado"
const TIPO_PLAYSTATION: StringName = &"playstation"
const TIPO_XBOX: StringName = &"xbox"
const TIPO_GENERICO: StringName = &"generico"
const ICONOS_MANDO_MODOS: Array[String] = ["auto", "playstation", "xbox"]
## Detección de mandos PlayStation / Xbox por vendor_id, product_id y nombre.
const SONY_VENDOR_ID: int = 0x054C
const SONY_PRODUCT_IDS: Array[int] = [0x0CE6, 0x0DF2, 0x05C4, 0x09CC]
const NOMBRES_PLAYSTATION: Array[String] = ["dualsense", "ps5", "ps4", "dualshock"]
const NOMBRES_XBOX: Array[String] = ["xbox", "xinput"]
## Un eje del mando cuenta como pulsado al pasar de este valor (al capturar en Opciones).
const UMBRAL_EJE: float = 0.6
## Gatillos analógicos (L2/R2): umbral configurable con histéresis para evitar rebotes.
const UMBRAL_GATILLO_MIN: float = 0.1
const UMBRAL_GATILLO_MAX: float = 0.9
const UMBRAL_GATILLO_DEFECTO: float = 0.35
const HISTERESIS_GATILLO: float = 0.1
## Alcance (px) del auto-apuntado opcional en mando cuando el stick derecho está en reposo.
const AUTO_APUNTADO_RADIO: float = 260.0
## V2.1 · stick derecho. Letra del glifo por eje de stick (iconos `ps_rs_arriba`, `xbox_ls_izq`...).
const ICONOS_STICK_LADO: Dictionary[int, String] = {JOY_AXIS_LEFT_X: "ls", JOY_AXIS_LEFT_Y: "ls", JOY_AXIS_RIGHT_X: "rs", JOY_AXIS_RIGHT_Y: "rs"}
## Retícula de apuntado (solo con mando): distancia al personaje (px), radio, grosor, alfa con el stick inclinado y suelto.
const RETICULA_DISTANCIA: float = 76.0
const RETICULA_RADIO: float = 7.0
const RETICULA_GROSOR: float = 1.6
const RETICULA_ALFA_ACTIVA: float = 0.95
const RETICULA_ALFA_SUELTA: float = 0.28
const RETICULA_GIRO: float = 1.4
const RETICULA_COLOR: Color = Color("#29f0ff")
## Ayuda de apuntado suave (opcional, con el stick derecho inclinado): cono (grados) y alcance (px) en que se busca un
## enemigo, y rapidez con que la mira se pega a él (1/s; el giro máximo por segundo evita saltos bruscos).
const AYUDA_SUAVE_CONO: float = 14.0
const AYUDA_SUAVE_ALCANCE: float = 340.0
const AYUDA_SUAVE_RAPIDEZ: float = 9.0
const AYUDA_SUAVE_GIRO_MAX: float = 7.0
## Listas desplazables de los menús (V2.1: todas; antes solo récords): px por segundo con el stick derecho a fondo y su zona muerta.
const DESPLAZAR_STICK_VELOCIDAD: float = 520.0
const DESPLAZAR_STICK_ZONA: float = 0.3
## V2.2 · stick izquierdo en los menús (NavegadorStick): inclinación mínima para mover el foco (si la zona muerta de
## Opciones es mayor, manda esa), histéresis para soltar sin rebotes, retardo antes de repetir y paso de repetición (s).
## V2.5: el umbral es radial (inclinación total, no la de un eje: una diagonal también navega), el retardo y la repetición
## son los mismos para el stick, la cruceta y las flechas, y se miden en tiempo real (no les afecta Engine.time_scale).
const NAV_STICK_UMBRAL: float = 0.5
const NAV_STICK_HISTERESIS: float = 0.15
const NAV_STICK_RETARDO: float = 0.35
const NAV_STICK_REPETICION: float = 0.12
## V2.5: segundos tras soltar el stick en que la dirección contraria se toma por el rebote del muelle (no da un paso).
const NAV_STICK_REBOTE: float = 0.12
## Inclinación a partir de la cual la dirección contraria dentro de esa ventana sí cuenta (un empujón a fondo, no un rebote).
const NAV_STICK_REBOTE_FUERZA: float = 0.85
## V2.5: paso máximo (s) que cuenta el navegador por fotograma si Engine.time_scale es 0 (se mide con el reloj real).
const NAV_PASO_MAXIMO: float = 0.1
## V2.5 (B-048b): un stick que no cambia más de este margen en estos ms se da por deriva y deja al ratón recuperar el control.
const STICK_CAMBIO_MINIMO: float = 0.1
const STICK_QUIETO_MS: int = 1500
## V2.5: pantalla «Probar mando» (Opciones > Mando): registro en user://logs, su tamaño máximo antes de rotar (bytes) y
## cada cuánto (s) escribe una línea con el estado aunque no cambie nada.
const PRUEBA_MANDO_LOG: String = "user://logs/mando.log"
const PRUEBA_MANDO_LOG_MAX: int = 200 * 1024
const PRUEBA_MANDO_LOG_PERIODO: float = 1.0
const PRUEBA_MANDO_CAMBIO_EJE: float = 0.05
## Segundos que espera la captura de una tecla antes de cancelarse sola.
const CAPTURA_SEGUNDOS: float = 6.0
## Zona muerta y sensibilidad del stick: límites y paso de los deslizadores.
const ZONA_MUERTA_MIN: float = 0.05
const ZONA_MUERTA_MAX: float = 0.6
const SENSIBILIDAD_MIN: float = 0.5
const SENSIBILIDAD_MAX: float = 2.0
## V2.2: sensibilidad de apuntado del stick derecho (multiplica la inclinación antes de su zona muerta).
const SENSIBILIDAD_APUNTADO_MIN: float = 0.5
const SENSIBILIDAD_APUNTADO_MAX: float = 2.0
## Volumen de prueba y efectos: paso de los deslizadores en %.
const PASO_PORCENTAJE: float = 5.0
## Resoluciones de ventana que se ofrecen (solo las que caben en el monitor).
const RESOLUCIONES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080),
	Vector2i(2560, 1440), Vector2i(3840, 2160)]
## Bordes y barra de título mínimos de una ventana (px) cuando aún no se pueden medir (la ventana debe caber entera).
const VENTANA_DECORACION: Vector2i = Vector2i(16, 40)
const MODOS_PANTALLA: Array[String] = ["completa", "ventana", "sin_bordes"]
const MODOS_VSYNC: Array[String] = ["apagado", "encendido", "adaptativo", "mailbox"]
## V2.2: las listas de Gráficos viven en DatosGraficos (estas quedan como alias).
const LIMITES_FPS: Array[int] = DatosGraficos.LIMITES_FPS
const CALIDADES_BRILLO: Array[String] = DatosGraficos.BRILLO_OPCIONES
const ESCALAS_PARTICULAS: Array[int] = DatosGraficos.PARTICULAS_OPCIONES
const OPCIONES_LUCES_MAX: Array[int] = DatosGraficos.LUCES_OPCIONES
const IDIOMAS: Array[String] = ["es", "en"]
## Vibración del mando: [débil, fuerte, segundos] por motivo.
const VIBRACION: Dictionary[StringName, Array] = {
	&"golpe": [0.35, 0.55, 0.16],
	&"critico": [0.22, 0.35, 0.08],
	&"explosion": [0.45, 0.85, 0.25],
	&"dash": [0.16, 0.0, 0.06],
	&"muerte": [0.6, 1.0, 0.45],
	&"jefe": [0.5, 0.9, 0.45],
	&"jefe_fase": [0.6, 1.0, 0.6],
	&"jefe_derrotado": [0.7, 1.0, 0.55],
	&"nivel": [0.18, 0.24, 0.14],
}
const VIBRACION_EXPLOSION_RADIO: float = 220.0
## Barra de luz DualSense (V2-2): colores por estado/clase/jefe.
const LUZ_MENU: Color = Color(0.08, 0.1, 0.16)
const LUZ_APAGADA: Color = Color(0.0, 0.0, 0.0)
const LUZ_PELIGRO: Color = Color("#ff243c")
const LUZ_VIDA_BAJA: float = 0.25
const LUZ_PARPADEO_HZ: float = 4.0
const LUZ_CLASE: Dictionary[StringName, Color] = {
	&"rompehielos": Color("#29f0ff"),
	&"script_kiddie": Color("#b6ff3c"),
	&"rootkit": Color("#c77dff"),
	&"daemonista": Color("#ff9e3d"),
	&"phreaker": Color("#3dffb0"),
}
const LUZ_JEFE: Dictionary[StringName, Color] = {
	&"cerbero": Color("#ff9a3c"),
	&"archivista": Color("#ff3bd4"),
	&"arconte": Color("#fff3d6"),
}
## Botones y ejes por familia de mando (Xbox / genérico y PlayStation).
const ICONOS_BOTON_XBOX: Dictionary[int, String] = {
	JOY_BUTTON_A: "mando_a",
	JOY_BUTTON_B: "mando_b",
	JOY_BUTTON_X: "mando_x",
	JOY_BUTTON_Y: "mando_y",
	JOY_BUTTON_BACK: "xbox_view",
	JOY_BUTTON_START: "xbox_menu",
	JOY_BUTTON_LEFT_STICK: "xbox_ls",
	JOY_BUTTON_RIGHT_STICK: "xbox_rs",
	JOY_BUTTON_LEFT_SHOULDER: "xbox_lb",
	JOY_BUTTON_RIGHT_SHOULDER: "xbox_rb",
	JOY_BUTTON_DPAD_UP: "xbox_dpad_arriba",
	JOY_BUTTON_DPAD_DOWN: "xbox_dpad_abajo",
	JOY_BUTTON_DPAD_LEFT: "xbox_dpad_izq",
	JOY_BUTTON_DPAD_RIGHT: "xbox_dpad_der",
}
const ICONOS_BOTON_PS: Dictionary[int, String] = {
	JOY_BUTTON_A: "ps_cruz",
	JOY_BUTTON_B: "ps_circulo",
	JOY_BUTTON_X: "ps_cuadrado",
	JOY_BUTTON_Y: "ps_triangulo",
	JOY_BUTTON_BACK: "ps_create",
	JOY_BUTTON_GUIDE: "ps_ps",
	JOY_BUTTON_START: "ps_options",
	JOY_BUTTON_LEFT_STICK: "ps_l3",
	JOY_BUTTON_RIGHT_STICK: "ps_r3",
	JOY_BUTTON_LEFT_SHOULDER: "ps_l1",
	JOY_BUTTON_RIGHT_SHOULDER: "ps_r1",
	JOY_BUTTON_DPAD_UP: "ps_dpad_arriba",
	JOY_BUTTON_DPAD_DOWN: "ps_dpad_abajo",
	JOY_BUTTON_DPAD_LEFT: "ps_dpad_izq",
	JOY_BUTTON_DPAD_RIGHT: "ps_dpad_der",
	JOY_BUTTON_MISC1: "ps_create",
	JOY_BUTTON_TOUCHPAD: "ps_touchpad",
}
const ICONOS_EJE_XBOX: Dictionary[int, String] = {JOY_AXIS_TRIGGER_LEFT: "mando_lt", JOY_AXIS_TRIGGER_RIGHT: "mando_rt"}
const ICONOS_EJE_PS: Dictionary[int, String] = {JOY_AXIS_TRIGGER_LEFT: "ps_l2", JOY_AXIS_TRIGGER_RIGHT: "ps_r2"}
## Respaldo en texto por familia cuando falta icono o se muestra en menús.
const NOMBRES_BOTON_XBOX: Dictionary[int, String] = {
	JOY_BUTTON_A: "BTN_XBOX_A",
	JOY_BUTTON_B: "BTN_XBOX_B",
	JOY_BUTTON_X: "BTN_XBOX_X",
	JOY_BUTTON_Y: "BTN_XBOX_Y",
	JOY_BUTTON_BACK: "BTN_XBOX_VIEW",
	JOY_BUTTON_GUIDE: "BTN_XBOX_GUIDE",
	JOY_BUTTON_START: "BTN_XBOX_MENU",
	JOY_BUTTON_LEFT_STICK: "BTN_XBOX_LS",
	JOY_BUTTON_RIGHT_STICK: "BTN_XBOX_RS",
	JOY_BUTTON_LEFT_SHOULDER: "BTN_XBOX_LB",
	JOY_BUTTON_RIGHT_SHOULDER: "BTN_XBOX_RB",
	JOY_BUTTON_DPAD_UP: "BTN_DPAD_ARRIBA",
	JOY_BUTTON_DPAD_DOWN: "BTN_DPAD_ABAJO",
	JOY_BUTTON_DPAD_LEFT: "BTN_DPAD_IZQ",
	JOY_BUTTON_DPAD_RIGHT: "BTN_DPAD_DER",
	JOY_BUTTON_MISC1: "BTN_XBOX_SHARE",
	JOY_BUTTON_TOUCHPAD: "BTN_PS_TOUCHPAD",
}
const NOMBRES_BOTON_PS: Dictionary[int, String] = {
	JOY_BUTTON_A: "BTN_PS_CRUZ",
	JOY_BUTTON_B: "BTN_PS_CIRCULO",
	JOY_BUTTON_X: "BTN_PS_CUADRADO",
	JOY_BUTTON_Y: "BTN_PS_TRIANGULO",
	JOY_BUTTON_BACK: "BTN_PS_CREATE",
	JOY_BUTTON_GUIDE: "BTN_PS_PS",
	JOY_BUTTON_START: "BTN_PS_OPTIONS",
	JOY_BUTTON_LEFT_STICK: "BTN_PS_L3",
	JOY_BUTTON_RIGHT_STICK: "BTN_PS_R3",
	JOY_BUTTON_LEFT_SHOULDER: "BTN_PS_L1",
	JOY_BUTTON_RIGHT_SHOULDER: "BTN_PS_R1",
	JOY_BUTTON_DPAD_UP: "BTN_DPAD_ARRIBA",
	JOY_BUTTON_DPAD_DOWN: "BTN_DPAD_ABAJO",
	JOY_BUTTON_DPAD_LEFT: "BTN_DPAD_IZQ",
	JOY_BUTTON_DPAD_RIGHT: "BTN_DPAD_DER",
	JOY_BUTTON_MISC1: "BTN_PS_CREATE",
	JOY_BUTTON_TOUCHPAD: "BTN_PS_TOUCHPAD",
}
## Compatibilidad con código existente.
const ICONOS_BOTON: Dictionary[int, String] = {JOY_BUTTON_A: "mando_a", JOY_BUTTON_B: "mando_b", JOY_BUTTON_X: "mando_x",
	JOY_BUTTON_Y: "mando_y", JOY_BUTTON_START: "mando_start"}
const ICONOS_EJE: Dictionary[int, String] = {JOY_AXIS_TRIGGER_LEFT: "mando_lt", JOY_AXIS_TRIGGER_RIGHT: "mando_rt"}
const ICONOS_RATON: Dictionary[int, String] = {MOUSE_BUTTON_LEFT: "raton_izq", MOUSE_BUTTON_RIGHT: "raton_der"}
