#!/bin/bash
set -euo pipefail

cd /scratch/sahakyan/Project_paper_correct

run="results/structured_runs/cube_f20_paperpou_baseline_2026_05_12/cube_L200_H80_h4_d1_f20_rho1p10_M16_ol1_os3_pw16_paperpou"

export HELMHOLTZ_MESH_PATH="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h4_d1_cube/volume_mesh_gbg.xdmf"
export HELMHOLTZ_FREQUENCY_HZ=20
export HELMHOLTZ_RHO=1.10
export HELMHOLTZ_N_SUBDOMAINS=16
export HELMHOLTZ_OVERLAP_LAYERS=1
export HELMHOLTZ_OVERSAMPLE_LAYERS=3

export HELMHOLTZ_PRECONDITIONER_NPZ="$run/data/preconditioner_data.npz"
export HELMHOLTZ_WRITE_SOLUTION=0
export HELMHOLTZ_VERBOSE=1

export HELMHOLTZ_RICHARDSON_OMEGA=1.0
export HELMHOLTZ_RICHARDSON_MAX_IT=80
export HELMHOLTZ_RICHARDSON_RTOL=1.0e-6
export HELMHOLTZ_RICHARDSON_HISTORY="$run/outputs/richardson_history.txt"

mkdir -p "$run/logs" "$run/outputs"

echo "=================================================="
echo "[RICHARDSON DIAGNOSTIC]"
echo "[RUN] $run"
echo "=================================================="

/usr/bin/time -p python -m scripts.run_richardson_diagnostic 2>&1 | tee "$run/logs/richardson_diag.log"
