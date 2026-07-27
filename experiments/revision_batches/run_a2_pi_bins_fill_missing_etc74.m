function run_a2_pi_bins_fill_missing_etc74
clc;
close all;

% Fill missing A2 PI data under current ETC7.4/output only.
% Existing complete (>=100 runs) bins are reused.

RUN_MODE = "Test";
SYSTEM_TRAN_MODE = "Trans";
DEMAND_MODE = "Static";
SENSOR_OBSERVER_MODE = "Close";
ENABLE_PLOTS_OVERRIDE = 0;
DBSTOP_ON_ERROR_OVERRIDE = 0;
ATTACK_MODE_OVERRIDE = "Cyber_Attack";

baseSeed = 2025;
nRuns = 100;
nRunsPoint = 100;  % fixed-intensity 0.35 scenes for Figure 8

bins = [
    0.0 0.1;
    0.1 0.2;
    0.2 0.3;
    0.3 0.4;
    0.4 0.5;
    0.5 0.6
];

out_root = fullfile(pwd, "output");
if ~exist(out_root, "dir")
    mkdir(out_root);
end

suite = struct();
suite.generated_at = char(datetime("now"));
suite.base_seed = baseSeed;
suite.n_runs = nRuns;
suite.n_runs_point = nRunsPoint;
suite.bins = bins;
suite.output_root = char(out_root);

fprintf('\n=== A2 PI fill-missing suite (ETC7.4 local output) ===\n');

% ---------------- TTC+PI (Close) ----------------
fprintf('\n--- TTC+PI (Close) ---\n');
CONTROLLER_MODE = "TTC";
CONTROL_LAW_MODE = "PI";
[base_csv_ttc, base_dir_ttc] = ensure_baseline(out_root, ...
    {'*TTC_PI_0.00_None_Close_Trans_Static', '*TTC_PI_0.0_None_Close_Trans_Static', '*TTC_0.00_None_Close_Trans_Static', '*TTC_0.0_None_Close_Trans_Static'}, ...
    CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE, baseSeed);

suite.ttc_pi = struct();
suite.ttc_pi.baseline_dir = char(base_dir_ttc);
suite.ttc_pi.baseline_csv = char(base_csv_ttc);
suite.ttc_pi.bin_dirs = strings(size(bins,1),1);
suite.ttc_pi.bin_runs = zeros(size(bins,1),1);

