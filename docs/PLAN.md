# ESTADO 26 nov 03:10 (Claude Fable 5.2, arquitecto) — V2.2 CERRADA
- Hecho y comprobado sobre el árbol final: `check.sh` 0 (642/642, todas las tandas del bot), `qa.sh` 60/60, `exportar.sh` OK (humo 2/2), acceso
  directo y guardado real intactos, rendimiento medido (docs/QA.md), revisión de otra familia APROBADO tras comprobar (docs/tareas/revision-v2-2.md).
- Detalle y lo que queda abierto: docs/PROGRESO.md («V2.2 · Cierre»). Lo que solo puede hacer Juan para Steam: docs/STEAM.md §2.

# ESTADO 25 nov 19:45 (Claude Fable 5.2, arquitecto) — V2.2 implementada; falta el cierre. CUPO DE CLAUDE > 95 %: quien retome sigue desde aquí
Traspaso: mente-maestra/traspasos/2026-11-25-null-runner-v2-2.md (lee «Mensajes de Juan»: mandan; puntos 7–11 añadidos por Juan a las 5:00 p. m.).
- **Hecho y en el árbol** (detalle de cada uno en docs/PROGRESO.md, secciones «V2.2 · …»): 1 lobby sin puertas falsas; 2 código en vivo + animación;
  3 rendimiento, presets y compatibilidad; 4 listo para Steam (docs/STEAM.md, store/); 5 historia, final verdadero y poscréditos; 7 nueve
  personajes con rarezas; 8 armas (cofres, tarjeta, dos ranuras, Armería); 9 stick izquierdo en menús; 10 mapa y minimapa; 11 variedad de ataques.
- **Comprobado por el arquitecto**: suite completa `run_tests.gd` 626/626 sin ERROR/WARNING (25 nov 19:40); capturas reales de lobby, cine_root,
  final_c, poscréditos, mapa, selector, opciones, gráficos, créditos, tienda (logs/v22/ y docs/capturas/v2-2/).
- **Falta, en orden**:
  1. `bash tools/check.sh` completo en 0 (la tanda «armas» ya es de 17 partidas). Si falla, arreglar primero.
  2. Pulido (punto 6 del pedido), detalles vistos en capturas: Opciones tiene «Efectos y accesibilidad» y «Accesibilidad» (renombrar la primera
     a «Efectos»); en el Archivo la pestaña activa se ve apagada y la enfocada parece la activa; en la tienda la línea «Frente a la tuya» repite
     lo que ya dice la tarjeta; el cartel «Bienvenido al Sótano» del hub queda bajo el rótulo de zona de la HUD; revisar a ojo con
     `bash tools/capturas.sh` las escenas nuevas (cine_root_fuera, final_a, final_b, sala con cofre de arma y estados, jefe de cada zona, pantalla_opciones).
  3. Balance: el bot «normal» puede haber bajado (ataques nuevos: 84 % en 25 partidas, 73 % en 15 semillas frente a 87 %); correr `bash tools/qa.sh`
     (debe dar 60/60 o explicar) y, si hace falta, `bash tools/balance.sh --solo=base`. QA cuenta partidas sin atascos, no victorias.
  4. Rendimiento con el PC libre: comandos al final de la sección «V2.2 · Rendimiento» de docs/QA.md (Iris Xe con `--gpu-index 1`, presets) y
     actualizar la tabla y docs/REQUISITOS.md. Duda abierta: `daltonismo.gdshader` puede oscurecer con HDR 2D (comprobar con captura).
  5. Capturas de tienda a 1920x1080 (store/capturas/LEEME.md) y volver a correr `python tools/arte/gen_store.py`.
  6. Revisión de otra familia (`ia revisa`; Codex y Gemini sin cupo hasta el 28 y el 30 nov → GPT-OSS como en la v2.1) con VEREDICTO APROBADO;
     arreglar P1/P2; anotar en docs/tareas/revision-v2-2.md y docs/BUGS.md (B-049 stick en menús ya descrito en PROGRESO).
  7. `bash tools/exportar.sh`. **Juan está jugando el build**: si build\NULL-RUNNER.exe está bloqueado NO cerrar su juego: exportar a build\nuevo\,
     y reemplazar cuando quede libre (comprobar cada 10 min). Comprobar el acceso directo y que el guardado real migra sobre una COPIA
     (nunca tocar %APPDATA%\Godot\app_userdata\NULL--RUNNER). Ojo: los ajustes pasan a user://ajustes.json (migración probada en test_ajustes_archivo).
  8. `ia avisa` con 3 líneas, «Estado: cerrado» en el traspaso (y en el automático 2026-11-25-1940-…-f34c25.md), cerrar el turno
     mente-maestra/turnos/2026-11-25-2150-claude-personal-null-runner.md y bitácora.
