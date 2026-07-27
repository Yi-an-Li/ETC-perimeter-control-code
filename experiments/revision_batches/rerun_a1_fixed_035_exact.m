function rerun_a1_fixed_035_exact
clc;
close all;

% Rebuild A1 fixed-intensity (exact 0.35) point results.
% This script always runs fresh 1-run scenes for six methods:
% TTC+PI, ETC+PI, ETC+PI+Luenberger, TTC+ADP, ETC+ADP, ETC+ADP+Luenberger.
%
% Note:
% - attack intensity is fixed by ATTACK_LOW = ATTACK_HIGH = 0.35
% - plotting is disabled for speed and stability
% - baseline CSV is method-matched attack-free run

RUN_MODE = "Test";
SYSTEM_TRAN_MODE = "Trans";
DEMAND_MODE = "Static";
ENABLE_PLOTS_OVERRIDE = 0;
DBSTOP_ON_ERROR_OVERRIDE = 0;

baseSeed = 2025;
nRuns = 1;

ATTACK_MODE_OVERRIDE = "Information_Loss";
ATTACK_LOW = 0.35;
ATTACK_HIGH = 0.35;

cases = {
    struct("tag","ttc_pi_close",      "controller","TTC",        "law","PI",  "observer","Close", "base_patterns",{{'*TTC_PI_0.00_None_Close_Trans_Static','*TTC_0.00_None_Close_Trans_Static'}}), ...
    struct("tag","etc_pi_close",      "controller","Static_ETC", "law","PI",  "observer","Close", "base_patterns",{{'*Static_ETC_PI_0.00_None_Close_Trans_Static','*Static_ETC_0.00_None_Close_Trans_Static'}}), ...
    struct("tag","etc_pi_open",       "controller","Static_ETC", "law","PI",  "observer","Open",  "base_patterns",{{'*Static_ETC_PI_0.00_None_Open_Trans_Static','*Static_ETC_0.00_None_Open_Trans_Static'}}), ...
    struct("tag","ttc_adp_close",     "controller","TTC",        "law","ADP", "observer","Close", "base_patterns",{{'*TTC_ADP_0.00_None_Close_Trans_Static'}}), ...
    struct("tag","etc_adp_close",     "controller","Static_ETC", "law","ADP", "observer","Close", "base_patterns",{{'*Static_ETC_ADP_0.00_None_Close_Trans_Static'}}), ...
    struct("tag","etc_adp_open",      "controller","Static_ETC", "law","ADP", "observer","Open",  "base_patterns",{{'*Static_ETC_ADP_0.00_None_Open_Trans_Static'}})
};

suite = struct();
suite.generated_at = char(datetime("now"));
suite.attack_low = ATTACK_LOW;
suite.attack_high = ATTACK_HIGH;
suite.base_seed = baseSeed;
suite.n_runs = nRuns;

out_root = fullfile(pwd, "output");
if ~exist(out_root, "dir")
    mkdir(out_root);
end

fprintf('\n=== Rebuild A1 fixed point (exact 0.35) ===\n');
for i = 1:numel(cases)
    c = cases{i};
    fprintf('\n--- %s (%s+%s, %s) ---\n', c.tag, c.controller, c.law, c.observer);

    [base_csv, base_dir] = ensure_baseline(out_root, c.base_patterns, ...
        c.controller, c.law, c.observer, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
        ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE, baseSeed);
    fprintf('[base] %s\n', base_csv);

    push_cfg(c.controller, c.law, c.observer, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
        ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, base_csv, ...
        ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);

    t0 = tic;
    scene_dir = run_main_to_output(nRuns, baseSeed, 0, true);
    elapsed = toc(t0);
    fprintf('[done] %.1fs -> %s\n', elapsed, scene_dir);

    s = struct();
    s.scene_dir = char(scene_dir);
    s.baseline_dir = char(base_dir);
    s.baseline_csv = char(base_csv);
    s.elapsed_sec = elapsed;

    meta_path = fullfile(scene_dir, "1_meta.json");
    if isfile(meta_path)
        m = jsondecode(fileread(meta_path));
        s.attack_strength = safe_get(m, "attack_strength_col", NaN);
        s.converged = safe_get(m, "converged_flag", NaN);
        s.N_trig = safe_get(m, "N_trig", NaN);
        s.N_eff = safe_get(m, "N_eff", NaN);
        s.cost_tot_all = safe_get(m, "cost_tot_all", NaN);
        s.Ieff_all = safe_get(m, "Ieff_all", NaN);
        s.Iwaste_all = safe_get(m, "Iwaste_all", NaN);
        s.Rloss_all = safe_get(m, "Rloss_all", NaN);
    end
    suite.(c.tag) = s;
end

mat_path = fullfile(out_root, "a1_fixed_035_exact_suite.mat");
txt_path = fullfile(out_root, "a1_fixed_035_exact_suite.txt");
save(mat_path, "suite");

