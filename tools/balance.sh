#!/usr/bin/env bash
# Simulador de balance (fase 7B): corre el bot en paralelo (varios procesos, semillas distintas, APPDATA propio por
# proceso) y genera docs/BALANCE.md con tools/balance_informe.gd.
#
# Uso: bash tools/balance.sh [--partidas=N] [--procesos=P] [--solo=grupo1,grupo2] [--sin-informe]
#   --partidas=N   partidas por clase y nivel de habilidad en los grupos principales (40 por defecto)
#   --procesos=P   procesos a la vez (6 por defecto y como mucho)
#   --solo=...     solo esos grupos: base, mitad, armas, explorar, contratos, progresivo, aprende
#   --plan         lista las tareas que jugaría (nombre|argumentos) y sale
#   --informe-solo genera docs/BALANCE.md con lo que ya haya en logs/balance (sin jugar)
# Grupos (habilidad del bot entre paréntesis):
#   base        sin meta, ruta corta, armas de base (0.4 / 0.7 / 0.95), N por clase y nivel
#   mitad       árbol de PARCHE a la mitad (0.7), N por clase
#   armas       sin meta, las 13 armas por turnos y habilidad al azar (0.7), N/2 por ciclo de 15 partidas (V2-4: 5 clases)
#   explorar    sin meta, ruta larga (0.7), N/2 por clase (se compara con base 0.7, ruta corta)
#   contratos   cada contrato solo (0.95), N/8 por contrato
#   progresivo  empieza sin meta y compra el árbol con lo que gana hasta completarlo (0.7), una tanda por clase
#   aprende     el bot mejora contra cada jefe con los intentos (0.7), N/2 partidas
set -euo pipefail
cd "$(dirname "$0")/.."

partidas=40
procesos=6
solo=""
jugar=1
for argumento in "$@"; do
    case "$argumento" in
        --partidas=*) partidas="${argumento#*=}" ;;
        --procesos=*) procesos="${argumento#*=}" ;;
        --solo=*) solo="${argumento#*=}" ;;
        --informe-solo) jugar=0 ;;
        --plan) plan=1 ;;
        *) echo "Uso: bash tools/balance.sh [--partidas=N] [--procesos=P] [--solo=grupos] [--informe-solo]" >&2; exit 2 ;;
    esac
done
(( procesos > 6 )) && procesos=6
(( procesos < 1 )) && procesos=1
(( partidas < 1 )) && partidas=1

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
# BALANCE_SALIDA: otra carpeta (tools/probar_balance.sh la usa para no tocar logs/balance).
salida="${BALANCE_SALIDA:-logs/balance}"
mkdir -p "$salida"
touch logs/.gdignore

quiere() {
    [[ -z "$solo" || ",$solo," == *",$1,"* ]]
}

# Una tarea por línea: nombre|argumentos del bot. Las tandas largas se parten en lotes para repartir mejor los procesos.
lote=$(( partidas >= 20 ? 10 : partidas ))
tareas=()
semilla=1000
# B-029 (punto 8): LOTE_CICLO fija el tamaño del lote a un múltiplo del ciclo de rotación (9 armas, 10 contratos)
# para que cada lote reparta igual las armas o los contratos.
agregar() {
    local nombre="$1" cantidad="$2"
    shift 2
    local hechas=0 parte=0 tamano="${LOTE_CICLO:-$lote}"
    while (( hechas < cantidad )); do
        local este=$(( cantidad - hechas < tamano ? cantidad - hechas : tamano ))
        tareas+=("${nombre}__${parte}|--partidas=$este --semilla=$semilla $*")
        semilla=$(( semilla + 1000 ))
        hechas=$(( hechas + este ))
        parte=$(( parte + 1 ))
    done
}
# V2-4: con la Daemonista y el Phreaker (se piden con --clase=, así juegan aunque el guardado no las tenga).
clases=(rompehielos script_kiddie rootkit daemonista phreaker)
if quiere base; then
    for habilidad in ${HABILIDADES:-0.4 0.7 0.95}; do
        for clase in "${clases[@]}"; do
            agregar "base__h${habilidad}__$clase" "$partidas" --clase=$clase --habilidad=$habilidad --meta=nada --decisiones=azar
        done
    done
fi
if quiere mitad; then
    for clase in "${clases[@]}"; do
        agregar "mitad__h0.7__$clase" "$partidas" --clase=$clase --habilidad=0.7 --meta=mitad --decisiones=azar
    done
fi
if quiere armas; then
    # --arma=rotar con --clase=todas: cada 15 partidas pasan las 13 armas (V2-4: 5 clases; 3 vueltas por clase).
    LOTE_CICLO=17 agregar "armas__h0.7" $(( (partidas / 2 > 0 ? partidas / 2 : 1) * 17 )) --clase=todas --habilidad=0.7 --meta=nada --decisiones=azar --todo_desbloqueado --arma=rotar
fi
if quiere explorar; then
    for clase in "${clases[@]}"; do
        agregar "explorar__h0.7__$clase" $(( partidas / 2 > 0 ? partidas / 2 : 1 )) --clase=$clase --habilidad=0.7 --meta=nada --decisiones=azar --ruta=explorar
    done
