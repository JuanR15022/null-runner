#!/usr/bin/env bash
# B-029 (punto 8): comprueba tools/balance.sh sin jugar partidas de verdad (lo llama tools/check.sh):
#  1. las tandas de armas y de contratos se trocean en lotes múltiplos de su ciclo (15 partidas de armas con las 5 clases
#     desde V2-4, 10 contratos);
#  2. si fallan los procesos del bot, balance.sh sale con error (con un "Godot" falso que siempre falla, en otra carpeta);
#  3. antes de jugar un grupo se borran todos sus informes viejos (también los de otro --partidas).
set -euo pipefail
cd "$(dirname "$0")/.."

plan="$(bash tools/balance.sh --plan --partidas=20 --solo=armas,contratos)"
while IFS= read -r tarea; do
    nombre="${tarea%%|*}"
    cantidad="$(sed -n 's/.*--partidas=\([0-9]*\).*/\1/p' <<< "$tarea")"
    case "$nombre" in
        armas__*) ciclo=17 ;;  # V2.2: 9 personajes → 17 pares (personaje, variante)
        contratos__*) ciclo=10 ;;
        *) continue ;;
    esac
    if (( cantidad % ciclo != 0 )); then
        echo "balance.sh: el lote $nombre tiene $cantidad partidas (no es múltiplo de $ciclo)" >&2
        exit 1
    fi
done <<< "$plan"

prueba=logs/tmp/balance-prueba
rm -rf "$prueba"
mkdir -p "$prueba"
echo '{}' > "$prueba/base__h9__viejo__7.json"
falso="$prueba/godot-falso.sh"
# Revisión 8Q (P2-1): el "Godot" falso solo falla al jugar (--bot); el informe (balance_informe.gd) y la comprobación
# de que el proyecto compila salen bien. Así, si correr() volviera a tragarse los errores del bot, balance.sh saldría
# con 0 y esta prueba fallaría (antes fallaba también el informe y tapaba el fallo).
cat > "$falso" <<'FALSO'
#!/usr/bin/env bash
for argumento in "$@"; do
    [[ "$argumento" == "--bot" ]] && exit 3
done
exit 0
FALSO
chmod +x "$falso"
# El falso tiene que distinguir los dos casos (si no, la prueba de abajo no prueba nada).
if ! "$falso" --headless -s tools/balance_informe.gd || "$falso" --headless -- --bot; then
    echo "probar_balance.sh: el Godot falso no distingue el bot del informe" >&2
    exit 1
fi
if GODOT="$falso" BALANCE_SALIDA="$prueba" HABILIDADES=0.7 bash tools/balance.sh --solo=base --partidas=1 --procesos=3 > "$prueba/salida.txt" 2>&1; then
    echo "balance.sh: sale con 0 aunque fallen todos los procesos del bot" >&2
    exit 1
fi
if [[ -e "$prueba/base__h9__viejo__7.json" ]]; then
    echo "balance.sh: no borra los informes viejos del grupo antes de jugarlo" >&2
    exit 1
fi
rm -rf "$prueba"
echo "balance.sh comprobado: lotes por ciclo, errores propagados y grupos limpios"
