#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# --rapido: importar + pruebas + 1 partida inmortal + 1 normal (< 4 min) para iterar; el check completo sigue siendo el que vale.
rapido=0
for argumento in "$@"; do
    case "$argumento" in
        --rapido) rapido=1 ;;
        *) echo "Uso: bash tools/check.sh [--rapido]" >&2; exit 2 ;;
    esac
done
modos=(inmortal normal explorar azar armas firmware)
# V2-5: Arcade: 2 Sprints normales y 1 Infinito inmortal de 22 oleadas (2 jefes y cambios de zona).
modos+=(sprint infinito)
# V2.1: 2 partidas de un sector por el camino real del código secreto (modo prueba: todo desbloqueado y al máximo).
modos+=(prueba)
if (( rapido )); then
    modos=(inmortal normal)
fi

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
mkdir -p logs
touch logs/.gdignore
# Candado: solo un check a la vez (varias IA pueden trabajar en paralelo). Un candado de más de 25 min se da por muerto.
while ! mkdir logs/.check.lock 2>/dev/null; do
    if [[ -n "$(find logs/.check.lock -maxdepth 0 -mmin +25 2>/dev/null)" ]]; then
        rmdir logs/.check.lock 2>/dev/null || true
    else
        echo "Otro check en curso; espero..." >&2
        sleep 10
    fi
done
trap 'rmdir logs/.check.lock 2>/dev/null' EXIT
if command -v cygpath >/dev/null; then
    mkdir -p logs/appdata/Godot
    export APPDATA
    APPDATA="$(cygpath -m "$PWD/logs/appdata")"
    export LOCALAPPDATA="$APPDATA"
    # El sandbox de Windows puede impedir que Godot abra el almacén del sistema.
    ca=/mingw64/etc/ssl/certs/ca-bundle.crt
    if [[ -f "$ca" ]]; then
        ca="$(cygpath -m "$ca")"
        if [[ -z "${GODOT:-}" ]]; then
            # Enlazamos el motor en logs para aislar la configuración de importación.
            mkdir -p logs/godot
            for binario in Godot_v4.7.2-stable_win64{,_console}.exe; do
                if [[ ! "tools/godot/$binario" -ef "logs/godot/$binario" ]]; then
                    ln -f "tools/godot/$binario" "logs/godot/$binario"
                fi
            done
            godot="./logs/godot/${godot##*/}"
            printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nnetwork/tls/editor_tls_certificates = "%s"\n' "$ca" > logs/appdata/Godot/editor_settings-4.7.tres
        fi
        if [[ ! -e override.cfg ]]; then
            (set -o noclobber; printf '[network]\ntls/certificate_bundle_override="%s"\n' "$ca" > override.cfg)
            trap 'rm -f -- override.cfg; rmdir logs/.check.lock 2>/dev/null' EXIT
        fi
    fi
fi

