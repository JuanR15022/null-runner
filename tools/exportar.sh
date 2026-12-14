#!/usr/bin/env bash
# Exporta NULL//RUNNER para Windows (release, PCK incrustado) a build/NULL-RUNNER.exe y hace una prueba de humo
# con una copia del build fuera del proyecto: 2 partidas del bot de 1 sector, en headless y con un APPDATA temporal
# (no toca el guardado real). Uso: bash tools/exportar.sh
set -euo pipefail
cd "$(dirname "$0")/.."

fallar() {
    echo "EXPORTAR FALLÓ: $*" >&2
    exit 1
}

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
plantilla="tools/godot/templates/windows_release_x86_64.exe"
destino_dir="build"
# V2.4: si C: tiene menos de 5 GB libres (y existe D:\), exportar en D:\juegos-builds\null-runner.
if command -v powershell >/dev/null 2>&1; then
    destino_d="$(powershell -NoProfile -Command "try { if (([math]::Floor((Get-PSDrive C).Free / 1GB) -lt 5) -and (Test-Path 'D:\\')) { 'D:\\juegos-builds\\null-runner' } } catch {}" | tr -d '\r\n')"
    if [[ -n "$destino_d" ]]; then
        if command -v cygpath >/dev/null; then
            destino_dir="$(cygpath -u "$destino_d")"
        else
            destino_dir="$destino_d"
        fi
    fi
fi
salida="$destino_dir/NULL-RUNNER.exe"
[[ -x "$godot" ]] || fallar "no encuentro Godot en $godot (ver tools/README.md)."
[[ -f "$plantilla" ]] || fallar "no encuentro la plantilla $plantilla (ver tools/README.md)."
[[ -f export_presets.cfg ]] || fallar "falta export_presets.cfg."
command -v sha256sum >/dev/null || fallar "falta sha256sum."

# Mismo candado que tools/check.sh: importar a la vez que otro proceso estropea .godot/.
mkdir -p logs
touch logs/.gdignore
while ! mkdir logs/.check.lock 2>/dev/null; do
    if [[ -n "$(find logs/.check.lock -maxdepth 0 -mmin +25 2>/dev/null)" ]]; then
        rmdir logs/.check.lock 2>/dev/null || true
    else
        echo "Hay un check o una exportación en curso; espero..." >&2
        sleep 10
    fi
done
temporal=""
limpiar() {
    rmdir logs/.check.lock 2>/dev/null || true
}
trap limpiar EXIT

echo "== Importación =="
timeout 300 "$godot" --headless --path . --import > logs/exportar-import.log 2>&1 || { tail -n 30 logs/exportar-import.log; fallar "la importación terminó con error (logs/exportar-import.log)."; }

echo "== Exportación (release) =="
mkdir -p "$destino_dir"
rm -f "$salida" "$destino_dir/NULL-RUNNER.pck"
timeout 600 "$godot" --headless --path . --export-release "Windows Desktop" "$salida" > logs/exportar.log 2>&1 || { tail -n 30 logs/exportar.log; fallar "Godot no pudo exportar (logs/exportar.log)."; }
[[ -f "$salida" ]] || { tail -n 30 logs/exportar.log; fallar "no se creó $salida."; }
if grep -nE 'ERROR|WARNING' logs/exportar.log; then
    fallar "la exportación dejó errores o avisos (logs/exportar.log)."
fi
nv_count="$(grep -a -c "NvOptimusEnablement" "$salida" || true)"
amd_count="$(grep -a -c "AmdPowerXpressRequestHighPerformance" "$salida" || true)"
if (( nv_count < 1 || amd_count < 1 )); then
    fallar "faltan marcas de GPU dedicada en $salida (NvOptimusEnablement=$nv_count, AmdPowerXpressRequestHighPerformance=$amd_count)."
