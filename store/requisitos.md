# Requisitos del sistema (ficha de Steam)

Formato de Steamworks > Página de la tienda > Requisitos del sistema (Windows). Fuente: `docs/REQUISITOS.md` (agente de
rendimiento, medido el 25 nov 2026 en i7-12700H + RTX 4060 Laptop + Intel Iris Xe). Lo que allí va como **estimado** sigue
marcado aquí como «pendiente de medición»; si cambia `docs/REQUISITOS.md`, copiar de nuevo.

| | Mínimo | Recomendado |
|---|---|---|
| Sistema operativo | Windows 10 u 11 de 64 bits | Windows 10 u 11 de 64 bits |
| Procesador | 2 núcleos / 4 hilos con SSE4.2 (Intel Core 6.ª gen. o Ryzen 1000) — pendiente de medición | 4 núcleos / 8 hilos (Intel Core 10.ª gen. o Ryzen 3000) |
| Memoria | 4 GB de RAM | 8 GB de RAM |
| Gráficos | Vulkan 1.0, Direct3D 12 u OpenGL 3.3 (compatibilidad): Intel HD/UHD 620, Radeon R5/Vega 3, GeForce 900 — pendiente de medición | Intel Iris Xe (medido, preset Medio) o dedicada tipo GTX 1050 / RX 560 (preset Alto) |
| Almacenamiento | 200 MB de espacio disponible | 200 MB de espacio disponible (mejor SSD) |
| Notas adicionales | Mando recomendado (Xbox o PlayStation); también teclado y ratón. Sin conexión a internet. | 1080p, 60 fps estables |

## Texto para pegar (mínimo)
- SO: Windows 10 u 11 de 64 bits
- Procesador: doble núcleo con 4 hilos (Intel Core de 6.ª generación o AMD Ryzen 1000)
- Memoria: 4 GB de RAM
- Gráficos: compatible con Vulkan 1.0, Direct3D 12 u OpenGL 3.3 (Intel HD/UHD 620 o equivalente)
- Almacenamiento: 200 MB de espacio disponible

## Texto para pegar (recomendado)
- SO: Windows 10 u 11 de 64 bits
- Procesador: cuatro núcleos con 8 hilos (Intel Core de 10.ª generación o AMD Ryzen 3000)
- Memoria: 8 GB de RAM
- Gráficos: Intel Iris Xe o GeForce GTX 1050 / Radeon RX 560
- Almacenamiento: 200 MB de espacio disponible

## Steam Deck
Objetivo «Verified»: 1280x800 con mando, textos de al menos 12 px (prueba `tests/test_steam_deck.gd`), glifos de mando,
teclado en pantalla propio y sin lanzador. Pendiente: probarlo en un Deck real o con Proton y medir fps con los ajustes
por defecto (Steam pide 30 fps estables).
