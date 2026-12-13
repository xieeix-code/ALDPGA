# Baseline Algorithms (Local External Configuration)

This repository does **not** redistribute third-party baseline implementations whose upstream redistribution licenses have not been cleared. Place locally obtained baseline `.m` files inside `algorithms/baselines/external/` (ignored by Git via `.gitignore`) and verify them before running comparison experiments.

## Expected Function Contract

Every baseline algorithm must expose the same MATLAB function signature as `ALDPGA`:

```matlab
[BestFit, BestPos, ConvCurve] = Alg(N, T, lb, ub, dim, fobj)
```

| Argument / Return | Requirement |
|---|---|
| `N`, `T`, `dim` | Positive integer scalars (population size, maximum iterations, dimension) |
| `lb`, `ub` | Lower and upper bounds: must accept **both** scalar bounds and `1 × dim` row-vector bounds |
| `fobj` | Objective function handle accepting a `1 × dim` row vector and returning a scalar fitness value to minimize |
| `BestFit` | Finite scalar best objective value found |
| `BestPos` | Finite `1 × dim` row vector satisfying `lb <= BestPos <= ub` |
| `ConvCurve` | Finite `1 × T` convergence history vector |

## Baseline Provenance and Audit Registry

Paper citations and code sources are tracked separately. Removing promotional banners from redistributed copies does not replace upstream license verification.

| Algorithm | Paper Reference & DOI | Upstream Code Source | Redistribution Status | Known Local Implementation Notes |
|---|---|---|---|---|
| `PGA` | Bohat et al., Plant Growth Algorithm (cited in *Symmetry* 2026, 18(1), 64) | Pending upstream URL verification | Not redistributed (no license header in local archive) | Accepts scalar and `1 × dim` row bounds |
| `GA` | Holland (1975); Zhang et al. (2025) | Standard GA implementation; local archive provenance unverified | Not redistributed (no license header) | Archived CEC copy fails on vector bounds; archived engineering copy fails on scalar bounds — unify before running both suites |
| `PSO` | Kennedy & Eberhart (1995); Radwan et al. (2025) | Standard PSO implementation; local archive provenance unverified | Not redistributed (no license header) | Archived CEC2017 copy declares `PSO2` instead of `PSO`; CEC vs engineering copies diverge on scalar vs vector `Vmax` |
| `DE` | Storn & Price (1997); Yang et al. (2025) | Standard DE implementation; local archive provenance unverified | Not redistributed (no license header) | Accepts scalar and `1 × dim` row bounds |
| `GWO` | S. Mirjalili, S. M. Mirjalili, A. Lewis, *Adv. Eng. Softw.*, 2014, DOI: [10.1016/j.advengsoft.2013.12.007](https://doi.org/10.1016/j.advengsoft.2013.12.007) | Official author distribution (`alimirjalili.com` / MATLAB File Exchange) | Not redistributed (no explicit license header in local copy) | Prefer the intact author-attributed version; archived CEC2017 copy contained third-party ad comments; engineering copy stripped author header |
| `VO` | Hussien et al. (2021/2024), Vulture Optimization | Pending upstream URL verification | Not redistributed (no license header) | Accepts scalar and `1 × dim` row bounds |
| `TOC` | M. Braik et al., *Artif. Intell. Rev.*, 2025, 58:123, DOI: [10.1007/s10462-025-11118-9](https://doi.org/10.1007/s10462-025-11118-9) | Official author release (MATLAB File Exchange / journal supplement) | Not redistributed (no explicit license header in local copy) | Accepts scalar and `1 × dim` row bounds |
| `SAO` | L. Deng, S. Liu, *Expert Syst. Appl.*, 2023, DOI: [10.1016/j.eswa.2023.120069](https://doi.org/10.1016/j.eswa.2023.120069) | Official author release (MATLAB File Exchange / GitHub) | Not redistributed (no explicit license header in local copy) | Archived local copy contained third-party ad comments at lines 1–3 and 163–165; `Na = N/2` requires even `N` |
| `RIME` | H. Su et al., *Neurocomputing*, 2023, DOI: [10.1016/j.neucom.2023.02.010](https://doi.org/10.1016/j.neucom.2023.02.010) | Official author release (`aliasgharheidari.com` / GitHub) | Not redistributed (header stripped in local copy) | Calls `normr(Rime_rates)` (requires Deep Learning Toolbox unless replaced with `Rime_rates / norm(Rime_rates)`) |

## Registration and Validation Workflow

1. Place obtained baseline `.m` files into `algorithms/baselines/external/` (never commit this folder).
2. Register and inspect resolved paths:
   ```matlab
   reg = register_baselines();
   ```
3. Validate interface compatibility (scalar + vector bounds, output shapes, finiteness, and known pitfalls):
   ```matlab
   val = validate_baselines();
   ```

## Execution Modes

- **`standalone`**: Runs `ALDPGA` only. Requires no external baseline files.
- **`comparison`**: Runs `ALDPGA` plus the explicitly requested baselines. Missing or incompatible baselines cause an explicit error rather than silent omission. A run is labeled a full paper comparison only when `ALDPGA` and all 9 baselines are present and configured with `N = 30`, `T = 3000`, and `30` runs.