- **Notas**: no usar `cd` suelto en la terminal de Claude Code (cambia la carpeta de trabajo de la sesión). GodotSteam 4.24 está descargado
  solo para escanear en tools/dl/godotsteam (fuera del proyecto, con .gdignore): NO instalado. Los worktrees viejos de .claude/worktrees
  (426 MB, ya integrados en main) no se pudieron borrar (permiso denegado): que lo decida Juan.
- Decisiones tomadas por Juan-ausente (creativas): final verdadero «Punto de restauración» (BIT era la rutina de copias de ARCONTE), secuela
  «Recolección» con TESELA y gc; personajes nuevos Artillera, Ping, Geómetra, Overflow; `usar_objeto` pasa de Q a F y Q/L1/R1/rueda cambian de arma.

# ESTADO 25 nov 16:25 (Claude Fable 5.2, arquitecto) — V2.1 cerrada
- Hecho y comprobado sobre `cc52a42`: `check.sh` 0 (474/474, bot 33/33), `qa.sh` 60/60, `exportar.sh` OK, acceso directo y
  guardados intactos, capturas en docs/QA.md, 0 P1/P2 en docs/BUGS.md.
- Revisión: GPT-OSS 120B (otra familia) y Claude Sonnet, las dos APROBADO (docs/tareas/revision-v2-1.md).
- Falta: revisión a fondo de Codex (cupo el 28 nov) o Gemini (30 nov); B-048 (P3); que Juan pruebe el DualSense y vea las cinemáticas.

# ESTADO 25 nov 00:25 (Claude Fable 5.2, arquitecto) — V2 verificada; falta solo la re-revisión de otra familia
- Hecho y comprobado sobre el árbol final: `bash tools/check.sh` 0 (428/428, bot 31/31), `bash tools/qa.sh` 60/60,
  rendimiento con ventana en la RTX 4060 (docs/QA.md), `bash tools/exportar.sh` OK, migración v2→v3 sobre copia del guardado
  de Juan, acceso directo, 0 P1/P2 en docs/BUGS.md.
- Arreglos de este cierre: tirón de la onda de choque (precalentado), B-037 (Phreaker + desgaste de jefes). Detalle en
  docs/PROGRESO.md («V2 cierre»).
- Falta: re-revisión de otra familia (Gemini: cupo de 5 h agotado hasta el 25 nov 01:39; Codex agotado hasta el 28 nov) →
  `logs/revision-final-v2.md`; arreglar lo que encuentre; cerrar el traspaso.

# ESTADO 24 nov 21:15 (Antigravity · Gemini 4 Neon High; pendiente ejecución de Godot/GPU/cierre por cupo agotado de Claude/Codex)
- **Código y pruebas aplicados en el árbol de trabajo** (sobre commit `e27f9a8`, listo para verificación y commit):
  - En índice (`staged`): V2-4 (Daemonista, Phreaker, 10 skins, Armario), V2-5 (Arcade Infinito y Sprint, récords, `partida_arcade`), Pulido V2-1/2/3 (cruceta fuera del movimiento, rótulos/HUD, aviso GPU integrada, refresco de HUD/tutorial, sprite/retrato PROXY, iconos de módulos/consumibles, comparación de armas en columnas).
  - En árbol (`unstaged`): arreglados los P1 y P2 de `logs/revision-v24.md`, `logs/revision-v25.md` y `logs/revision-pulido.md`, `tools/qa.sh` ampliado a 60 partidas (50 historia con 5 clases + 10 Arcade), `var indice: int` restaurado en `src/mundo/partida.gd`, y añadidos en este turno:
    - Precalentado contra tirones (`src/datos/arte.gd`, `src/arte/precalentar.gd`): figuras V2-4 y `proxy`, FX V2-4, proyectiles V2-4, estilo `panel_destacado` y calentamiento del shader de skin (`glitch`).
    - Arreglos adicionales de revisión: `src/ui/opciones.gd` (cortocircuito `es_integrada` para no llamar `reg.exe` en NVIDIA), `src/ui/hud.gd` (`HudArcade` en `actualizar_zonas`), `src/mundo/puerta.gd` (fundido completo si `Hud.zonas` queda vacío), `src/ui/dialogo.gd` (resaltado con `mouse_entered`), `src/mundo/sala.gd` (cancelar refuerzos del jefe muerto también en `arena` vía `_jefe_id`), `src/mundo/tienda.gd` (no vender `llave` en Arcade), `src/ui/paneles_hub.gd` (salto `\n`), `src/ui/fin_partida.gd` (`.duplicate()` en `clases_nuevas`).
    - Pruebas y docs: `tests/test_comparacion_armas.gd` (par `sobretension` + `polaridad`), `tests/test_skins.gd` (`test_cartel_nuevo_en_portal_al_tener_datos`), `tests/test_partida.gd` (aislar `meta`/`historia` en `test_partida_normal_revivir_dos_veces`), `docs/GDD.md` y `docs/PROGRESO.md` (sin TODO obsoleto de `glitch`).
