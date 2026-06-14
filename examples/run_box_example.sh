#!/usr/bin/env bash
set -euo pipefail

# Example only. Replace MESH_PATH with a mesh available on your machine.
MESH_PATH="${MESH_PATH:-/path/to/box/volume_mesh_gbg.xdmf}"

export HELMHOLTZ_MESH_PATH="$MESH_PATH"
export HELMHOLTZ_FREQUENCY_HZ="${HELMHOLTZ_FREQUENCY_HZ:-10}"
export HELMHOLTZ_RHO="${HELMHOLTZ_RHO:-1.10}"
export HELMHOLTZ_N_SUBDOMAINS="${HELMHOLTZ_N_SUBDOMAINS:-16}"
export HELMHOLTZ_OVERLAP_LAYERS="${HELMHOLTZ_OVERLAP_LAYERS:-1}"
export HELMHOLTZ_OVERSAMPLE_LAYERS="${HELMHOLTZ_OVERSAMPLE_LAYERS:-3}"

mkdir -p data outputs logs

export HELMHOLTZ_PRECONDITIONER_NPZ="data/preconditioner_data.npz"
export HELMHOLTZ_SOLUTION_NPY="outputs/solution.npy"
export HELMHOLTZ_SOLUTION_XDMF="outputs/solution.xdmf"
export HELMHOLTZ_GMRES_HISTORY="outputs/gmres_history.txt"

python -m scripts.run_offline 2>&1 | tee logs/offline.log
python -m scripts.run_solve 2>&1 | tee logs/online.log
