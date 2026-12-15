# ALDPGA

[English](README.md) | [简体中文](README_CN.md)

Official MATLAB implementation and reproducibility package for **ALDPGA (Adam–Lévy Dynamic Plant Growth Algorithm)** accompanying the *Symmetry* article:

> Yuhang Xie, Wei Li, Bin Qin, and Shang Gao, "An Enhanced Plant Growth Algorithm with Adam Learning, Lévy Flight, and Dynamic Stage Control," *Symmetry*, vol. 18, no. 1, art. 64, 2026. DOI: [10.3390/sym18010064](https://doi.org/10.3390/sym18010064)

## Overview

ALDPGA extends the Plant Growth Algorithm (PGA) with three coordinated mechanisms across its dual-region population structure:

- **Light region (Algorithm 1)**: dynamically switches via a sigmoid schedule from original PGA mitosis and auxin redistribution to Adam-inspired surrogate directional refinement with Metropolis probabilistic acceptance.
- **Shaded region (Algorithm 2)**: performs population-wide exploration using global-mean offset vectors, Adam-inspired moment updates, adaptive dimension-wise candidate selection, and greedy acceptance.
- **Cell elongation and segmented Lévy flight (Algorithm 3)**: uses a sigmoid probability schedule to transition between curvature-guided elongation and segmented Mantegna Lévy flights.

<table>
  <tr>
    <td align="center" valign="top" width="50%">
      <b>Dual-region cell growth mechanism</b>: illustrates light-region mitosis and offspring selection alongside shaded-region global exploration and candidate replacement.
      <br /><br />
      <img src="figure/cell2.png" width="100%" style="zoom:100%;" alt="cell2.png" />
    </td>
    <td align="center" valign="top" width="50%">
      <b>ALDPGA algorithm flowchart</b>: overall workflow covering light-region updates, shaded-region Adam-guided search, cell elongation / Lévy flight switching, and population updates.
      <br /><br />
      <img src="figure/Flow_Diagram.png" width="100%" style="zoom:100%;" alt="Flow_Diagram.png" />
    </td>
  </tr>
</table>

## Research Poster

<img src="ALDPGA.png" style="zoom:100%;" alt="ALDPGA.png" />

## Main Experimental Results

### Main Figures

<table>
  <tr>
    <td align="center" valign="top" width="50%">
      <b>CEC2017 (100-D) convergence curves</b> across 28 functions (F3–F30), comparing ALDPGA against 9 baseline optimizers.
      <br /><br />
      <img src="figure/cc2017_all30.png" width="380" style="zoom:100%;" alt="cc2017_all30.png" />
    </td>
    <td align="center" valign="top" width="50%">
      <b>CEC2017 (100-D) stability boxplots</b> across 30 independent runs on the same 28 functions (F3–F30).
      <br /><br />
      <img src="figure/stab2017_all30.png" width="380" style="zoom:100%;" alt="stab2017_all30.png" />
    </td>
  </tr>
</table>

---

### Main Table

**Table 5 — CEC2020 (100-D) benchmark comparison**: running results (`Mean` and `Std`) of 10 algorithms; ALDPGA ranks first on 9 of 10 functions.

<img src="figure/Table_05_p25.png" style="zoom:100%;" alt="Table_05_p25.png" />

## Repository Layout

Folders marked `(local only)` are ignored by `.gitignore` and are neither redistributed nor committed.

```text
ALDPGA/
├── README.md, README_CN.md, ALDPGA.png, CITATION.cff, LICENSE, THIRD_PARTY_NOTICES.md, .gitignore
├── figure/                                   # Published paper figures & tables
├── setup.m, demo.m
├── algorithms/
│   ├── ALDPGA.m, initialization.m            # Core optimizer & clean-room initialization
│   └── baselines/
│       ├── README.md                         # 9 baseline citations, sources, license status
│       ├── register_baselines.m              # Local external baseline registration
│       ├── validate_baselines.m              # Scalar & vector bound contract checker
│       └── external/                         # (local only) third-party baseline .m files
├── benchmarks/
│   ├── CEC_SETUP.md                          # Official P. N. Suganthan download & patch guide
│   ├── cec_input_manifest.csv                # SHA-256 manifest for 547 archived input_data TXTs
│   ├── cec_reference_values.csv              # 180 fixed-input numerical regression references
│   ├── cec_build_helper.m, cec_validate_helper.m
│   ├── CEC2017/                              # CEC17_D{10,30,50,100}.m, build_mex.m, validate_cec2017.m
│   ├── CEC2020/                              # CEC20_D{10,30,50,100}.m, build_mex.m, validate_cec2020.m
│   ├── CEC2022/                              # CEC22_D{10,20}.m, build_mex.m, validate_cec2022.m
│   └── engineering/                          # engineering_problems.m (8 problems), evaluate_engineering_constraints.m
├── experiments/
│   ├── comparison/                           # run_cec2017.m, run_cec2020.m, run_cec2022.m, run_cec_suite.m
│   ├── engineering/                          # run_engineering.m (defaults to paper problems [1, 3, 8])
│   └── statistics/
│       ├── wilcoxon_friedman/                # run_wilcoxon_friedman.m (pure CSV)
│       └── order_of_magnitude/               # run_order_of_magnitude.m (pure CSV ++/+/--/-)
├── analysis/                                 # plot_boxplot.m, plot_engineering_results.m, export_latex_table.m
├── results/summary/
│   ├── cec/                                  # 5 benchmark groups × 4 metrics (20 CSVs) + manifest.csv
│   ├── engineering/                          # 3 rebuilt paper tables + engineering_mean_ranks.csv
│   └── statistics/                           # Reference Wilcoxon/Friedman/order CSVs + data_corrections.md
├── tests/                                    # verify_aldpga.m, verify_stage2_stats.m, verify_engineering.m, verify_cec_and_baselines.m
└── outputs/                                  # (local only) logs, rerun CSVs, and temporary build files
```

## Requirements and Dependencies

- **MATLAB**: verified on **MATLAB R2025b Update 5** (`25.2.0.3177638`, Windows `PCWIN64`).
- **Statistics and Machine Learning Toolbox** (required):
  - `random('Normal', ...)` inside the local `levy` helper (`algorithms/ALDPGA.m` lines 506–507; original published `059b945` lines 497–498).
  - `signrank`, `tiedrank`, `friedman`, `multcompare` in `run_wilcoxon_friedman.m`, and `boxplot` in `analysis/plot_boxplot.m`.
- **Parallel Computing Toolbox** (optional): required only when passing `'UseParallel', true` to `run_engineering` or `run_cec2017`/`2020`/`2022`. Existing caller-owned pools are reused and never closed.
- **Deep Learning Toolbox** (optional): required only if running an unmodified external `RIME.m` that calls `normr()`.
- **Local third-party dependencies (not redistributed)**:
  - **9 baseline algorithms** (`PGA`, `GA`, `PSO`, `DE`, `GWO`, `VO`, `TOC`, `SAO`, `RIME`): see [algorithms/baselines/README.md](algorithms/baselines/README.md).
  - **CEC 2017/2020/2022 C++ sources & 547 `input_data/*.txt` files (53.59 MiB)**: see [benchmarks/CEC_SETUP.md](benchmarks/CEC_SETUP.md).

## Quick Start (Zero External Dependencies)

All commands below run in a clean clone directly from the repository root without installing external baselines or CEC data:

```matlab
% 1. Configure MATLAB paths
setup

% 2. Run minimal standalone ALDPGA example (10D shifted sphere, rng(42,'twister'))
demo

% 3. Run pure-CSV statistical analyses reproducing published tables
wf  = run_wilcoxon_friedman();
oom = run_order_of_magnitude('cec2017_100d');

% 4. Run ALDPGA standalone on the 3 paper engineering problems (quick smoke settings)
eng = run_engineering('NumRuns', 2, 'PopSize', 10, 'MaxIter', 10);

% 5. Run all four verification suites (logs written to outputs/)
run(fullfile('tests', 'verify_aldpga.m'))
run(fullfile('tests', 'verify_stage2_stats.m'))
run(fullfile('tests', 'verify_engineering.m'))
run(fullfile('tests', 'verify_cec_and_baselines.m'))
```

### Full CEC & Multi-Algorithm Comparison Setup

1. Follow [benchmarks/CEC_SETUP.md](benchmarks/CEC_SETUP.md) to place official `cec*_func.cpp` and `input_data/` under `benchmarks/CEC2017/`, `CEC2020/`, and `CEC2022/`, compile each year by explicit path (e.g., `run(fullfile('benchmarks', 'CEC2017', 'build_mex.m'))` — never invoke bare `build_mex`), and validate with `validate_cec2017()`, `validate_cec2020()`, and `validate_cec2022()`.
2. Follow [algorithms/baselines/README.md](algorithms/baselines/README.md) to place local baseline `.m` files in `algorithms/baselines/external/`, then run `register_baselines()` and `validate_baselines()`.
3. Execute paper-protocol runs (`PopSize = 30`, `MaxIter = 3000`, `NumRuns = 30`, `rng(m, 'twister')`):
   ```matlab
   res17 = run_cec2017('Dim', 100, 'Mode', 'comparison');
   res20 = run_cec2020('Dim', 100, 'Mode', 'comparison');
   res22 = run_cec2022('Dim', 20,  'Mode', 'comparison');
   resEng = run_engineering('Problems', [1, 3, 8], 'Algorithms', ...
       {'GWO','TOC','PSO','GA','DE','RIME','SAO','VO','PGA','ALDPGA'});
   ```

All runtime logs, exported LaTeX tables, and rerun CSVs are written under `outputs/` (ignored by Git). Note that `analysis/plot_boxplot.m` and `analysis/plot_engineering_results.m` require per-run fitness values or per-iteration convergence trajectories from full runs or local MAT workspaces rather than aggregated summary CSVs.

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

## Reproducibility Status and Verification Matrix

| Scope | Verification Type | Environment & Result |
|---|---|---|
| Core `ALDPGA` & `initialization` | Interactive unit test, KOA parity, commit `1e7e9bb` vs `e43de23` parity | **PASS** (Windows `PCWIN64`, MATLAB R2025b Update 5; batch mode timed out on startup and is marked not run) |
| CEC summary tables (5 groups, 20 CSVs, 3,600 values) | Recomputed from archived 30-run MAT workspaces + pure-CSV regression | **PASS** (`0` failures, `maxRel = 4.827e-15`; full 3,000-iteration re-run not repeated here) |
| Engineering tables (3 paper problems, 220 values) | Rebuilt from archived 30-run MAT workspaces + 900-run objective reverse check | **PASS** (220/220 3-decimal paper match; Spring DE CSV typo corrected & guarded; see [data_corrections.md](results/summary/statistics/data_corrections.md)) |
| Statistical tests (Wilcoxon, Holm/FDR, Friedman, post-hoc, order-of-magnitude) | Pure-CSV reproduction + MAT cross-check (`ALDPGA vs VO`) | **PASS** (`n = 29`, Friedman $p = 3.016 \times 10^{-25}$, exact table match) |
| CEC interfaces, 547-file manifest & 180 fixed-input references | SHA-256 audit, MEX reload, fixed-input regression, empty/missing/smoke checks | **PASS** on Windows `PCWIN64` with archived `mexw64`; **Linux/macOS not tested** |
| Ablation study | Variant/table audit | **Held locally** (not included in this release pending internal audit) |

## Known Numerical Notes and Data Corrections

1. **Preserved Stage 1 published `ALDPGA.m` edge cases** (kept verbatim from commit `059b945` for faithful archival):
   - **Zero-fitness denominator** (`algorithms/ALDPGA.m` line 139; `059b945` line 111): `mean(fitness_s)/Fbest + epsilon` divides before adding `epsilon`; on a constant-zero objective, `Curvaure` evaluates to `NaN` (5/5 iterations in diagnostic runs), while clamping and greedy selection keep `Fbest`/`Xbest`/`CNVG` finite.
   - **`beta` variable reuse before `levy`** (lines 236, 408, 380; `059b945` lines 215, 397, 368): mitosis/elongation reassigns `beta` to $\pm 1$; because `levy(N, dim, beta)` passes 3 arguments, `nargin < 3` is false and `beta = -1` triggers `gamma(0)` yielding `sigma_u = NaN` and non-finite `Step` (observed in 20/26 `levy` calls in the 50-iteration diagnostic run while `CNVG` stayed finite).
2. **Engineering benchmark notes**:
   - **Tension/compression spring**: archived runs match penalty $10^6$ on 300/300 runs (`paper_1e6`) vs 132/300 for historical $10^3$ (`legacy_1e3`). The typo in the archived intermediate DE mean CSV (`0.012765288` > worst `0.012665839791039494`) is corrected to `0.012665287736626733`; see [data_corrections.md](results/summary/statistics/data_corrections.md).
   - **Three-bar truss**: all 300 archived final solutions are feasible and match both `archive_1e101` ($10^{101}$) and `unified_1e6` ($10^6$). Both configurations are selectable. Expression order `sqrt(2)*x1^2` is preserved verbatim (rewriting as `sqrt(2)*x1*x1` introduces positive boundary residuals up to $4.441 \times 10^{-16}$ on 89/300 archived solutions, scaling to $1.972 \times 10^{70}$ under $10^{101}$).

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

Original code and documentation authored by Yuhang Xie in this repository are licensed under the **MIT License** (`Copyright (c) 2025-2026 Yuhang Xie`); see [LICENSE](LICENSE). Third-party software, benchmark, and toolbox boundaries are detailed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