- **Bloqueo al intentar verificar/cerrar (21:15)**:
  - El sandbox de Antigravity en Windows impide abrir `res://tests` y `user://logs/godot.log` con Godot (y Git Bash sale 1).
  - `ia pasa --a claude` falló (`claude (opus): agotado hasta 29 nov 10:00 p. m.`) e `ia pasa --a codex` falló (`codex (gpt-6.2-sol): agotado hasta 28 nov 12:40 p. m.`).
- **Pendiente exacto en orden (para Claude Code o Codex apenas tenga cupo)**:
  1. Revisar el diff (`git diff -- src/ tests/ tools/ docs/`) como revisor de otra familia y guardar veredicto en `logs/revision-final-v2.md`.
  2. `bash tools/check.sh` (esperado: `CHECK OK`, salida 0, 0 `ERROR`/`WARNING`).
  3. `bash tools/qa.sh` (esperado: `QA OK: 60/60`).
  4. Medir rendimiento con ventana real SIN `--capturas` en RTX 4060 (`sala` 1280×720 y 1920×1080, `jefe` 1920×1080, `hub` 1280×720, `arcade --oleada=30` 1280×720); confirmar GPU NVIDIA, 60+ fps, 1 % peor y `"peores"` sin tirones; actualizar `docs/QA.md`.
  5. `bash tools/exportar.sh` (verifica `NvOptimusEnablement`/`AmdPowerXpressRequestHighPerformance`, prueba de humo y `tools/gpu_preferencia.ps1`).
  6. Probar migración v2→v3 sobre copia de `%APPDATA%\Godot\app_userdata\NULL--RUNNER-copias\guardado-v1-2026-11-24-antes-de-v2.json` con `APPDATA` temporal y `build\NULL-RUNNER.exe` (sin tocar el guardado real).
  7. Comprobar que `%USERPROFILE%\OneDrive\Escritorio\NULL-RUNNER.lnk` apunta a `build\NULL-RUNNER.exe` y abre limpio unos segundos.
  8. Confirmar 0 P1/P2 en `docs/BUGS.md`, `delegar.py revisada 20261124-162632-antigravity-f62b`, commit de v2, `ia avisa` y cerrar el traspaso.

# ESTADO 24 nov ~20:00 (Claude Opus 5.5, arquitecto; cupo de Claude >95 %: quien retome sigue desde aquí)
- check.sh de base sobre e27f9a8: CHECK OK.
- PULIDO (punto 1) HECHO por subagente en worktree .claude/worktrees/agent-a5eaa9965520e3a9f: CHECK OK 382 pruebas. Parche listo: logs/pulido.patch (sin los .import solo modificados por finales de línea).
- V2-5 ARCADE HECHO en worktree .claude/worktrees/agent-aa5d8c27a0e7e405a: CHECK OK 385 pruebas. Parche: logs/v25.patch. Pendiente: logro oleada 25 → skin glitch (TODO(V2-4)).
- V2-4 personajes/skins: subagente trabajando EN EL REPO PRINCIPAL (sin commit). Cuando acabe con CHECK OK: commit «V2-4», luego `git apply --3way logs/pulido.patch` y `logs/v25.patch` (conflictos esperables: final de i18n/textos.csv, DatosArte.MANIFIESTOS, src/datos/arte.gd, tools/check.sh, src/bot/director_bot.gd, paneles_hub.gd, logros), check.sh, commits.
- Después: tirones con ventana (punto 2), cierre (punto 5).

# PLAN v2 — arquitecto (Claude Fable 5.2) · actualizado 24 nov 17:45 · CUPO DE CLAUDE > 95 %: quien retome sigue desde aquí

