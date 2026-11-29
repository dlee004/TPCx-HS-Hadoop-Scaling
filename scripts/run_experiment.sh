#!/bin/bash
# Run the TPCx-HS kit once (two benchmark runs) and keep its output in a folder named
# after the current worker count and data size, e.g. ~/results/w4_10gb.
# Usage: bash run_experiment.sh SIZE
#   SIZE: 1g (1 GB), 10g (10 GB), 1 (100 GB, kit test size), 2 (1 TB, smallest official SF)
set -e

SIZE=${1:?size: 1g, 10g, 1 or 2}
case $SIZE in
  1g)  PREFIX=1GB;   LABEL=1gb ;;
  10g) PREFIX=10GB;  LABEL=10gb ;;
  1)   PREFIX=100GB; LABEL=100gb ;;
  2)   PREFIX=1TB;   LABEL=1tb ;;
  *)   echo "unknown size $SIZE"; exit 1 ;;
esac

KIT=$(dirname "$(find "$HOME/tpcxhs-kit" -name TPCx-HS-master.sh | head -1)")
WORKERS=$(yarn node -list 2>/dev/null | grep -c RUNNING)
OUT="$HOME/results/w${WORKERS}_${LABEL}"
mkdir -p "$OUT"

cd "$KIT"
./TPCx-HS-master.sh -m -g "$SIZE" > "$OUT/console.out" 2>&1 || true
cp "TPCx-HS-result-$PREFIX.log" "$OUT/"
grep -E "FAILURE|Total Time|HSph@SF\)" "$OUT/console.out" | sed 's/\x1b\[[0-9;]*m//g' > "$OUT/summary.txt"
cat "$OUT/summary.txt"
