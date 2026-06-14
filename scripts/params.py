from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import Literal
import math

ROOT = Path(__file__).resolve().parents[1]

@dataclass(frozen=True)
class Params:
    sound_speed: float = 343.0
    frequency_hz: float = 1.0

    coefficient_mode: Literal["constant", "cell_tags", "functions"] = "constant"
    A_const: float = 1.0
    V_const: float = 1.0
    beta_const: float = 1.0
    A_by_cell_tag: dict[int, float] = field(default_factory=dict)
    V_by_cell_tag: dict[int, float] = field(default_factory=dict)
    beta_by_facet_tag: dict[int, float] = field(default_factory=dict)

    mesh_source: Literal["python_builder", "external_file"] = "external_file"
    python_mesh_kind: Literal["unit_cube_uniform", "unit_square_uniform"] = "unit_cube_uniform"
    unit_cube_nx: int = 12
    unit_cube_ny: int = 12
    unit_cube_nz: int = 12
    unit_square_nx: int = 32
    unit_square_ny: int = 32
    unit_cube_cell_type: Literal["tetrahedron", "hexahedron"] = "tetrahedron"
    unit_square_cell_type: Literal["triangle", "quadrilateral"] = "triangle"

    mesh_path: str = str(ROOT / "meshes" / "city" / "volume_mesh_gbg.xdmf")
    mesh_name: str = "mesh"
    facet_tag_name: str = "boundary_markers"
    cell_tag_name: str = "cell_tags"

    boundary_mode: Literal["impedance_only", "mixed"] = "mixed"
    impedance_facet_tags: tuple[int, ...] = (-2, -3, -4, -5, -6)
    dirichlet_facet_tags: tuple[int, ...] = tuple()
    neumann_facet_tags: tuple[int, ...] = tuple()
    use_anchor_point: bool = False
    anchor_dof_index: int = 0

    fe_family: Literal["Lagrange"] = "Lagrange"
    fe_degree: int = 1

    partitioner: Literal["structured", "metis"] = "metis"
    nx_sub: int = 2
    ny_sub: int = 2
    nz_sub: int = 2
    n_subdomains: int | None = 16
    metis_seed: int = 0
    overlap_layers: int = 1
    oversample_layers: int = 1

    pou_mode: Literal["structured_hats", "from_partition_data"] = "from_partition_data"

    rho: float = 0.5
    eps_type: str = "krylovschur"
    eps_tol: float = 1.0e-8
    eps_max_it: int = 500
    eps_initial_dim: int = 40
    eps_growth_factor: float = 1.6
    eps_max_dim: int = 400
    aug_shift: float = 1.0e-10
    aug_mult_shift: float = 1.0

    local_solver: Literal["lu", "gmres_ilu"] = "lu"
    coarse_solver: Literal["lu", "gmres_ilu"] = "lu"
    coarse_regularization_shift: float = 0.0
    outer_solver: Literal["gmres", "fgmres"] = "gmres"
    outer_rtol: float = 1.0e-6
    outer_atol: float = 0.0
    outer_max_it: int = 300
    outer_restart: int = 100
    outer_monitor: bool = True
    allow_dense_coarse_fallback: bool = False

    rhs_mode: Literal["gaussian_point_source", "point_source", "plane_wave_exact"] = "gaussian_point_source"
    source_amplitude_real: float = 1.0
    source_amplitude_imag: float = 0.0
    gaussian_source_sigma: float = 5.0
    source_location_mode: Literal["manual", "mesh_bounds"] = "mesh_bounds"
    source_x: float = 0.0
    source_y: float = 0.0
    source_z: float = 0.0
    source_z_weight_min: float = 0.9
    source_z_weight_max: float = 0.1
    plane_wave_direction_x: float = 1.0
    plane_wave_direction_y: float = 0.0
    plane_wave_direction_z: float = 0.0

    data_dir: str = str(ROOT / "data")
    output_dir: str = str(ROOT / "outputs")
    log_dir: str = str(ROOT / "logs")
    preconditioner_npz_path: str = str(ROOT / "data" / "preconditioner_data_exact_paper.npz")
    solution_npy_path: str = str(ROOT / "outputs" / "solution.npy")
    solution_xdmf_path: str = str(ROOT / "outputs" / "solution.xdmf")
    gmres_history_path: str = str(ROOT / "outputs" / "gmres_history.txt")

    write_solution: bool = True
    write_gmres_history: bool = True
    verbose: bool = True
    allow_replicated_offline_mode: bool = False

    def k(self) -> float:
        return float(2.0 * math.pi * self.frequency_hz / self.sound_speed)

PARAMS = Params()

# --- FINAL ENV OVERRIDES FOR MANAGED EXPERIMENT RUNS ---
import os as _os
from dataclasses import replace as _replace_env_final

def _env_bool(name: str, default: bool) -> bool:
    val = _os.environ.get(name)
    if val is None:
        return default
    return str(val).strip().lower() in ("1", "true", "yes", "on")

def _env_int(name: str, default: int) -> int:
    val = _os.environ.get(name)
    return default if val is None else int(val)

def _env_float(name: str, default: float) -> float:
    val = _os.environ.get(name)
    return default if val is None else float(val)

def _env_str(name: str, default: str) -> str:
    val = _os.environ.get(name)
    return default if val is None else str(val)

PARAMS = _replace_env_final(
    PARAMS,
    frequency_hz=_env_float("HELMHOLTZ_FREQUENCY_HZ", PARAMS.frequency_hz),
    rho=_env_float("HELMHOLTZ_RHO", PARAMS.rho),
    coarse_regularization_shift=_env_float("HELMHOLTZ_COARSE_REGULARIZATION_SHIFT", PARAMS.coarse_regularization_shift),
    n_subdomains=_env_int("HELMHOLTZ_N_SUBDOMAINS", PARAMS.n_subdomains) if PARAMS.n_subdomains is not None else _env_int("HELMHOLTZ_N_SUBDOMAINS", 16),
    overlap_layers=_env_int("HELMHOLTZ_OVERLAP_LAYERS", PARAMS.overlap_layers),
    oversample_layers=_env_int("HELMHOLTZ_OVERSAMPLE_LAYERS", PARAMS.oversample_layers),
    mesh_path=_env_str("HELMHOLTZ_MESH_PATH", PARAMS.mesh_path),
    source_location_mode=_env_str("HELMHOLTZ_SOURCE_LOCATION_MODE", PARAMS.source_location_mode),
    source_x=_env_float("HELMHOLTZ_SOURCE_X", PARAMS.source_x),
    source_y=_env_float("HELMHOLTZ_SOURCE_Y", PARAMS.source_y),
    source_z=_env_float("HELMHOLTZ_SOURCE_Z", PARAMS.source_z),
    preconditioner_npz_path=_env_str("HELMHOLTZ_PRECONDITIONER_NPZ", PARAMS.preconditioner_npz_path),
    solution_npy_path=_env_str("HELMHOLTZ_SOLUTION_NPY", PARAMS.solution_npy_path),
    solution_xdmf_path=_env_str("HELMHOLTZ_SOLUTION_XDMF", PARAMS.solution_xdmf_path),
    gmres_history_path=_env_str("HELMHOLTZ_GMRES_HISTORY", PARAMS.gmres_history_path),
    write_solution=_env_bool("HELMHOLTZ_WRITE_SOLUTION", PARAMS.write_solution),
    write_gmres_history=_env_bool("HELMHOLTZ_WRITE_GMRES_HISTORY", PARAMS.write_gmres_history),
    verbose=_env_bool("HELMHOLTZ_VERBOSE", PARAMS.verbose),
)