Traspaso: mente-maestra/traspasos/2026-11-24-juego-null-runner-v2.md (lee «Mensajes de Juan» al final: mandan).
Mensaje de Juan (3:50 p. m.): forzar la RTX 4060, mostrar la GPU en opciones, medir con --perf en la NVIDIA que no haya tirones y arreglar de raíz los que haya en cualquier escena.

## Hecho
- **V2-1 superposición** (commit 0acad77): decoración sólida, orden por Y, aparición segura, rótulos, tests/test_superposicion.gd. check.sh 0 (ejecutor) + capturas vistas.
- **V2-2 mandos + GPU + gráficos** (Gemini Orchestrator Neon, delegación 20261124-162632-antigravity-f62b; revisado y arreglado por Claude Sonnet): en el árbol.
- **V2-3 guardado v3 + armas por rareza + tienda + PROXY + consumibles** (Claude Opus): en el árbol. Informe en docs/PROGRESO.md y GDD §15.
- GPU: el .exe ya trae NvOptimusEnablement/AmdPowerXpress; tools/gpu_preferencia.ps1 ejecutado (HKCU UserGpuPreferences = GpuPreference=2; no había valor anterior; registro en logs/gpu_preferencia_anterior.txt).
- Copia del guardado real de Juan (v2): %APPDATA%\Godot\app_userdata\NULL--RUNNER-copias\guardado-v1-2026-11-24-antes-de-v2.json. NUNCA borrar el guardado real.

## En curso al cortar
- `bash tools/check.sh` del arquitecto sobre V2-2 + V2-3 juntos (salida en logs/check-arq.out). Arreglos del arquitecto ya aplicados: tests/test_contrato.gd (adaptadores salida_mando/tipo_mando), tests/test_dialogos.gd (aviso de saltar dinámico), src/bot/director_bot.gd (azar por Juego.rng_mundo), carteles de tutorial con Controles.texto_tutorial.
  Si sale CHECK OK → commit «v2 fases 2 y 3». Si no, arreglar lo que falle primero.

## Falta (en orden)
1. Pulido pendiente de V2-1/2/3 (una tarea corta): cruceta arriba está a la vez en mover_arriba y usar_objeto (quitar la cruceta del movimiento en juego; sigue navegando menús); rótulo «Tesoro» de la puerta de arriba aún queda bajo la HUD y el cartel «Bienvenido al Sótano…» se corta/pisa el portal (ver logs/capturas/sala y hub); aviso de GPU integrada solo si se pidió alto rendimiento; refresco de la HUD al cambiar de dispositivo con prueba; PROXY con sprite propio; panel de comparación de armas en columnas; iconos de módulos y consumibles propios; test_partida/test_puerta_transicion_y_abono_unico falla si se corre solo (dependencia de orden: arreglar el estado compartido).
2. **Tirones (mensaje de Juan)**: con ventana, SIN capturas: `Godot --path . --windowed -- --perf --escena=sala|jefe|hub --zona=1..3 --segundos=40 --informe=logs/perf-<x>.json` en 1280×720 y 1920×1080; mirar «peores» y 1 % bajo; arreglar de raíz (precalentado de pipelines de lo nuevo: FX de módulos/legendarios, PROXY, iconos de mando; cargas perezosas). El log debe decir «Using Device: NVIDIA». Anotar en docs/QA.md.
3. **V2-4 personajes y skins**: pedido listo en docs/tareas/v2-4-personajes-skins.md (EJECUTOR según nivelación; revisa otra familia).
4. **V2-5 modo Arcade (Infinito y Sprint, récords)**: pedido listo en docs/tareas/v2-5-arcade.md.
5. Cierre: check.sh 0; `bash tools/qa.sh` (50 partidas) ampliado a lo nuevo; revisión final de otra familia (Gemini Neon high, `delegar.py consultar --a antigravity --modelo gemini-4-neon --esfuerzo high --tipo revision`) con VEREDICTO APROBADO; docs/BUGS.md con 0 P1/P2; capturas de lo nuevo; `bash tools/exportar.sh`; comprobar que el acceso directo de OneDrive\Escritorio abre; probar que el guardado real de Juan (copia) migra a v3 con el .exe usando un APPDATA temporal; marcar `delegar.py revisada 20261124-162632-antigravity-f62b`; `ia avisa` con 3 líneas y «Estado: cerrado» en el traspaso (y en el automático 2026-11-24-1742-…-6ddc1f.md); bitácora.

## Notas
- delegar.py admite 2 delegaciones a la vez en todo el PC (vector-zero también delega): reintentar cada minuto.
- Gemini no puede ejecutar Godot: su código llega con errores de compilación y pruebas falsas; siempre pasada de arreglo de Claude/Codex.
- Dos ejecutores a la vez en el mismo árbol funciona si los archivos no se cruzan; check.sh solo lo corre uno.

