#!/bin/bash
set -euo pipefail

cd /scratch/sahakyan/Project_paper_correct

experiment="cube_f30_fixed_nloc100_M64_os2_mesh_study_2026_05_17"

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

for htag in h4 h3 h2p5; do
  if [ "$htag" = "h4" ]; then
    mesh="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h4_d1_cube/volume_mesh_gbg.xdmf"
    case="cube_L200_H80_h4_d1_f30_nloc100_M64_ol1_os2_pw16_paperpou"
  elif [ "$htag" = "h3" ]; then
    mesh="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h3_d1_cube/volume_mesh_gbg.xdmf"
    case="cube_L200_H80_h3_d1_f30_nloc100_M64_ol1_os2_pw16_paperpou"
  else
    mesh="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h2p5_d1_cube/volume_mesh_gbg.xdmf"
    case="cube_L200_H80_h2p5_d1_f30_nloc100_M64_ol1_os2_pw16_paperpou"
  fi

  export HELMHOLTZ_MESH_PATH="$mesh"

  run="results/structured_runs/$experiment/$case"
  npz="$run/data/preconditioner_data.npz"

  echo "=================================================="
  echo "[RUN] $case"
  echo "[MESH] $mesh"
  echo "[PARAMS] f=30 M=64 overlap=1 oversampling=2 fixed_nloc=100"
  echo "=================================================="

  if grep -q "\[solve\] finished" "$run/logs/online.log" 2>/dev/null; then
    echo "[SKIP] already finished: $case"
    if [ -f "$npz" ]; then
      echo "[CLEANUP] deleting existing NPZ for completed case: $npz"
      rm -f "$npz"
    fi
    continue
  fi

  start=$(date +%s)
  /usr/bin/time -p ./experiments/run_managed_case.sh "$experiment" "$case"
  end=$(date +%s)

  echo "[TOTAL_SECONDS] $((end-start))"

  if grep -q "\[solve\] finished" "$run/logs/online.log" && [ -f "$run/outputs/solution.npy" ]; then
    echo "[CLEANUP] solve finished; deleting NPZ: $npz"
    ls -lh "$npz" 2>/dev/null || true
    rm -f "$npz"
  else
    echo "[CLEANUP] solve not confirmed finished; keeping NPZ"
  fi

  echo "[DONE] $case"
done

echo "[DONE] cube f30 mesh study"
