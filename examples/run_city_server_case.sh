#!/usr/bin/env bash
set -euo pipefail

# Template for a server-side city run. Update the mesh path and output folder
# to match the available server data.

MESH_PATH="${MESH_PATH:-/scratch/sahakyan/Project_paper_correct/meshes/city/anders_2026_05_03_volume_family/L500_H80_h5_d1_poseidon/volume_mesh_gbg.xdmf}"
CASE_DIR="${CASE_DIR:-results/example_city_f5_h5}"

mkdir -p "$CASE_DIR/data" "$CASE_DIR/outputs" "$CASE_DIR/logs"

export HELMHOLTZ_MESH_PATH="$MESH_PATH"
export HELMHOLTZ_FREQUENCY_HZ="${HELMHOLTZ_FREQUENCY_HZ:-5}"
export HELMHOLTZ_RHO="${HELMHOLTZ_RHO:-1.10}"
export HELMHOLTZ_N_SUBDOMAINS="${HELMHOLTZ_N_SUBDOMAINS:-16}"
export HELMHOLTZ_OVERLAP_LAYERS="${HELMHOLTZ_OVERLAP_LAYERS:-1}"
export HELMHOLTZ_OVERSAMPLE_LAYERS="${HELMHOLTZ_OVERSAMPLE_LAYERS:-3}"
export HELMHOLTZ_PRECONDITIONER_NPZ="$CASE_DIR/data/preconditioner_data.npz"
export HELMHOLTZ_SOLUTION_NPY="$CASE_DIR/outputs/solution.npy"
export HELMHOLTZ_SOLUTION_XDMF="$CASE_DIR/outputs/solution.xdmf"
export HELMHOLTZ_GMRES_HISTORY="$CASE_DIR/outputs/gmres_history.txt"

python -m scripts.run_offline 2>&1 | tee "$CASE_DIR/logs/offline.log"
python -m scripts.run_solve 2>&1 | tee "$CASE_DIR/logs/online.log"
