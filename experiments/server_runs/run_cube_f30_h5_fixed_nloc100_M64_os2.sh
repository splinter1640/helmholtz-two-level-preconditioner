#!/bin/bash
set -euo pipefail

cd /scratch/sahakyan/Project_paper_correct

experiment="cube_f30_fixed_nloc100_M64_os2_mesh_study_2026_05_17"
case="cube_L200_H80_h5_d1_f30_nloc100_M64_ol1_os2_pw16_paperpou"

export HELMHOLTZ_MESH_PATH="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h5_d1_cube/volume_mesh_gbg.xdmf"
export HELMHOLTZ_FREQUENCY_HZ=30
export HELMHOLTZ_RHO=1.10
export HELMHOLTZ_N_SUBDOMAINS=64
export HELMHOLTZ_OVERLAP_LAYERS=1
export HELMHOLTZ_OVERSAMPLE_LAYERS=2
export HELMHOLTZ_NMODES_PER_PATCH=100
export HELMHOLTZ_PATCH_WORKERS=16

export HELMHOLTZ_LOCAL_EVP_BACKEND=arpack
export HELMHOLTZ_ARPACK_NEV_INITIAL=140
export HELMHOLTZ_ARPACK_NCV_MIN_EXTRA=60
export HELMHOLTZ_ARPACK_MAXITER=1000
export HELMHOLTZ_ARPACK_TOL=1e-8
export HELMHOLTZ_ARPACK_GROWTH=1.5
export HELMHOLTZ_ARPACK_MAX_NEV_FRAC=0.85

export OMP_NUM_THREADS=16
export OPENBLAS_NUM_THREADS=16
export MKL_NUM_THREADS=16
export NUMEXPR_NUM_THREADS=16

run="results/structured_runs/$experiment/$case"
npz="$run/data/preconditioner_data.npz"

echo "[RUN] $case"

start=$(date +%s)
/usr/bin/time -p ./experiments/run_managed_case.sh "$experiment" "$case"
end=$(date +%s)

echo "[TOTAL_SECONDS] $((end-start))"

if grep -q "\[solve\] finished" "$run/logs/online.log" && [ -f "$run/outputs/solution.npy" ]; then
  echo "[CLEANUP] solve finished; deleting NPZ: $npz"
  ls -lh "$npz" 2>/dev/null || true
  rm -f "$npz"
fi

echo "[DONE] $case"
