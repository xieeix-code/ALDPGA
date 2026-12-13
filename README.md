# ALDPGA

[English](README.md) | [简体中文](README_CN.md)

Official MATLAB implementation of **ALDPGA (Adam–Lévy Dynamic Plant Growth Algorithm)** accompanying the *Symmetry* article:

> Yuhang Xie, Wei Li, Bin Qin, and Shang Gao, "An Enhanced Plant Growth Algorithm with Adam Learning, Lévy Flight, and Dynamic Stage Control," *Symmetry*, vol. 18, no. 1, art. 64, 2026. DOI: [10.3390/sym18010064](https://doi.org/10.3390/sym18010064)

<img src="https://github.com/user-attachments/assets/e646f626-30ca-484c-81bf-534dd307e311" style="zoom:100%;" alt="ALDPGA Flow Diagram" />

## Overview

ALDPGA extends the Plant Growth Algorithm (PGA) with three coordinated mechanisms across its dual-region population structure:

- **Light region (Algorithm 1)**: dynamically switches via a sigmoid schedule from original PGA mitosis and auxin redistribution to Adam-inspired surrogate directional refinement with Metropolis probabilistic acceptance.
- **Shaded region (Algorithm 2)**: performs population-wide exploration using global-mean offset vectors, Adam-inspired moment updates, adaptive dimension-wise candidate selection, and greedy acceptance.
- **Cell elongation and segmented Lévy flight (Algorithm 3)**: uses a sigmoid probability schedule to transition between curvature-guided elongation and segmented Mantegna Lévy flights.

## Repository Layout (Stage 1)

```text
ALDPGA/
├── algorithms/
│   ├── ALDPGA.m               # Published core ALDPGA optimizer (exact numerical logic)
│   └── initialization.m       # Independent uniform box initialization
├── tests/
│   └── verify_aldpga.m        # Shared batch/interactive verification suite
├── setup.m                    # Adds algorithms/ to the MATLAB path
├── demo.m                     # Minimal standalone 10D shifted-sphere example
├── README.md                  # English documentation (homepage)
├── README_CN.md               # Chinese documentation
├── CITATION.cff               # Software and article citation metadata
├── LICENSE                    # MIT License (original code by Yuhang Xie)
├── THIRD_PARTY_NOTICES.md     # Provenance and third-party dependency notices
└── .gitignore                 # Ignores runtime outputs/, MAT/FIG files, and MEX binaries
```

## Requirements

- **MATLAB**: verified on MATLAB R2025b Update 5 (`25.2.0.3177638`, `PCWIN64`).
- **Statistics and Machine Learning Toolbox**: required by `random('Normal', ...)` inside the local `levy` helper (`algorithms/ALDPGA.m`, lines 506–507; original published commit `059b945`, lines 497–498).

### Verification Status

- **Interactive MATLAB R2025b Update 5 (`PCWIN64`)**: **PASS** (`tests/verify_aldpga.m` all assertions passed; `demo.m` completed in `0.0402 s` with `Fbest = 1.00000000004` and re-evaluation diff `0`; standalone `initialization.m` matched the historical KOA implementation bit-for-bit with identical RNG states on both scalar and row-vector bounds; commit `1e7e9bb` and commit `e43de23` produced bit-for-bit identical `Fbest`, `Xbest`, `CNVG`, and final RNG states under `rng(42, 'twister')`).
- **Batch mode (`matlab -batch`) on this Windows host**: timed out during MATLAB startup before entering `tests/verify_aldpga.m` (status: **not run** in batch mode).

## Quick Start

From the repository root in MATLAB:

```matlab
setup
demo
```

To run the verification suite (writes logs to `outputs/verify_aldpga_log.txt`, ignored by Git):

```matlab
run(fullfile('tests', 'verify_aldpga.m'))
```

### Minimal Verification Input Specification

Both `demo.m` and `tests/verify_aldpga.m` evaluate the shifted sphere objective $f(x) = 1 + \sum_{i=1}^{10} x_i^2$ with `rng(42, 'twister')`, population size `N = 30`, dimensionality `dim = 10`, iterations `T = 50`, and box bounds `[-5, 5]`.

## Function Interface

```matlab
[Fbest, Xbest, CNVG] = ALDPGA(N, T, lb, ub, dim, fobj)
```

| Parameter / Output | Description |
|---|---|
| `N` | Population size (positive integer) |
| `T` | Maximum number of iterations (positive integer) |
| `lb`, `ub` | Lower and upper bounds (scalar or `1 × dim` row vector) |
| `dim` | Problem dimensionality (positive integer) |
| `fobj` | Objective function handle accepting a `1 × dim` row vector and returning a scalar fitness value to minimize |
| `Fbest` | Best objective value found |
| `Xbest` | Best decision vector found (`1 × dim`) |
| `CNVG` | Best-so-far convergence curve across iterations (`1 × T`) |

Generated logs and temporary runtime files are written to `outputs/` (created locally and ignored by Git).

## Reproducibility Roadmap

- **Stage 1 (Current)**: Standalone core `ALDPGA.m` (preserving published numerical logic), independent `initialization.m`, `setup.m`, `demo.m`, verification script, bilingual documentation, citation metadata, and licensing.
- **Stage 2 (Planned)**: Modular benchmark reproducibility suite covering CEC2017, CEC2020, and CEC2022 main experiments, 9 baseline algorithms, statistical tests (Wilcoxon/Friedman and order-of-magnitude comparisons), 3 engineering design problems, and summary CSV tables.
- **Ablation study**: Currently held locally pending internal audit of variant mappings and result tables.

## Known Numerical Notes (Preserved Published Behavior)

Stage 1 intentionally preserves the exact executable numerical behavior of the published version (`059b945`) for faithful archival and reproducibility. Two edge-case behaviors are documented rather than altered in Stage 1:

1. **Zero-fitness denominator in curvature calculation**: `algorithms/ALDPGA.m` line 139 (`059b945` line 111) evaluates `mean(fitness_s)/Fbest + epsilon`. When `Fbest == 0`, the division precedes adding `epsilon` and produces `NaN`/`Inf` in `Curvaure` (confirmed `NaN` on 5/5 iterations with a constant-zero objective, while `Fbest`/`Xbest`/`CNVG` stay finite due to clamping and greedy selection).
2. **Reuse of variable `beta` before `levy`**: `beta` is initialized by dimension (`1.5`, `1.7`, or `1.9`), then reassigned to $\pm 1$ inside the light-region mitosis branch (line 236; `059b945` line 215) and the cell-elongation branch (line 408; `059b945` line 397). Because `levy(N, dim, beta)` passes 3 arguments (line 380; `059b945` line 368), the default `beta = 1.2` (`nargin < 3`) is not used; when `beta == -1` is passed, `gamma(0)` yields `sigma_u = NaN` and non-finite `Step` (observed in 20 of 26 `levy` calls during the minimal 50-iteration diagnostic run, while `CNVG` remained finite).

Any future numerical fixes will be released under a separate version and benchmarked against this archived baseline.

## Citation

Machine-readable metadata is provided in [CITATION.cff](CITATION.cff). To cite the published article:

```bibtex
@article{xie2026aldpga,
  author  = {Xie, Yuhang and Li, Wei and Qin, Bin and Gao, Shang},
  title   = {An Enhanced Plant Growth Algorithm with Adam Learning, L{\'e}vy Flight, and Dynamic Stage Control},
  journal = {Symmetry},
  volume  = {18},
  number  = {1},
  pages   = {64},
  year    = {2026},
  doi     = {10.3390/sym18010064},
  url     = {https://www.mdpi.com/2073-8994/18/1/64}
}
```

## License

Original software in this repository is licensed under the **MIT License** (`Copyright (c) 2025-2026 Yuhang Xie`); see [LICENSE](LICENSE). Third-party dependency and provenance boundaries are documented in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
