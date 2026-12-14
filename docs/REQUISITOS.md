# Requisitos del sistema — NULL//RUNNER (v2.2)

Medido el 25 nov 2026 en el portátil de Juan (i7-12700H, 32 GB, RTX 4060 Laptop + Intel Iris Xe del mismo procesador,
Windows 11), con el modo de rendimiento del juego (`-- --perf`, el bot jugando a velocidad real, V-Sync apagado) en
una ventana de 1920×1055 (1080p menos la barra de tareas). Las cifras completas están en `docs/QA.md` («V2.2 ·
Rendimiento»). Lo que no se pudo medir aquí va marcado **estimado**. Repetido el 26 nov con el PC casi libre: Iris Xe en
Medio ≈ 100 FPS de media y 60–68 en el 1 % bajo; en Bajo ≈ 160; RTX 4060 en Alto/Ultra > 400.

## Mínimos (preset Bajo, 1280×720–1080p, 60 FPS)

| | |
|---|---|
| SO | Windows 10 u 11 de 64 bits |
| Procesador | x86-64 de 2 núcleos / 4 hilos con SSE4.2 (Intel Core de 6.ª gen. o AMD Ryzen 1000 en adelante) — **estimado** |
| Memoria | 4 GB de RAM (el juego usa ≈ 150 MB de RAM y ≈ 100–200 MB de vídeo) |
| Gráficos | Con soporte de **Vulkan 1.0** o **Direct3D 12**, o bien **OpenGL 3.3** con el renderizador de compatibilidad: Intel HD/UHD 620, AMD Radeon R5/Vega 3, NVIDIA GeForce 900 — **estimado** |
| Almacenamiento | 200 MB libres (el juego ocupa ≈ 117 MB; guardado y ajustes < 1 MB) |
| Notas | En equipos donde Vulkan no abre, el motor pasa solo a Direct3D 12 o a OpenGL; si ni así abre, usar el lanzador **«NULL-RUNNER (compatibilidad).bat»** que va junto al .exe. |

## Recomendados (preset Medio en integrada / Alto en dedicada, 1080p, 60 FPS estables)

| | |
|---|---|
| SO | Windows 10 u 11 de 64 bits |
| Procesador | 4 núcleos / 8 hilos (Intel Core de 10.ª gen. o Ryzen 3000 en adelante) |
| Memoria | 8 GB de RAM |
| Gráficos | Integrada moderna (**Intel Iris Xe** — medido —, Radeon 680M/Vega 8) con el preset **Medio**; dedicada tipo GeForce GTX 1050 / Radeon RX 560 o mejor con **Alto** — **estimado** para las dedicadas que no son la RTX 4060 |
| Almacenamiento | 200 MB libres (mejor en SSD: la primera partida compila los shaders y en disco lento tarda más) |

## Qué hace el juego en cada equipo

- **Primer arranque:** elige el preset por la GPU (`InfoGpu.preset_recomendado`): dedicada moderna → Alto; integrada
  moderna (Iris Xe, Arc integrada, Radeon de APU) o dedicada modesta (GeForce MX, GTX 900...) → Medio; Intel HD/UHD
  antigua, render por software o renderizador de compatibilidad → Bajo; desconocida → Medio. Nunca elige Ultra. Se puede
  cambiar en **Opciones > Gráficos** (y volver a detectar con «Detectar automáticamente»). Los ajustes guardados antes
  de la v2.2 no cambian: se muestra el preset que coincide o «Personalizado».
- **Presets** (`src/datos/graficos.gd`): Bajo = 8 luces, sin destellos de luz, 50 % de partículas, sin glow, fondo
  animado a 20 Hz, sin onda de choque y escala de resolución reducida (render a 1280×720 escalado a la ventana); Medio
  = 20 luces, 5 destellos, 75 % de partículas y glow medio; Alto = el aspecto de siempre; Ultra = Alto con 60 luces,
  14 destellos y sombras de las paredes.
- **Renderizador:** Automático (Forward+ sobre Vulkan con el respaldo del motor a Direct3D 12 y a OpenGL 3.3), Vulkan,
  o Compatibilidad (OpenGL 3.3, para gráficas viejas). El cambio se aplica al reiniciar (el juego lo ofrece). Si el
  ajuste pide compatibilidad y el juego no arrancó así, se reinicia solo una vez (nunca en bucle). Arrancar con
  `-- --sin-relanzar` lo impide.
- En compatibilidad no hay HDR 2D: los shaders de pantalla no convierten el color (se ve igual) y las partículas van por
  CPU. Sin errores ni avisos en el registro.

## Cómo confirmar lo marcado «estimado» (con ventana, en el PC de destino)

```
G=./tools/godot/Godot_v4.7.2-stable_win64_console.exe   # o build/NULL-RUNNER.exe con los mismos argumentos
# Gráfica integrada en Vulkan (en este portátil la Iris Xe es --gpu-index 1):
$G --path . --resolution 1920x1080 --gpu-index 1 --disable-vsync -- --perf --escena=arcade --oleada=30 --segundos=25 --preset=medio --informe=logs/perf-medio.json
# Renderizador de compatibilidad en la Iris Xe: OpenGL no acepta --gpu-index; hay que pedir «Ahorro de energía» para el
# ejecutable en Windows (Configuración > Pantalla > Gráficos) y luego:
$G --path . --resolution 1920x1080 --rendering-method gl_compatibility --rendering-driver opengl3 --disable-vsync -- --perf --escena=sala --zona=3 --segundos=25 --preset=bajo --informe=logs/perf-compat.json
```
El informe trae FPS medio, 1 % bajo, fotograma máximo, draw calls, luces, nodos, memoria y la GPU usada.