fi
if quiere contratos; then
    contratos=veloces,sin_tiendas,elites_dobles,una_vida,furia,ciegos,niebla,reloj,inflacion,fragil
    LOTE_CICLO=10 agregar "contratos__h0.95" $(( (partidas / 8 > 0 ? partidas / 8 : 1) * 10 )) --clase=todas --habilidad=0.95 --meta=nada --decisiones=azar --todo_desbloqueado "--contrato=$contratos"
fi
if quiere progresivo; then
    for clase in "${clases[@]}"; do
        # Una sola tanda por clase (la meta pasa de una partida a la siguiente); para al completar el árbol.
        tareas+=("progresivo__h0.7__${clase}__0|--partidas=60 --semilla=$semilla --clase=$clase --habilidad=0.7 --meta=progresivo --decisiones=azar")
        semilla=$(( semilla + 1000 ))
    done
fi
if quiere aprende; then
    tareas+=("aprende__h0.7__0|--partidas=$(( partidas / 2 > 0 ? partidas / 2 : 1 )) --semilla=$semilla --clase=todas --habilidad=0.7 --meta=nada --decisiones=azar --aprende")
fi

correr() {
    local nombre="${1%%|*}" opciones="${1#*|}"
    local datos="$salida/appdata/$nombre"
    mkdir -p "$datos/Godot"
    local appdata="$datos"
    if command -v cygpath >/dev/null; then
        appdata="$(cygpath -m "$PWD/$datos")"
    fi
    local cantidad
    cantidad="$(sed -n 's/.*--partidas=\([0-9]*\).*/\1/p' <<< "$opciones")"
    local inicio=$SECONDS intento
    for intento in 1 2 3; do
        # shellcheck disable=SC2086
        APPDATA="$appdata" LOCALAPPDATA="$appdata" timeout "$(( ${cantidad:-10} * 900 + 300 ))" "$godot" --headless --path . --fixed-fps 60 -- --bot $opciones \
                "--informe=$salida/$nombre.json" > "$salida/$nombre.log" 2>&1 &
        local proceso=$! espera=0
        # Vigía: si el proyecto no compiló al arrancar, Godot se queda abierto sin jugar; se corta a los 30 s.
        while kill -0 "$proceso" 2>/dev/null; do
            sleep 5
            espera=$(( espera + 5 ))
            if (( espera >= 30 )) && grep -qE "Parse Error|Compile Error" "$salida/$nombre.log" && ! grep -q "^Bot " "$salida/$nombre.log"; then
                kill "$proceso" 2>/dev/null
                break
            fi
        done
        if wait "$proceso" && [[ -f "$salida/$nombre.json" ]]; then
            echo "ok    $nombre ($(( SECONDS - inicio )) s)"
            return 0
        fi
        # Si no llegó a jugar (otra IA dejó el proyecto sin compilar en ese momento), se reintenta.
        if grep -q "^Bot " "$salida/$nombre.log" || ! grep -q "SCRIPT ERROR" "$salida/$nombre.log"; then
            break
        fi
        sleep 60
    done
    echo "FALLO $nombre ($(( SECONDS - inicio )) s): ver $salida/$nombre.log"
    return 1
}

# El proyecto compila (otra IA puede estar editando a la vez): espera hasta 30 min a que no haya errores de script.
compila() {
    local intento
    for intento in $(seq 1 60); do
        if ! timeout 120 "$godot" --headless --path . --quit-after 2 2>&1 | grep -q "SCRIPT ERROR"; then
            return 0
        fi
        echo "El proyecto no compila ahora mismo; espero 30 s..." >&2
        sleep 30
    done
    return 1
}
export -f correr
export godot salida

# --plan: solo lista las tareas (nombre|argumentos), sin jugar ni borrar nada.
if (( ${plan:-0} )); then
    printf '%s\n' "${tareas[@]}"
    exit 0
fi

if (( jugar )); then
    compila || { echo "El proyecto no compila: no se juega." >&2; exit 1; }
    echo "Simulador de balance: ${#tareas[@]} tareas, $procesos procesos a la vez, $partidas partidas por clase y nivel."
    # B-029 (punto 8): se borran todos los informes de los grupos que se van a jugar (no solo los de estas tareas), para
    # no mezclar en docs/BALANCE.md tandas con números distintos.
    for tarea in "${tareas[@]}"; do
        grupo="${tarea%%__*}"
        rm -f "$salida/${grupo}__"*.json "$salida/${grupo}__"*.log
    done
    printf '%s\n' "${tareas[@]}" | xargs -P "$procesos" -I{} bash -c 'correr "$@"' _ {} || fallos=1
fi
timeout 600 "$godot" --headless --path . -s tools/balance_informe.gd -- "res://$salida" "res://docs/BALANCE.md" || fallos=1
if (( ${fallos:-0} )); then
    echo "Alguna tanda falló (ver FALLO arriba): el informe puede estar incompleto." >&2
    exit 1
fi