---
(Historial v1)

# PLAN — CERRADO el 24 nov 2026, 05:10

Todo lo del "TERMINADO CUANDO" del pedido está hecho y comprobado: ver docs/QA.md (sección final), docs/BUGS.md, docs/tareas/revision-final.md.
Pendiente opcional (no bloquea): balance fino tras el playtest de Juan (docs/BALANCE.md, docs/PLAYTEST.md) y los P3 B-034..B-036.

---
(Historial del plan)

# PLAN del arquitecto — actualizado 23 nov 22:15 (CORTE POR CUPO DE CLAUDE: retomar desde aquí)

Mensajes de Juan (mandan; texto completo al final del traspaso): decide tú lo creativo; mucho para recorrer y descubrir (GDD §14: hecho); efectos y animaciones excelentes en TODO lo existente, sin mecánicas nuevas; entregar pulido; 60 fps y pruebas;
Gemini (Antigravity Orchestrator Neon) ejecuta lo bien especificado, sin commit, y revisa Claude; Gemini 4 Neon high revisa diffs de Claude; acceso directo en %USERPROFILE%\OneDrive\Escritorio apuntando a build\NULL-RUNNER.exe (comprobar que abre).

## Último estado COMPROBADO por el arquitecto (24 nov 00:27, commit "fases 6F, 7A, 7B, 7AG")
check.sh 0: 293 pruebas, bot 16/16. Hecho: fases 0–3, X1–X4, 4, 4B, 6, 6F, 7A (efectos, Gemini + Claude), 7B (simulador y balance parcial), 8A (exportación). B-001..B-028 cerrados.
Efectos vistos por el arquitecto en capturas reales (menú, sala, mapa, muerte): bien.
Balance (docs/BALANCE.md): tiempos OK (jefes 150–164 s, partida 28 min, combate 62 s); pendiente: habilidad 0.7 gana 46 % (objetivo 15–35) y paridad de clases.

## Estado 24 nov 01:55
Commit "8Q": QA 50/50 (tools/qa.sh), aguante, docs/QA.md, B-029 cerrado, exportación OK (116 MB). check.sh 0 con 309 pruebas según el ejecutor (falta la comprobación del arquitecto tras lo que sigue).
Abiertos en docs/BUGS.md: **B-030** (P2: balas que no dañan a la Archivista en fase 3; reproducible) y **B-031** (P2: coherencia de números tras multiplicar la vida enemiga; revisión docs/tareas/revision-fase8q.md).

## En curso (01:55), los dos en paralelo, subagentes Claude Opus
- Depuración de causa raíz de B-030 (proyectil/jefes).
- **8R coherencia de números** — docs/tareas/fase8r.md (daños relativos al arma, curación acotada, textos desde datos, Furia, escopeta, verificación de QA, medición final, qa.sh y exportar).

## Falta después
1. Arquitecto: `bash tools/check.sh` en 0; commit.
2. Revisión final completa de otra familia (Gemini Neon: `delegar.py consultar --a antigravity --modelo gemini-4-neon --esfuerzo high --tipo revision`) → VEREDICTO: APROBADO; BUGS.md con 0 P1/P2 abiertos. (Cada ronda de Neon ha encontrado P2 reales: reservar tiempo para una ronda más de arreglos.)
3. Arquitecto con ventana: perf SIN capturas (sala y jefe, 1280×720 y 1920×1080) → actualizar docs/QA.md; vistazo a capturas.
4. `bash tools/exportar.sh`; acceso directo en %USERPROFILE%\OneDrive\Escritorio (icono assets/ui/icono.ico; comprobar que abre); mover el guardado de pruebas %APPDATA%\Godot\app_userdata\NULL--RUNNER a .bak; `ia avisa` con 3 líneas; traspaso (y el automático 2026-11-23-2213-…-9dcc76.md) a "Estado: cerrado"; bitácora.

Balance: tiempos OK; tasa de victoria a habilidad 0.7 sigue alta (53 %, objetivo 20–40). Ojo de diseño: la vida enemiga se multiplicó ×8–13 para alargar combates; nadie humano lo ha probado: está anotado en docs/PLAYTEST.md para Juan.
Notas: Codex sin créditos. Antigravity no puede correr bash/godot. Los subagentes no pueden abrir ventanas; el arquitecto sí. delegar.py corta a los 45 min.
