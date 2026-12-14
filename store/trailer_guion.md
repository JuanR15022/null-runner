# Guion del tráiler (70 s)

Formato: 1920x1080, 60 fps, sin texto promocional exagerado (Steam pide que el tráiler muestre el juego). Música: la del
propio juego (assets/audio/musica: `menu`, `zona1`, `jefe`, `final_a`). Cada plano dice qué escena de captura usar
(`DatosArte.ESCENAS_CAPTURA`, `bash tools/capturas.sh`); para vídeo, grabar la ventana con la misma escena montada
(`--segundos` más largo) con OBS o la grabación de pantalla de Windows (Win+Alt+R).

Comando base: `bash tools/capturas.sh --resolucion=1920x1080 --segundos=20 --cada=5 <escena>` (la ventana queda abierta 20 s
para grabarla; los PNG que deja en logs/capturas/ sirven de referencia). Para la versión en inglés, añadir `--idioma=en`.

| # | Tiempo | Plano | Escena de captura | Sonido |
|---|---|---|---|---|
| 1 | 0:00–0:04 | Negro; glitch; aparece el logo NULL//RUNNER sobre la torre de OBELISCO | `menu` (sin tocar nada) | Pulso grave del tema `menu` |
| 2 | 0:04–0:10 | Intro: la Malla, ARCONTE borrando programas, NULL salva uno | `cinematica_intro` | Letra a letra del texto |
| 3 | 0:10–0:14 | El Sótano: NULL camina entre ECO, PARCHE, LUCI y BIT | `hub` | Tema `hub` |
| 4 | 0:14–0:22 | Primera sala de combate: disparos, dash, partículas, números de daño | `sala` | Entra el tema `zona1` |
| 5 | 0:22–0:26 | Elección de exploit: tres tarjetas, se elige una | `exploit` | `exploit_elegir` |
| 6 | 0:26–0:32 | Combate con la build ya montada (sinergia activa, arma rara) | `sala:2` con `--clase=daemonista` | `zona2` |
| 7 | 0:32–0:36 | Mapa del sector y puertas con recompensa | `mapa` | — |
| 8 | 0:36–0:38 | Tienda de PARCHE / comerciante | `tienda` | `compra` |
| 9 | 0:38–0:46 | Entrada cinematográfica de un jefe (bandas, nombre grande) y pelea | `jefe` con `--cine` | Tema `jefe` |
| 10 | 0:46–0:52 | Jefe de la zona 3 (ARCONTE) en su fase 2 | `jefe:3` con `--fase2=1` | `jefe_fase` |
| 11 | 0:52–0:56 | Decisión tras el jefe (liberar / absorber) | `dialogo` | `decision` |
| 12 | 0:56–1:02 | Montaje rápido: Arcade (oleada 30), personaje Phreaker, mando con retícula | `arcade --oleada=30`, `sala --clase=phreaker`, `mando` | Sube la música |
| 13 | 1:02–1:06 | Final A: la Malla se abre (sin destripar el final oculto) | `final_a` | Tema `final_a` |
| 14 | 1:06–1:10 | Logo, plataformas (Steam) y «Añádelo a tu lista de deseados» | `menu` (logo) | Golpe final |

Notas:
- No enseñar el final verdadero (`final_c`, `poscreditos`): es un secreto.
- Subtítulos en el vídeo: no hacen falta (no hay voces); los textos del juego ya salen en pantalla.
- Duración total: 70 s (cabe en el rango de 60–75 s).