for i = 1:size(bins,1)
    hi = sprintf('0.%d0', i);
    hs = sprintf('0.%d', i);
    pats = { ...
        ['*TTC_PI_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_PI_', hs, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_', hs, '_Cyber_Attack_Close_Trans_Static'] ...
    };
    [scene, runs] = pick_best_scene(out_root, pats);
    if runs >= nRuns
        fprintf('[reuse] TTC+PI bin %s already has %d runs: %s\n', hi, runs, scene);
        suite.ttc_pi.bin_dirs(i) = string(scene);
        suite.ttc_pi.bin_runs(i) = runs;
        continue;
    end
    ATTACK_LOW = bins(i,1);
    ATTACK_HIGH = bins(i,2);
    push_cfg(CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
        ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, base_csv_ttc, ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);
    fprintf('[run ] TTC+PI bin [%0.1f, %0.1f], n=%d ...\n', ATTACK_LOW, ATTACK_HIGH, nRuns);
    t_bin = tic;
    scene_new = run_main_to_output(nRuns, baseSeed, 0, true);
    sec = toc(t_bin);
    [~, runs_new] = get_run_count(scene_new);
    fprintf('[done] TTC+PI bin [%0.1f, %0.1f] -> runs=%d, elapsed=%.1fs\n', ATTACK_LOW, ATTACK_HIGH, runs_new, sec);
    suite.ttc_pi.bin_dirs(i) = string(scene_new);
    suite.ttc_pi.bin_runs(i) = runs_new;
end

% Fixed 0.35 scene for Figure 8
[scene_ttc_035, runs_ttc_035] = pick_best_scene(out_root, {'*TTC_PI_0.35_Cyber_Attack_Close_Trans_Static', '*TTC_0.35_Cyber_Attack_Close_Trans_Static'});
if runs_ttc_035 < nRunsPoint
    push_cfg(CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
        ATTACK_MODE_OVERRIDE, 0.35, 0.35, base_csv_ttc, ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);
    fprintf('[run ] TTC+PI fixed 0.35, n=%d ...\n', nRunsPoint);
    t_pt = tic;
    scene_ttc_035 = run_main_to_output(nRunsPoint, baseSeed, 0, true);
    sec = toc(t_pt);
    [~, runs_ttc_035] = get_run_count(scene_ttc_035);
    fprintf('[done] TTC+PI fixed 0.35 -> runs=%d, elapsed=%.1fs\n', runs_ttc_035, sec);
else
    fprintf('[reuse] TTC+PI fixed 0.35 already has %d runs: %s\n', runs_ttc_035, scene_ttc_035);
end
suite.ttc_pi.point_035_dir = string(scene_ttc_035);
suite.ttc_pi.point_035_runs = runs_ttc_035;

% ---------------- ETC+PI (Close) ----------------
fprintf('\n--- ETC+PI (Close) ---\n');
CONTROLLER_MODE = "Static_ETC";
CONTROL_LAW_MODE = "PI";
[base_csv_etc, base_dir_etc] = ensure_baseline(out_root, ...
    {'*Static_ETC_PI_0.00_None_Close_Trans_Static', '*Static_ETC_PI_0.0_None_Close_Trans_Static', '*Static_ETC_0.00_None_Close_Trans_Static', '*Static_ETC_0.0_None_Close_Trans_Static'}, ...
    CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE, baseSeed);

suite.etc_pi = struct();
suite.etc_pi.baseline_dir = char(base_dir_etc);
suite.etc_pi.baseline_csv = char(base_csv_etc);
suite.etc_pi.bin_dirs = strings(size(bins,1),1);
suite.etc_pi.bin_runs = zeros(size(bins,1),1);

for i = 1:size(bins,1)
    hi = sprintf('0.%d0', i);
    hs = sprintf('0.%d', i);
    pats = { ...
        ['*Static_ETC_PI_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_PI_', hs, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_', hs, '_Cyber_Attack_Close_Trans_Static'] ...
    };
    [scene, runs] = pick_best_scene(out_root, pats);
    if runs >= nRuns
        fprintf('[reuse] ETC+PI bin %s already has %d runs: %s\n', hi, runs, scene);
        suite.etc_pi.bin_dirs(i) = string(scene);
        suite.etc_pi.bin_runs(i) = runs;
        continue;
    end
    ATTACK_LOW = bins(i,1);
    ATTACK_HIGH = bins(i,2);
    push_cfg(CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
        ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, base_csv_etc, ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);
    fprintf('[run ] ETC+PI bin [%0.1f, %0.1f], n=%d ...\n', ATTACK_LOW, ATTACK_HIGH, nRuns);
    t_bin = tic;
    scene_new = run_main_to_output(nRuns, baseSeed, 0, true);
    sec = toc(t_bin);
    [~, runs_new] = get_run_count(scene_new);
    fprintf('[done] ETC+PI bin [%0.1f, %0.1f] -> runs=%d, elapsed=%.1fs\n', ATTACK_LOW, ATTACK_HIGH, runs_new, sec);
    suite.etc_pi.bin_dirs(i) = string(scene_new);
    suite.etc_pi.bin_runs(i) = runs_new;
end

% Fixed 0.35 scene for Figure 8
[scene_etc_035, runs_etc_035] = pick_best_scene(out_root, {'*Static_ETC_PI_0.35_Cyber_Attack_Close_Trans_Static', '*Static_ETC_0.35_Cyber_Attack_Close_Trans_Static'});
if runs_etc_035 < nRunsPoint
    push_cfg(CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
        ATTACK_MODE_OVERRIDE, 0.35, 0.35, base_csv_etc, ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);
    fprintf('[run ] ETC+PI fixed 0.35, n=%d ...\n', nRunsPoint);
    t_pt = tic;
    scene_etc_035 = run_main_to_output(nRunsPoint, baseSeed, 0, true);
    sec = toc(t_pt);
    [~, runs_etc_035] = get_run_count(scene_etc_035);
    fprintf('[done] ETC+PI fixed 0.35 -> runs=%d, elapsed=%.1fs\n', runs_etc_035, sec);
else
    fprintf('[reuse] ETC+PI fixed 0.35 already has %d runs: %s\n', runs_etc_035, scene_etc_035);
end
suite.etc_pi.point_035_dir = string(scene_etc_035);
suite.etc_pi.point_035_runs = runs_etc_035;

mat_path = fullfile(out_root, "a2_pi_bins_fill_missing_etc74.mat");
txt_path = fullfile(out_root, "a2_pi_bins_fill_missing_etc74.txt");
save(mat_path, "suite");

fid = fopen(txt_path, "w");
fprintf(fid, "A2 PI fill-missing suite (ETC7.4 local output)\n");
fprintf(fid, "Generated at: %s\n", suite.generated_at);
fprintf(fid, "TTC+PI baseline: %s\n", suite.ttc_pi.baseline_csv);
for i = 1:size(bins,1)
    fprintf(fid, "TTC+PI bin [%0.1f,%0.1f] runs=%d : %s\n", bins(i,1), bins(i,2), suite.ttc_pi.bin_runs(i), suite.ttc_pi.bin_dirs(i));
end
fprintf(fid, "TTC+PI fixed 0.35 runs=%d : %s\n", suite.ttc_pi.point_035_runs, suite.ttc_pi.point_035_dir);
fprintf(fid, "ETC+PI baseline: %s\n", suite.etc_pi.baseline_csv);
for i = 1:size(bins,1)
    fprintf(fid, "ETC+PI bin [%0.1f,%0.1f] runs=%d : %s\n", bins(i,1), bins(i,2), suite.etc_pi.bin_runs(i), suite.etc_pi.bin_dirs(i));
end
fprintf(fid, "ETC+PI fixed 0.35 runs=%d : %s\n", suite.etc_pi.point_035_runs, suite.etc_pi.point_035_dir);
fclose(fid);

fprintf('\n[OK] Suite MAT: %s\n', mat_path);
fprintf('[OK] Suite TXT: %s\n', txt_path);
end

function [base_csv, base_dir] = ensure_baseline(out_root, patterns, ...
    CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE, baseSeed)

[base_dir, runs] = pick_best_scene(out_root, patterns);
if runs >= 1
    base_csv = fullfile(base_dir, "1.csv");
    if isfile(base_csv)
        fprintf('[reuse] baseline: %s\n', base_dir);
        return;
    end
end

push_cfg(CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    "None", 0.0, 0.0, "", ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);
fprintf('[run ] baseline (no attack)...\n');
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
