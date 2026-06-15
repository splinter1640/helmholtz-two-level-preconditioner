#!/bin/bash
set -euo pipefail

cd /scratch/sahakyan/Project_paper_correct

run_one () {
  local h="$1"
  local os="$2"

  local experiment="city_f20_paperpou_h${h}_M64_os${os}_nloc50_2026_05_20"
  local case="city_realmesh_L500_H80_h${h}_d1_poseidon_f20_nloc50_M64_ol1_os${os}_pw16_paperpou"
  local run="results/structured_runs/${experiment}/${case}"

  echo "=================================================="
  echo "[CITY F20] h=${h}, M=64, nloc=50, os=${os}"
  echo "=================================================="

  export HELMHOLTZ_MESH_PATH="meshes/city/anders_2026_05_03_volume_family/L500_H80_h${h}_d1_poseidon/volume_mesh_gbg.xdmf"
  export HELMHOLTZ_FREQUENCY_HZ=20
  export HELMHOLTZ_RHO=1.10
  export HELMHOLTZ_N_SUBDOMAINS=64
  export HELMHOLTZ_OVERLAP_LAYERS=1
  export HELMHOLTZ_OVERSAMPLE_LAYERS="${os}"
  export HELMHOLTZ_NMODES_PER_PATCH=50
  export HELMHOLTZ_PATCH_WORKERS=16

  export HELMHOLTZ_LOCAL_EVP_BACKEND=arpack
  export HELMHOLTZ_ARPACK_NEV_INITIAL=90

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
    return 0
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
}

# Same setup as previous 20 Hz city runs:
# h5 and h4 used os=2; h3 used os=0 to reduce memory.
run_one 5 2
run_one 4 2
run_one 3 0

echo "[ALL DONE] city f20 nloc50 sequence"
