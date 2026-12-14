#!/usr/bin/env bash
# Capturas de todas las escenas del juego (fase 4B) con ventana: cada escena se monta sola con `-- --perf --escena=...`,
# juega el bot si aplica, guarda PNG cada --cada segundos y se cierra sola. Salida: logs/capturas/<escena>/ (+ perf.json).
#
# Uso: bash tools/capturas.sh [--resolucion=1280x720] [--idioma=es|en] [--cada=2] [--segundos=8] [--oleada=30] [escena ...]
#   Sin escenas: todas (menu hub sala jefe mapa exploit tienda dialogo pausa muerte arbol archivo selector opciones teclas victoria creditos
#   cinematica_intro final_a final_b) y además sala y jefe de las zonas 2 y 3.
#   Ejemplos: bash tools/capturas.sh sala jefe            # solo esas dos
#             bash tools/capturas.sh --cada=0.1 --segundos=4 sala   # ráfaga para revisar animaciones
#             bash tools/capturas.sh --resolucion=1920x1080 --idioma=en
#             bash tools/capturas.sh --clase=phreaker --skin=rotar sala   # V2-4: clase y skin (id o rotar)
set -euo pipefail
cd "$(dirname "$0")/.."

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
resolucion=1280x720
idioma=es
cada=2
segundos=8
# V2-5: oleada de la escena arcade (la arena del Infinito).
oleada=30
escenas=()
extra=()
for argumento in "$@"; do
    case "$argumento" in
        --resolucion=*) resolucion="${argumento#*=}" ;;
        --idioma=*) idioma="${argumento#*=}" ;;
        --cada=*) cada="${argumento#*=}" ;;
        --segundos=*) segundos="${argumento#*=}" ;;
        --clase=*|--skin=*|--arma=*|--cine|--derrotar=*|--fase2=*|--codigo=*|--puerta=*|--casilla=*) extra+=("$argumento") ;;  # V2-4 y V2.1: se pasan tal cual al juego
        --oleada=*) oleada="${argumento#*=}" ;;
        --*) echo "Opción desconocida: $argumento" >&2; exit 2 ;;
        *) escenas+=("$argumento") ;;
    esac
done
if (( ${#escenas[@]} == 0 )); then
    escenas=(menu hub sala jefe mapa exploit tienda dialogo pausa muerte arbol archivo selector cinematica_intro final_a final_b
        opciones teclas victoria creditos sala:2 jefe:2 sala:3 jefe:3 arcade codigo cine_root mando cine_root_fuera final_c poscreditos creditos_menu minimapa ranuras)
fi

# V2.2: carpeta de datos propia (como check.sh y qa.sh): las capturas no leen ni escriben el guardado ni los ajustes reales
# del jugador. CAPTURAS_DATOS_REALES=1 vuelve a usar la carpeta real (solo para mirar un guardado concreto).
if [[ -z "${CAPTURAS_DATOS_REALES:-}" ]] && command -v cygpath >/dev/null; then
    mkdir -p logs/appdata-capturas/Godot
    export APPDATA
    APPDATA="$(cygpath -m "$PWD/logs/appdata-capturas")"
    export LOCALAPPDATA="$APPDATA"
fi

raiz="$PWD/logs/capturas"
if command -v cygpath >/dev/null; then
    raiz="$(cygpath -m "$raiz")"
fi
mkdir -p logs/capturas
touch logs/.gdignore
fallos=0
for pedida in "${escenas[@]}"; do
    escena="${pedida%%:*}"
    zona=1
    [[ "$pedida" == *:* ]] && zona="${pedida##*:}"
    carpeta="$escena"
    (( zona != 1 )) && carpeta="${escena}_zona$zona"
    [[ "$resolucion" != 1280x720 ]] && carpeta="${carpeta}_$resolucion"
    [[ "$idioma" != es ]] && carpeta="${carpeta}_$idioma"
    mkdir -p "logs/capturas/$carpeta"
    rm -f "logs/capturas/$carpeta"/*.png
    echo "== $carpeta =="
    if ! timeout "$(( ${segundos%.*} + 60 ))" "$godot" --path . --windowed --resolution "$resolucion" -- --perf \
        "--escena=$escena" "--zona=$zona" "--idioma=$idioma" "--ventana=$resolucion" "--cada=$cada" "--segundos=$segundos" \
        "--capturas=$raiz/$carpeta" "--informe=logs/capturas/$carpeta/perf.json" "--oleada=$oleada" ${extra[@]+"${extra[@]}"}; then
        echo "FALLO: $carpeta" >&2
        fallos=$((fallos + 1))
    fi
done
echo "Capturas en logs/capturas/ ($fallos fallos)"
exit $(( fallos > 0 ))
