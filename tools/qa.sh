#!/usr/bin/env bash
# QA final (fase 8Q; V2: 60 = 50 de historia con las 5 clases + 10 del Arcade): 50 partidas completas del bot en headless (--sectores=3), hasta 6 procesos a la vez, cada una
# con su APPDATA temporal y su semilla. Mezcla las 3 clases, las 9 armas y las 9 habilidades (--todo_desbloqueado),
# rutas corta/explorar/azar, decisiones empatia/control/azar, habilidad 0.4/0.7/0.95, con y sin contratos, y 12 con
# --inmortal (recorren todo el contenido). Guarda en logs/qa/ el log, el informe y el estado de cada partida, y
# tools/qa_informe.gd escribe logs/qa/resumen.md.
#
# Uso: bash tools/qa.sh [--partidas=N] [--procesos=P] [--limite=S] [--arcade=A]
#   --partidas=N  cuántas partidas de la tabla (50 por defecto; menos solo para probar el script)
#   --procesos=P  procesos a la vez (6 por defecto y como mucho)
#   --limite=S    vigilante de cuelgue: segundos reales máximos por partida (1200 por defecto)
# Sale con 0 solo si: 0 líneas con ERROR / SCRIPT ERROR / WARNING en los logs, 0 partidas colgadas o sin terminar,
# 0 salas no válidas y todas con su informe escrito y verificado (CoberturaInforme.qa).
set -euo pipefail
cd "$(dirname "$0")/.."

total=60
arcade=10
procesos=6
limite=1200
for argumento in "$@"; do
    case "$argumento" in
        --partidas=*) total="${argumento#*=}" ;;
        --procesos=*) procesos="${argumento#*=}" ;;
        --limite=*) limite="${argumento#*=}" ;;
        --arcade=*) arcade="${argumento#*=}" ;;
        *) echo "Uso: bash tools/qa.sh [--partidas=N] [--procesos=P] [--limite=S]" >&2; exit 2 ;;
    esac
done
(( procesos > 6 )) && procesos=6
(( procesos < 1 )) && procesos=1
(( total < 1 )) && total=1
(( arcade > total )) && arcade=total

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
salida=logs/qa
mkdir -p logs
touch logs/.gdignore
# El mismo candado que check.sh: ni dos QA ni un QA y un check a la vez. Un candado de más de 25 min se da por muerto
# (la QA completa tarda más: se renueva mientras corre).
while ! mkdir logs/.check.lock 2>/dev/null; do
    if [[ -n "$(find logs/.check.lock -maxdepth 0 -mmin +25 2>/dev/null)" ]]; then
        rmdir logs/.check.lock 2>/dev/null || true
    else
        echo "Otro check en curso; espero..." >&2
        sleep 10
    fi
done
trap 'rmdir logs/.check.lock 2>/dev/null' EXIT

# Solo se borra lo que deja este mismo script.
rm -rf "$salida"
mkdir -p "$salida"

# V2-4: las 5 clases (Daemonista y Phreaker con sus 2 armas y 2 habilidades).
clases=(rompehielos script_kiddie rootkit daemonista phreaker)
declare -A armas=([rompehielos]="hacha martillo guanteletes" [script_kiddie]="pistola escopeta laser" [rootkit]="dagas cuchillas latigo"
    [daemonista]="consola enjambre" [phreaker]="modem diapason")
declare -A poderes=([rompehielos]="embestida muro_hielo grito_guerra" [script_kiddie]="fork torreta_desplegable ssh" [rootkit]="camuflaje senuelo cadena_minas"
    [daemonista]="cron sudo_kill" [phreaker]="tono_2600 ruido_blanco")
rutas=(corta explorar azar)
decisiones=(empatia control azar)
habilidades=(0.4 0.7 0.95)
contratos=(0 1 0 2 0 3)
# Tabla determinista: cada clase pasa por sus 3 armas × 3 habilidades (las 9 combinaciones en 27 partidas); las
# inmortales (i % 4 == 3) recorren las 3 rutas y las 3 políticas de decisión.
# V2-4/V2-5: 5 clases; las últimas `arcade` partidas de la tabla son del Arcade (Sprint e Infinito alternados).
for (( i = 0; i < total; i++ )); do
    clase="${clases[i % 5]}"
    read -r -a lista_armas <<< "${armas[$clase]}"
    read -r -a lista_poderes <<< "${poderes[$clase]}"
    arma="${lista_armas[(i / 5) % ${#lista_armas[@]}]}"
    poder="${lista_poderes[(i / 15) % ${#lista_poderes[@]}]}"
    if (( i >= total - arcade )); then
        opciones="--partidas=1 --semilla=$(( 9000 + i * 101 )) --clase=$clase --arma=$arma --habilidad_clase=$poder --todo_desbloqueado"
        if (( (total - i) % 2 == 0 )); then
            opciones+=" --modo=sprint --habilidad=${habilidades[i % 3]}"
        else
            opciones+=" --modo=infinito --inmortal --oleadas=22"
        fi
        printf 'qa%02d|%s\n' "$i" "$opciones" >> "$salida/partidas.txt"
        continue
    fi
    opciones="--partidas=1 --semilla=$(( 8000 + i * 101 )) --clase=$clase --arma=$arma --habilidad_clase=$poder --todo_desbloqueado"
    opciones+=" --sectores=3 --ruta=${rutas[(i / 4) % 3]} --decisiones=${decisiones[(i / 2) % 3]}"
    opciones+=" --habilidad=${habilidades[(i + i / 3) % 3]} --contratos=${contratos[(i / 5) % 6]}"
    if (( i % 4 == 3 )); then
        opciones+=" --inmortal"
    fi
    printf 'qa%02d|%s\n' "$i" "$opciones" >> "$salida/partidas.txt"
