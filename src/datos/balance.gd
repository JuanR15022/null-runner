class_name DatosBalance
extends RefCounted

## Objetivos del simulador de balance (fase 7B, docs/tareas/fase7b.md). Los usa `AnalisisBalance` para marcar en
## docs/BALANCE.md qué se cumple. Tasas en tanto por uno; tiempos en segundos simulados.

## Habilidad 0,7 sin meta: tasa de victoria (fase 8R: 20–40 %).
const VICTORIA_07: Vector2 = Vector2(0.20, 0.40)
## Habilidad 0,7 con el árbol a la mitad.
const VICTORIA_07_MITAD: Vector2 = Vector2(0.45, 0.65)
## Habilidad 0,4 sin meta: llega al jefe 1 al menos en esta fracción de partidas.
const JEFE1_04: float = 0.5
## Habilidad 0,95 sin meta: gana al menos esto.
const VICTORIA_095: float = 0.7
## Diferencia máxima de tasa de victoria entre dos clases cualesquiera (fase 8R: ≤ 15 puntos).
const CLASES_MARGEN: float = 0.15
## Cada arma dentro de ± esto de la media de las 9.
const ARMAS_MARGEN: float = 0.12
## Duración de una partida ganada.
const PARTIDA_GANADA: Vector2 = Vector2(25.0 * 60.0, 40.0 * 60.0)
## Combate normal (hasta despejar) y pelea de jefe.
const COMBATE: Vector2 = Vector2(45.0, 90.0)
const JEFE: Vector2 = Vector2(90.0, 180.0)
## Fase 8R: percentil 90 de la duración de las peleas de jefe, por clase y jefe (0,7 sin meta). El tope duro de
## cualquier pelea es DatosJefes.PELEA_MAXIMA.
const JEFE_P90: Vector2 = Vector2(90.0, 200.0)
## El daño medio recibido no sube más de esto entre salas consecutivas (salvo jefes).
const CURVA_SALTO: float = 0.35
## Techo de la escala de vida de los enemigos comunes (última sala del último sector).
const ESCALA_TECHO: float = 4.0
## Exploits: tasa de elección (partidas de su clase en que se eligió) mínima y tope sobre la media.
const EXPLOIT_MINIMO: float = 0.03
const EXPLOIT_TOPE_MEDIA: float = 3.0
## Toda sinergia aparece al menos en esta fracción de las partidas ganadas.
const SINERGIA_GANADAS: float = 0.05
## Datos ganados por partida media y partidas para completar el árbol de PARCHE.
const DATOS_PARTIDA: Vector2 = Vector2(80.0, 150.0)
const PARTIDAS_ARBOL: Vector2 = Vector2(25.0, 40.0)
## B-029 (punto 5): datos «en bruto» de una partida media a 0,7 (bajas × DATOS_BAJA más los de jefe, antes de
## multiplicar por ESTADISTICAS.datos y el bono de utilidad_datos), sin meta y con el árbol completo. Medido con el
## simulador: 147 datos sin meta / 0,7 ≈ 210; con medio árbol 276 / (0,7 × 1,3) ≈ 300 (gana casi siempre).
const DATOS_BRUTOS_PARTIDA: Vector2 = Vector2(210.0, 300.0)
## Datos de referencia de una partida floja (muere a mitad del sector 1): con dos se compra el nodo más barato.
## Lo mide el simulador (base 0,4 en docs/BALANCE.md); la prueba de economía lo usa como suelo.
const DATOS_PARTIDA_FLOJA: int = 20
## Primera experiencia: de abrir el juego a pelear, y de morir a tener el control otra vez (segundos).
const PRIMERA_PELEA: float = 30.0
const REINICIO_MAXIMO: float = 3.0
## Ruta larga (explorar) frente a la corta: puntos de victoria de más y minutos de más.
const EXPLORAR_VICTORIA: Vector2 = Vector2(0.10, 0.25)
const EXPLORAR_MINUTOS: Vector2 = Vector2(5.0, 10.0)
## Tipos de sala que cuentan como combate en la curva y en la duración de combate.
const SALAS_COMBATE: Array[String] = ["combate", "elite", "desafio", "atajo"]
