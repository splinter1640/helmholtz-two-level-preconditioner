#!/bin/bash
set -euo pipefail

cd /scratch/sahakyan/Project_paper_correct

experiment="cube_plain_unpreconditioned_gmres_2026_06_11"
root="results/structured_runs/$experiment"
summary="$root/summary.csv"

mkdir -p "$root"

if [ ! -f "$summary" ]; then
  echo "frequency_hz,h,N,iterations,info,true_relative_residual,wall_seconds,mesh_path,case_dir" > "$summary"
fi

# Start conservative. Add 4 3 2p5 later if the coarse cases finish.
FREQS=(5 10 20 30)
HS=(2p5)

export BASELINE_GMRES_RTOL=1e-6
export BASELINE_GMRES_ATOL=0.0
export BASELINE_GMRES_RESTART=100
export BASELINE_GMRES_MAXIT=300
export BASELINE_WRITE_XDMF=1

for f in "${FREQS[@]}"; do
  for htag in "${HS[@]}"; do
    case "$htag" in
      5)   hval="5.0"; mesh="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h5_d1_cube/volume_mesh_gbg.xdmf" ;;
      4)   hval="4.0"; mesh="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h4_d1_cube/volume_mesh_gbg.xdmf" ;;
      3)   hval="3.0"; mesh="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h3_d1_cube/volume_mesh_gbg.xdmf" ;;
      2p5) hval="2.5"; mesh="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h2p5_d1_cube/volume_mesh_gbg.xdmf" ;;
      2)   hval="2.0"; mesh="meshes/cube/cube_2026_05_08_volume_family/L200_H80_h2_d1_cube/volume_mesh_gbg.xdmf" ;;
      *) echo "[ERROR] unknown htag=$htag"; exit 1 ;;
    esac

    case_name="cube_L200_H80_h${htag}_d1_f${f}_plain_gmres"
    case_dir="$root/$case_name"
    mkdir -p "$case_dir/logs" "$case_dir/outputs"

    echo "=================================================="
    echo "[RUN] plain GMRES: f=${f} Hz, h=${hval}"
    echo "[CASE_DIR] $case_dir"
    echo "=================================================="

    export HELMHOLTZ_MESH_PATH="$mesh"
    export HELMHOLTZ_FREQUENCY_HZ="$f"
    export HELMHOLTZ_COEFFICIENT_MODE="constant"
    export HELMHOLTZ_RHS_MODE="gaussian_point_source"

    /usr/bin/time -p python scripts/run_plain_gmres_box.py \
      "$case_dir" "$summary" "$f" "$hval" "$mesh" \
      2>&1 | tee "$case_dir/logs/plain_gmres.log"

    echo "[DONE] f=${f}, h=${hval}"
  done
done

echo "=================================================="
echo "[ALL DONE]"
echo "summary: $summary"
echo "=================================================="