done

correr() {
    local nombre="${1%%|*}" opciones="${1#*|}"
    local datos="$salida/appdata/$nombre"
    mkdir -p "$datos/Godot"
    local appdata="$datos"
    if command -v cygpath >/dev/null; then
        appdata="$(cygpath -m "$PWD/$datos")"
    fi
    local inicio=$SECONDS codigo=0
    # shellcheck disable=SC2086
    APPDATA="$appdata" LOCALAPPDATA="$appdata" timeout -k 10 "$limite" "$godot" --headless --path . --fixed-fps 60 -- --bot $opciones \
            "--informe=$salida/$nombre.json" > "$salida/$nombre.log" 2>&1 || codigo=$?
    local segundos=$(( SECONDS - inicio ))
    if (( codigo == 124 || codigo == 137 )); then
        echo "colgada $segundos" > "$salida/$nombre.estado"
        echo "COLGADA $nombre ($segundos s)"
    elif (( codigo != 0 )); then
        echo "salida=$codigo $segundos" > "$salida/$nombre.estado"
        echo "FALLO   $nombre ($segundos s, salida $codigo)"
    else
        echo "ok $segundos" > "$salida/$nombre.estado"
        echo "ok      $nombre ($segundos s) $(grep -m1 '^Bot 1/1' "$salida/$nombre.log" | cut -d'|' -f2-4)"
    fi
    # Renueva el candado para que otro check no lo dé por muerto mientras dure la QA.
    touch logs/.check.lock 2>/dev/null || true
}
export -f correr
export godot salida limite

inicio=$SECONDS
echo "QA: $total partidas, $procesos procesos a la vez, vigilante de cuelgue a $limite s por partida."
cut -d'|' -f1- "$salida/partidas.txt" | xargs -P "$procesos" -I{} bash -c 'correr "$@"' _ {}
echo "QA: partidas jugadas en $(( SECONDS - inicio )) s reales."

codigo=0
# V2.3: el informe también corre con su propia carpeta de datos (antes arrancaba el juego sobre el guardado real del
# jugador: solo lo leía, pero desde las ranuras el arranque migra el guardado antiguo).
datos_informe="$salida/appdata/informe"
mkdir -p "$datos_informe/Godot"
if command -v cygpath >/dev/null; then
    datos_informe="$(cygpath -m "$PWD/$datos_informe")"
fi
APPDATA="$datos_informe" LOCALAPPDATA="$datos_informe" timeout 120 "$godot" --headless --path . -s tools/qa_informe.gd -- "res://$salida" 2>&1 | tee "$salida/verificacion.txt" || codigo=1
grep -q "^QA: $total/$total partidas limpias" "$salida/verificacion.txt" || codigo=1
# Doble comprobación independiente del script de Godot (revisión 8Q, P3-11: también la salida de la verificación).
if grep -lE 'ERROR|WARNING' "$salida"/*.log "$salida/verificacion.txt"; then
    echo "QA: hay logs con ERROR o WARNING." >&2
    codigo=1
fi
if grep -l "sala inválida" "$salida"/*.log; then
    echo "QA: hay salas no válidas." >&2
    codigo=1
fi
for (( i = 0; i < total; i++ )); do
    [[ -f "$salida/$(printf 'qa%02d' "$i").json" ]] || { echo "QA: falta el informe de qa$(printf '%02d' "$i")." >&2; codigo=1; }
done
# V2.4: escenario fijo de estrés de dash continuo con ~30 enemigos.
echo "QA: corriendo escenario de estrés estres_dash..."
datos_estres="$salida/appdata/estres_dash"
mkdir -p "$datos_estres/Godot"
if command -v cygpath >/dev/null; then
    datos_estres="$(cygpath -m "$PWD/$datos_estres")"
fi
APPDATA="$datos_estres" LOCALAPPDATA="$datos_estres" timeout 90 "$godot" --headless --path . --fixed-fps 60 -- --perf --escena=estres_dash --segundos=2.0 "--informe=$salida/estres_dash.json" > "$salida/estres_dash.log" 2>&1 || codigo=1
if grep -qE 'ERROR|WARNING' "$salida/estres_dash.log"; then
    echo "QA: estres_dash sacó ERROR o WARNING en el log." >&2
    codigo=1
fi
[[ -f "$salida/estres_dash.json" ]] || { echo "QA: falta $salida/estres_dash.json." >&2; codigo=1; }
if (( codigo == 0 )); then
    echo "QA OK: $total/$total partidas limpias y estrés sin errores" | tee -a "$salida/verificacion.txt"
else
    echo "QA FALLA (ver $salida/verificacion.txt y $salida/resumen.md)" | tee -a "$salida/verificacion.txt"
fi
exit "$codigo"