fid = fopen(txt_path, "w");
fprintf(fid, "A1 fixed-point exact 0.35 suite\n");
fprintf(fid, "Generated at: %s\n", suite.generated_at);
fprintf(fid, "attack_low=%.2f, attack_high=%.2f\n", suite.attack_low, suite.attack_high);
tags = fieldnames(suite);
for i = 1:numel(tags)
    tag = tags{i};
    if ~isstruct(suite.(tag))
        continue;
    end
    s = suite.(tag);
    fprintf(fid, "%s\n", tag);
    fprintf(fid, "  scene_dir=%s\n", s.scene_dir);
    fprintf(fid, "  baseline_csv=%s\n", s.baseline_csv);
    if isfield(s, "attack_strength")
        fprintf(fid, "  attack_strength=%.6f\n", s.attack_strength);
    end
    if isfield(s, "converged")
        fprintf(fid, "  converged=%.4f\n", s.converged);
    end
    if isfield(s, "N_trig")
        fprintf(fid, "  N_trig=%.4f\n", s.N_trig);
    end
    if isfield(s, "N_eff")
        fprintf(fid, "  N_eff=%.4f\n", s.N_eff);
    end
    if isfield(s, "cost_tot_all")
        fprintf(fid, "  cost_tot_all=%.6f\n", s.cost_tot_all);
    end
    if isfield(s, "Ieff_all")
        fprintf(fid, "  Ieff_all=%.6f\n", s.Ieff_all);
    end
    if isfield(s, "Iwaste_all")
        fprintf(fid, "  Iwaste_all=%.6f\n", s.Iwaste_all);
    end
    if isfield(s, "Rloss_all")
        fprintf(fid, "  Rloss_all=%.6f\n", s.Rloss_all);
    end
end
fclose(fid);

fprintf('\n[OK] Summary MAT: %s\n', mat_path);
fprintf('[OK] Summary TXT: %s\n', txt_path);
end

function v = safe_get(s, field, fallback)
if isfield(s, field) && ~isempty(s.(field))
    v = double(s.(field));
else
    v = fallback;
end
end

function [base_csv, base_dir] = ensure_baseline(out_root, patterns, ...
    CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE, baseSeed)

[base_dir, runs] = pick_best_scene(out_root, patterns);
if runs >= 1
    base_csv = fullfile(base_dir, "1.csv");
    if isfile(base_csv)
        return;
    end
end

push_cfg(CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    "None", 0.0, 0.0, "", ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);
base_dir = run_main_to_output(1, baseSeed, 0, true);
base_csv = fullfile(base_dir, "1.csv");
assert(isfile(base_csv), 'Missing baseline CSV: %s', base_csv);
end

function push_cfg(CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, BASELINE_CSV_OVERRIDE, ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE)

assignin('base', 'CONTROLLER_MODE', CONTROLLER_MODE);
assignin('base', 'CONTROL_LAW_MODE', CONTROL_LAW_MODE);
assignin('base', 'SENSOR_OBSERVER_MODE', SENSOR_OBSERVER_MODE);
assignin('base', 'RUN_MODE', RUN_MODE);
assignin('base', 'SYSTEM_TRAN_MODE', SYSTEM_TRAN_MODE);
assignin('base', 'DEMAND_MODE', DEMAND_MODE);
assignin('base', 'ATTACK_MODE_OVERRIDE', ATTACK_MODE_OVERRIDE);
assignin('base', 'ATTACK_LOW', double(ATTACK_LOW));
assignin('base', 'ATTACK_HIGH', double(ATTACK_HIGH));
assignin('base', 'BASELINE_CSV_OVERRIDE', BASELINE_CSV_OVERRIDE);
assignin('base', 'ENABLE_PLOTS_OVERRIDE', ENABLE_PLOTS_OVERRIDE);
assignin('base', 'DBSTOP_ON_ERROR_OVERRIDE', DBSTOP_ON_ERROR_OVERRIDE);
end

function [best_scene, best_runs] = pick_best_scene(out_root, patterns)
best_scene = "";
best_runs = -1;
best_time = -inf;
if exist(out_root, 'dir') ~= 7
    return;
end
for i = 1:numel(patterns)
    d = dir(fullfile(out_root, patterns{i}));
    for k = 1:numel(d)
        if ~d(k).isdir
            continue;
        end
        scene = fullfile(d(k).folder, d(k).name);
        [ok, runs] = get_run_count(scene);
        if ~ok
            continue;
        end
        if (runs > best_runs) || (runs == best_runs && d(k).datenum > best_time)
            best_runs = runs;
            best_scene = string(scene);
            best_time = d(k).datenum;
        end
    end
end
end

function [ok, runs] = get_run_count(scene_dir)
ok = false;
runs = 0;
sm = fullfile(scene_dir, 'summary', 'metrics_summary.csv');
if ~isfile(sm)
    return;
end
try
    T = readtable(sm);
    if ~ismember('run', T.Properties.VariableNames)
        return;
    end
    runs = sum(T.run > 0);
    ok = runs > 0;
catch
    ok = false;
    runs = 0;
end
end
