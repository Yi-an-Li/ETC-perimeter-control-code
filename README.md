# ETC Perimeter Control Under Cyber Risk

MATLAB code for two-region MFD perimeter-control experiments with
event-triggered control (ETC), time-triggered control (TTC), observer-based
state reconstruction, and ADP-based control policies under cyber-risk
scenarios.

This is the public, code-first release. Manuscript drafts, reviewer-response
material, build artifacts, logs, and local cache files are not required to run
the code and are intentionally excluded from this repository.

## Repository Layout

| Path | Purpose |
| --- | --- |
| `Main.m` | Main single-run experiment script. |
| `setup_project_paths.m` | Adds all project modules to the MATLAB path using the cloned repo location. |
| `ADP/` | Approximate dynamic programming and policy-iteration functions. |
| `ETC/` | Event-triggered controller and trigger-condition functions. |
| `TTC/` | Time-triggered controller baseline. |
| `MFD/` | Macroscopic fundamental diagram dynamics. |
| `Simulation/` | ODE integration, demand generation, and fixed-step simulation. |
| `CyberAttack/` | A1 information-loss and A2 cyber-state tampering models. |
| `Plot/` | Plotting and post-processing utilities. |
| `experiments/adp/` | ADP training, probing, smoke checks, and evaluation suites. |
| `experiments/revision_batches/` | Historical revision-batch experiment scripts. |
| `tools/analysis/` | Summary, table, and post-processing scripts. |
| `tools/validation/` | Smoke tests and validation helpers. |
| `tools/watchers/` | PowerShell orchestration/watch scripts for long local runs. |
| `W_best*.mat` | Small trained ADP weights used by example and evaluation runs. |

## Requirements

- MATLAB R2021b or newer is recommended.
- No external MATLAB packages are required for the core scripts currently in
  this repository.
- Generated logs and figures are written under `output/`, which is ignored by
  Git.

## Quick Start

From MATLAB, open the repository root and run:

```matlab
root = setup_project_paths();
rng(2025);
Main
```

The default `Main.m` configuration runs a TTC + ADP test under transformed,
static-demand dynamics with no attack. To run scripted batches, prefer the
newer entry points below.

## Reproducible Entry Points

```matlab
% Smoke check for ADP loading and finite-cost runs.
adp_smoke_check

% Train one disturbance-trained ADP policy.
train_adp_disturbed_clean(0.3, [], [], 'W_best_adp_disturbed.mat', 7)

% Probe disturbance-trained weights and ETC thresholds.
probe_adp_disturbed_common_weights
probe_adp_clean_nominal_theta
probe_adp_disturbed_etc_theta
probe_adp_disturbed_a2_theta

% Final paired TTC+ADP / ETC+ADP A1/A2 evaluation matrix.
run_adp_disturbed_final_suite(30, 2025, 'W_best_adp_disturbed_n020_convselect.mat', 0.0018)
```

Many older `run_*`, `rerun_*`, `regenerate_*`, and `update_*` scripts were
one-off experiment or figure-production utilities from the manuscript revision
process. Some still contain machine-specific assumptions and should be treated
as legacy helpers until migrated to `setup_project_paths()`.

## Git / Public Release Notes

- Keep source code, small required `.mat` weights, and lightweight documentation
  in Git.
- Keep `output/`, `log_*.csv`, `workspace.mat`, MATLAB preferences, LaTeX build
  products, manuscript review material, and compressed archives out of Git.
- Choose a license before public release. No license file is included yet.