fi
# V2.2: lanzador con el renderizador de compatibilidad (OpenGL 3.3) para PCs donde Vulkan no abre (gráficas viejas o
# controladores sin Vulkan). Va junto al .exe; las mismas opciones están en Opciones > Gráficos > Renderizador.
lanzador="$destino_dir/NULL-RUNNER (compatibilidad).bat"
printf '@echo off\r\nrem NULL//RUNNER con el renderizador de compatibilidad (OpenGL 3.3), para equipos donde Vulkan no abre.\r\nstart "" "%%~dp0NULL-RUNNER.exe" --rendering-method gl_compatibility --rendering-driver opengl3 %%*\r\n' > "$lanzador"
grep -q -- "--rendering-method gl_compatibility --rendering-driver opengl3" "$lanzador" || fallar "no se pudo crear $lanzador."
echo "Lanzador: $lanzador"
bytes="$(stat -c %s "$salida")"
echo "Archivo: $salida"
[[ -f "$destino_dir/NULL-RUNNER.pck" ]] && echo "PCK aparte: $destino_dir/NULL-RUNNER.pck ($(stat -c %s "$destino_dir/NULL-RUNNER.pck") bytes)"
echo "Tamaño: $bytes bytes ($(( bytes / 1048576 )) MB)"
echo "SHA-256: $(sha256sum "$salida" | cut -d' ' -f1)"

echo "== Prueba de humo (copia fuera del proyecto) =="
temporal="$(mktemp -d "${TMPDIR:-/tmp}/null-runner-humo.XXXXXX")"
trap 'limpiar; [[ -n "$temporal" && -n "${conservar:-}" ]] || rm -rf -- "$temporal"' EXIT
cp -r "$destino_dir" "$temporal/build"
mkdir -p "$temporal/appdata"
a_windows() { if command -v cygpath >/dev/null; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
informe="$(a_windows "$temporal/informe.json")"
registro="$temporal/humo.log"
echo "Carpeta: $(a_windows "$temporal")"
codigo=0
(
    cd "$temporal/build"
    APPDATA="$(a_windows "$temporal/appdata")" LOCALAPPDATA="$(a_windows "$temporal/appdata")" \
        timeout 900 ./NULL-RUNNER.exe --headless -- --bot --partidas=2 --sectores=1 "--informe=$informe"
) > "$registro" 2>&1 || codigo=$?
tail -n 5 "$registro"
if (( codigo != 0 )); then
    conservar=1
    fallar "el build copiado salió con código $codigo (registro: $registro)."
fi
if [[ ! -s "$temporal/informe.json" ]]; then
    conservar=1
    fallar "el build no escribió el informe $informe."
fi
if grep -nE 'ERROR|WARNING' "$registro"; then
    conservar=1
    fallar "la prueba de humo dejó errores o avisos (registro: $registro)."
fi
grep -q "^Bot: 2/2 partidas; 0 atascadas; 0 errores" "$registro" || { conservar=1; fallar "el resumen del bot no es 2/2 sin errores (registro: $registro)."; }
[[ -z "$(ls -A "$temporal/appdata" 2>/dev/null)" ]] && fallar "el build no usó el APPDATA temporal."
echo "Informe escrito: $(stat -c %s "$temporal/informe.json") bytes"
if command -v powershell >/dev/null 2>&1; then
    salida_win="$salida"
    if command -v cygpath >/dev/null; then
        salida_win="$(cygpath -wa "$salida")"
    fi
    powershell -NoProfile -ExecutionPolicy Bypass -File tools/gpu_preferencia.ps1 -Exe "$salida_win"
    powershell -NoProfile -Command "\$destino = '$salida_win'; \$escr = Join-Path \$env:USERPROFILE 'OneDrive\\Escritorio\\NULL-RUNNER.lnk'; if (Test-Path \$escr) { \$w = New-Object -ComObject WScript.Shell; \$s = \$w.CreateShortcut(\$escr); \$s.TargetPath = \$destino; \$s.WorkingDirectory = Split-Path \$destino; \$s.Save(); Write-Output \"Acceso directo actualizado: \$escr -> \$destino\" }" || true
else
    echo "Aviso: no se encontró powershell para ejecutar tools/gpu_preferencia.ps1."
fi
echo "EXPORTAR OK"
