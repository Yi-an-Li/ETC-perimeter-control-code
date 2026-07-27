function rerun_a2_point035_max_suite
clc;
close all;

% Re-run A2 point experiment with "maximum intensity 0.35"
% i.e., ATTACK_LOW=0, ATTACK_HIGH=0.35 for all four methods:
% TTC+PI, ETC+PI, TTC+ADP, ETC+ADP.

RUN_MODE = "Test";
SYSTEM_TRAN_MODE = "Trans";
DEMAND_MODE = "Static";
SENSOR_OBSERVER_MODE = "Close";
ENABLE_PLOTS_OVERRIDE = 0;
DBSTOP_ON_ERROR_OVERRIDE = 0;

ATTACK_MODE_OVERRIDE = "Cyber_Attack";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.35;

baseSeed = 2025;
nRuns = 100;

cases = {
    struct("tag","ttc_pi",  "controller","TTC",        "law","PI",  "base_patterns",{{'*TTC_PI_0.00_None_Close_Trans_Static','*TTC_0.00_None_Close_Trans_Static'}}), ...
    struct("tag","etc_pi",  "controller","Static_ETC", "law","PI",  "base_patterns",{{'*Static_ETC_PI_0.00_None_Close_Trans_Static','*Static_ETC_0.00_None_Close_Trans_Static'}}), ...
    struct("tag","ttc_adp", "controller","TTC",        "law","ADP", "base_patterns",{{'*TTC_ADP_0.00_None_Close_Trans_Static'}}), ...
    struct("tag","etc_adp", "controller","Static_ETC", "law","ADP", "base_patterns",{{'*Static_ETC_ADP_0.00_None_Close_Trans_Static'}})
};

suite = struct();
suite.generated_at = char(datetime("now"));
suite.n_runs = nRuns;
suite.base_seed = baseSeed;
suite.attack_mode = char(ATTACK_MODE_OVERRIDE);
suite.attack_low = ATTACK_LOW;
suite.attack_high = ATTACK_HIGH;

out_root = fullfile(pwd, "output");
if ~exist(out_root, "dir")
    mkdir(out_root);
end

fprintf('\n=== Rerun A2 point(max=0.35) suite ===\n');
for i = 1:numel(cases)
    c = cases{i};
    fprintf('\n--- %s (%s+%s) ---\n', c.tag, c.controller, c.law);

    % Only for A2 0.35 ETC+ADP: temporarily swap ADP weight so that
    % Main.m (which loads W_best_ttc.mat) actually uses W_best_etc.mat.
    weight_cleanup = [];
    if c.controller == "Static_ETC" && c.law == "ADP"
        fprintf('[weight] using W_best_etc.mat for ETC+ADP (A2 point 0.35 only)\n');
        weight_cleanup = swap_adp_weight_for_etc();
    end

    [base_csv, base_dir] = ensure_baseline(out_root, c.base_patterns, ...
        c.controller, c.law, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
        ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE, baseSeed);

    fprintf('[base] %s\n', base_csv);

    push_cfg(c.controller, c.law, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
        ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, base_csv, ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);

    t0 = tic;
    scene_dir = run_main_to_output(nRuns, baseSeed, 0, true);
    elapsed = toc(t0);
    fprintf('[done] runs=%d, elapsed=%.1fs -> %s\n', nRuns, elapsed, scene_dir);

    s = struct();
    s.scene_dir = char(scene_dir);
    s.baseline_dir = char(base_dir);
    s.baseline_csv = char(base_csv);
    s.elapsed_sec = elapsed;

    meta_path = fullfile(scene_dir, "1_meta.json");
    if isfile(meta_path)
        m = jsondecode(fileread(meta_path));
        s.attack_low = safe_get(m, "attack_low", NaN);
        s.attack_high = safe_get(m, "attack_high", NaN);
        s.attack_strength_1 = safe_get(m, "attack_strength_col", NaN);
    end

    sm_path = fullfile(scene_dir, "summary", "metrics_summary.csv");
    if isfile(sm_path)
        T = readtable(sm_path);
        keep = T.run > 0;
        T = T(keep, :);
        s.conv_rate = mean(double(T.converged >= 0.5), 'omitnan');
        s.n_trig_mean = mean(double(T.N_trig), 'omitnan');
        s.n_eff_mean = mean(double(T.N_eff), 'omitnan');
    end

    suite.(c.tag) = s;

    % Restore W_best_ttc.mat immediately after this case.
    clear weight_cleanup
end

mat_path = fullfile(out_root, "a2_point035_max_rerun_suite.mat");
txt_path = fullfile(out_root, "a2_point035_max_rerun_suite.txt");
save(mat_path, "suite");

fid = fopen(txt_path, "w");
fprintf(fid, "A2 point(max=0.35) rerun suite\n");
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
    if isfield(s, "attack_low")
        fprintf(fid, "  attack_low=%.6f\n", s.attack_low);
    end
    if isfield(s, "attack_high")
        fprintf(fid, "  attack_high=%.6f\n", s.attack_high);
    end
    if isfield(s, "attack_strength_1")
        fprintf(fid, "  attack_strength(run1)=%.6f\n", s.attack_strength_1);
    end
    if isfield(s, "conv_rate")
        fprintf(fid, "  conv_rate=%.6f\n", s.conv_rate);
    end
    if isfield(s, "n_trig_mean")
        fprintf(fid, "  n_trig_mean=%.6f\n", s.n_trig_mean);
    end
    if isfield(s, "n_eff_mean")
        fprintf(fid, "  n_eff_mean=%.6f\n", s.n_eff_mean);
    end
end
fclose(fid);

fprintf('\n[OK] Suite MAT: %s\n', mat_path);
fprintf('[OK] Suite TXT: %s\n', txt_path);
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

function cleanup_obj = swap_adp_weight_for_etc()
repo_root = pwd;
dst = fullfile(repo_root, "W_best_ttc.mat");
src = fullfile(repo_root, "W_best_etc.mat");
bak = fullfile(repo_root, "W_best_ttc.__bak_for_etc035__.mat");

assert(isfile(src), "Missing ETC ADP weight file: %s", src);
assert(isfile(dst), "Missing TTC ADP weight file: %s", dst);

if isfile(bak)
    delete(bak);
end
copyfile(dst, bak, 'f');
copyfile(src, dst, 'f');

cleanup_obj = onCleanup(@()restore_weight_file(dst, bak));
end

function restore_weight_file(dst, bak)
if isfile(bak)
    movefile(bak, dst, 'f');
end
end
