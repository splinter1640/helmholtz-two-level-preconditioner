#!/bin/bash
set -euo pipefail

cd /scratch/sahakyan/Project_paper_correct

experiment="city_f30_paperpou_h3_M64_os1_nloc60_2026_05_23"
case="city_realmesh_L500_H80_h3_d1_poseidon_f30_nloc60_M64_ol1_os1_pw16_paperpou"
run="results/structured_runs/$experiment/$case"

echo "=================================================="
echo "[CITY F30] h=3, M=64, nloc=60, os=1"
echo "=================================================="

export HELMHOLTZ_MESH_PATH="meshes/city/anders_2026_05_03_volume_family/L500_H80_h3_d1_poseidon/volume_mesh_gbg.xdmf"
export HELMHOLTZ_FREQUENCY_HZ=30
export HELMHOLTZ_RHO=1.10
export HELMHOLTZ_N_SUBDOMAINS=64
export HELMHOLTZ_OVERLAP_LAYERS=1
export HELMHOLTZ_OVERSAMPLE_LAYERS=1
export HELMHOLTZ_NMODES_PER_PATCH=60
export HELMHOLTZ_PATCH_WORKERS=16

export HELMHOLTZ_LOCAL_EVP_BACKEND=arpack
export HELMHOLTZ_ARPACK_NEV_INITIAL=100
export HELMHOLTZ_ARPACK_NCV_MIN_EXTRA=60
export HELMHOLTZ_ARPACK_MAXITER=1000
export HELMHOLTZ_ARPACK_TOL=1e-8
export HELMHOLTZ_ARPACK_GROWTH=1.5
export HELMHOLTZ_ARPACK_MAX_NEV_FRAC=0.85

export HELMHOLTZ_LOCAL_SOLVER=lu
export HELMHOLTZ_COARSE_SOLVER=lu
export HELMHOLTZ_OUTER_SOLVER=gmres
export HELMHOLTZ_OUTER_RTOL=1e-6
export HELMHOLTZ_GMRES_RESTART=100
export HELMHOLTZ_OUTER_MAX_IT=300
export HELMHOLTZ_WRITE_SOLUTION=1
export HELMHOLTZ_VERBOSE=1

if [ -f "$run/outputs/solution.npy" ] && grep -q "\[solve\] finished" "$run/logs/online.log" 2>/dev/null; then
  echo "[SKIP] completed solution already exists: $run"
  exit 0
fi

if /usr/bin/time -p ./experiments/run_managed_case.sh "$experiment" "$case"; then
  if grep -q "\[solve\] finished" "$run/logs/online.log"; then
    echo "[CLEANUP] solve finished; deleting preconditioner NPZ"
    ls -lh "$run/data/preconditioner_data.npz" 2>/dev/null || true
    rm -f "$run/data/preconditioner_data.npz"
    echo "[DONE] $case"
  else
    echo "[WARNING] run command returned success, but solve-finished marker was not found; NPZ not deleted"
    exit 1
  fi
else
  echo "[FAILED] $case"
  echo "[KEEP] NPZ kept for inspection if it exists"
  exit 1
fi
