#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "usage: $0 <experiment> <case_name>"
  echo "example: $0 oversampling f20_rho1p3_M16_os3"
  exit 1
fi

EXP_NAME="$1"
CASE_NAME="$2"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CASE_DIR="$ROOT/results/structured_runs/$EXP_NAME/$CASE_NAME"

mkdir -p "$CASE_DIR"/data
mkdir -p "$CASE_DIR"/outputs
mkdir -p "$CASE_DIR"/logs
mkdir -p "$CASE_DIR"/meta

export HELMHOLTZ_PRECONDITIONER_NPZ="$CASE_DIR/data/preconditioner_data.npz"
export HELMHOLTZ_SOLUTION_NPY="$CASE_DIR/outputs/solution.npy"
export HELMHOLTZ_SOLUTION_XDMF="$CASE_DIR/outputs/solution.xdmf"
export HELMHOLTZ_GMRES_HISTORY="$CASE_DIR/outputs/gmres_history.txt"
export HELMHOLTZ_WRITE_SOLUTION=1
export HELMHOLTZ_WRITE_GMRES_HISTORY=1
export HELMHOLTZ_VERBOSE=1

echo "==================================================" | tee "$CASE_DIR/logs/master.log"
echo "[managed] experiment = $EXP_NAME" | tee -a "$CASE_DIR/logs/master.log"
echo "[managed] case       = $CASE_NAME" | tee -a "$CASE_DIR/logs/master.log"
echo "[managed] case dir   = $CASE_DIR" | tee -a "$CASE_DIR/logs/master.log"
echo "==================================================" | tee -a "$CASE_DIR/logs/master.log"

python -m scripts.run_offline 2>&1 | tee "$CASE_DIR/logs/offline.log"
python -m scripts.run_solve   2>&1 | tee "$CASE_DIR/logs/online.log"

cat > "$CASE_DIR/meta/paths.txt" <<EOF
CASE_DIR=$CASE_DIR
PRECONDITIONER_NPZ=$HELMHOLTZ_PRECONDITIONER_NPZ
SOLUTION_NPY=$HELMHOLTZ_SOLUTION_NPY
SOLUTION_XDMF=$HELMHOLTZ_SOLUTION_XDMF
GMRES_HISTORY=$HELMHOLTZ_GMRES_HISTORY
EOF

echo "[managed] done"
