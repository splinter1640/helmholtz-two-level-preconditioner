#!/bin/bash
set -euo pipefail

cd /scratch/sahakyan/Project_paper_correct

experiment="cube_f20_paperpou_fixed_nloc100_M64_oversampling_sweep_h2p5_2026_05_14"

export HELMHOLTZ_MESH_PATH="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h2p5_d1_cube/volume_mesh_gbg.xdmf"
export HELMHOLTZ_FREQUENCY_HZ=20
export HELMHOLTZ_RHO=1.10
export HELMHOLTZ_N_SUBDOMAINS=64
export HELMHOLTZ_OVERLAP_LAYERS=1
export HELMHOLTZ_PATCH_WORKERS=16

export HELMHOLTZ_NMODES_PER_PATCH=100

export HELMHOLTZ_LOCAL_EVP_BACKEND=arpack
export HELMHOLTZ_ARPACK_NEV_INITIAL=140
export HELMHOLTZ_ARPACK_NCV_MIN_EXTRA=80
export HELMHOLTZ_ARPACK_MAXITER=1000
export HELMHOLTZ_ARPACK_TOL=1e-8
export HELMHOLTZ_ARPACK_GROWTH=1.5
export HELMHOLTZ_ARPACK_MAX_NEV_FRAC=0.85

for os in 0 1 2 3; do
  export HELMHOLTZ_OVERSAMPLE_LAYERS="$os"

  case="cube_L200_H80_h2p5_d1_f20_nloc100_M64_ol1_os${os}_pw16_paperpou"
  case_dir="results/structured_runs/${experiment}/${case}"

  # Also skip if the os3 case already exists in the previous M-sweep experiment.
  previous_os3="results/structured_runs/cube_f20_paperpou_fixed_nloc100_M_sweep_h2p5_2026_05_14/cube_L200_H80_h2p5_d1_f20_nloc100_M64_ol1_os3_pw16_paperpou"

  if [ -f "$case_dir/outputs/solution.npy" ]; then
    echo "[SKIP] $case already finished in $experiment"
    continue
  fi

  if [ "$os" = "3" ] && [ -f "$previous_os3/outputs/solution.npy" ]; then
    echo "[SKIP] $case already finished in previous M-sweep:"
    echo "       $previous_os3"
    mkdir -p "$case_dir"
    {
      echo "[SKIPPED_EXISTING_RESULT]"
      echo "existing_result=$previous_os3"
    } > "$case_dir/batch_driver.log"
    continue
  fi

  mkdir -p "$case_dir"

  {
    echo "[RUN] $case"
    echo "[PARAMS] frequency=20 rho=1.10 M=64 overlap=1 oversampling=$os fixed_nloc=100"
    echo "[CASE_DIR] /scratch/sahakyan/Project_paper_correct/$case_dir"
    echo "=================================================="
  } | tee "$case_dir/batch_driver.log"

  /usr/bin/time -p ./experiments/run_managed_case.sh "$experiment" "$case" \
    > "$case_dir/batch_managed_stdout.log" \
    2> "$case_dir/batch_managed_time.txt"

  {
    echo "[DONE] $case"
    echo "[TIME]"
    cat "$case_dir/batch_managed_time.txt"
    echo
  } | tee -a "$case_dir/batch_driver.log"
done