{
    echo "== Importación =="
    timeout 300 "$godot" --headless --path . --import || exit 1
    echo "== Pruebas =="
    # Las pruebas de jefes simulan peleas largas; con las de armas y hub ya no caben en 5 min en equipos cargados.
    timeout 900 "$godot" --headless --path . --fixed-fps 60 -s tests/run_tests.gd || exit 1
    echo "== Simulador de balance (sin jugar) =="
    timeout 120 bash tools/probar_balance.sh || exit 1
    for modo in "${modos[@]}"; do
        # Las partidas inmortales recorren las dos ramas de la historia (final A y final B);
        # la exploradora recorre el mapa buscando salas opcionales y secretos (--ruta=explorar) y la de azar elige al azar;
        # las de armas son 15 partidas de un sector que usan las 13 armas y las 13 habilidades de las 5 clases, con 3 contratos
        # y una skin distinta en cada una (V2-4: Daemonista y Phreaker con --todo_desbloqueado, --skin=rotar);
        # las de firmware son 6 de un sector con arma legendaria forzada (módulos, legendarios, consumibles y comerciante).
        case "$modo" in
            inmortal) cantidad=2; opciones=(--inmortal --decisiones=empatia,control) ;;
            normal) cantidad=3; opciones=(--decisiones=azar --revivir) ;;
            # V2.2 (B-050): 2 exploradoras, para que la cobertura de desafíos no dependa de la única sala de desafío de una semilla.
            explorar) cantidad=2; opciones=(--inmortal --decisiones=empatia --ruta=explorar) ;;
            azar) cantidad=1; opciones=(--inmortal --decisiones=control --ruta=azar) ;;
            armas) cantidad=17; opciones=(--inmortal --decisiones=empatia --sectores=1 --todo_desbloqueado --arma=rotar --habilidad_clase=rotar --contratos=3 --skin=rotar) ;;
            # V2-3: 6 partidas de un sector con arma legendaria forzada: entre todas, los 10 módulos, los 6 legendarios,
            # los 4 consumibles y el comerciante PROXY (verificador: CoberturaInforme.firmware).
            firmware) cantidad=6; opciones=(--inmortal --decisiones=empatia --sectores=1 --armas_rareza=legendaria) ;;
            # V2-5: modo Arcade (verificador: InformeArcade.verificar).
            sprint) cantidad=2; opciones=(--modo=sprint) ;;
            infinito) cantidad=1; opciones=(--modo=infinito --inmortal --oleadas=22) ;;
            # V2.1: código secreto (la línea «MODO PRUEBA» de cada partida se comprueba al final).
            prueba) cantidad=2; opciones=(--inmortal --decisiones=empatia --sectores=1 --codigo=juanjose) ;;
        esac
        limite=$((cantidad * 180 + 120))
        # V2-5: las 22 oleadas del Infinito (con dos jefes) piden más que una partida corta.
        [[ "$modo" == infinito ]] && limite=900
        if (( rapido )); then
            # Una sola partida inmortal: una sola política (el verificador exige un final por política).
            cantidad=1
            [[ "$modo" == inmortal ]] && opciones=(--inmortal --decisiones=empatia)
        fi
        echo "== Bot: $cantidad partidas ($modo) =="
        timeout "$limite" "$godot" --headless --path . --fixed-fps 60 -- --bot "--partidas=$cantidad" --semilla=1 --clase=todas "--informe=logs/bot-$modo.json" "${opciones[@]}" || exit 1
        timeout 30 "$godot" --headless --path . -s tools/verificar_informe.gd -- "res://logs/bot-$modo.json" "${opciones[@]}" || exit 1
    done
    if (( ! rapido )); then
        echo "== Tipos de nodo visitados =="
        timeout 30 "$godot" --headless --path . -s tools/verificar_informe.gd -- --nodos res://logs/bot-inmortal.json res://logs/bot-normal.json res://logs/bot-explorar.json res://logs/bot-azar.json || exit 1
        echo "== Rendimiento (headless: arranca y sale) =="
        timeout 120 "$godot" --headless --path . -- --perf --informe=logs/perf-headless.json || exit 1
    fi
} 2>&1 | tee logs/check.log

if grep -nE 'ERROR|WARNING' logs/check.log; then
    exit 1
fi
cantidades=(1 2 3 17 6)  # V2.2: 9 personajes → 17 pares (personaje, variante) en la tanda de armas
# V2-5: Sprint (2) e Infinito (1).
cantidades+=(2 1)
# V2.1: las 2 partidas del código secreto salen marcadas como de prueba.
if (( ! rapido )); then
    [[ "$(grep -c '^MODO PRUEBA | exploits' logs/check.log)" == 2 ]] || exit 1
fi
if (( rapido )); then
    cantidades=(1)
fi
for cantidad in "${cantidades[@]}"; do
    grep -q "^Bot: $cantidad/$cantidad partidas; 0 atascadas; 0 errores" logs/check.log || exit 1
done
if (( rapido )); then
    echo "CHECK RAPIDO OK (falta el check completo)" | tee -a logs/check.log
else
    echo "CHECK OK" | tee -a logs/check.log
fi
