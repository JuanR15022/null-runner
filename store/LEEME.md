# store/ — todo lo de la página de Steam

| Archivo | Qué es |
|---|---|
| `descripcion_es.md`, `descripcion_en.md` | Descripción corta (contada, ≤ 300), «Acerca de este juego», características y aviso de IA |
| `etiquetas.md` | Etiquetas, géneros, idiomas y datos de la ficha |
| `requisitos.md` | Requisitos mínimos y recomendados en el formato de Steam (enlaza docs/REQUISITOS.md) |
| `trailer_guion.md` | Guion del tráiler (70 s), plano a plano con la escena de captura de cada uno |
| `capturas/LEEME.md` | Las 10 capturas a tomar a 1920x1080 con el comando exacto |
| `capsulas/` | Cápsulas en todos los tamaños de Steam + iconos 256 y 184 (`python tools/arte/gen_store.py`) |
| `logros.csv` | Los logros con su API name, textos es/en y oculto (regenerar: `-s tools/gen_logros_steam.gd`) |

El checklist completo (qué está hecho y qué solo puede hacer Juan) está en `docs/STEAM.md`.
