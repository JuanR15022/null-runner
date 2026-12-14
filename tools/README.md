# tools/

- `godot/` (no va en git): Godot 4.7.2 estable para Windows + plantillas de exportación, en modo autocontenido (archivo `._sc_`).
  Para rehacerla: bajar de https://github.com/godotengine/godot/releases/tag/4.7.2-stable `Godot_v4.7.2-stable_win64.exe.zip` (descomprimir en `godot/`, crear archivo vacío `godot/._sc_`)
  y de `Godot_v4.7.2-stable_export_templates.tpz` sacar `windows_{release,debug}_x86_64{,_console}.exe` a `godot/templates/`.
- `check.sh`: importa, corre pruebas y bot corto; falla si el log trae errores o warnings.
- `voces/inventario.gd`: inventario de líneas con voz posible (`logs/voces_inventario.json`); ver `docs/VOCES.md`.
