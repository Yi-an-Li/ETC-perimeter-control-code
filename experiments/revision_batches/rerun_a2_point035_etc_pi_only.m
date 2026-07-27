function rerun_a2_point035_etc_pi_only
clc;
close all;

% Re-run ONLY ETC+PI under A2 point setting with max intensity 0.35:
% ATTACK_LOW=0, ATTACK_HIGH=0.35, nRuns=100

RUN_MODE = "Test";
SYSTEM_TRAN_MODE = "Trans";
DEMAND_MODE = "Static";
SENSOR_OBSERVER_MODE = "Close";
ENABLE_PLOTS_OVERRIDE = 0;
DBSTOP_ON_ERROR_OVERRIDE = 0;

CONTROLLER_MODE = "Static_ETC";
CONTROL_LAW_MODE = "PI";
ATTACK_MODE_OVERRIDE = "Cyber_Attack";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.35;

baseSeed = 2025;
nRuns = 100;

out_root = fullfile(pwd, "output");
if ~exist(out_root, "dir")
    mkdir(out_root);
end

[base_csv, base_dir] = ensure_baseline(out_root, ...
    {'*Static_ETC_PI_0.00_None_Close_Trans_Static','*Static_ETC_0.00_None_Close_Trans_Static'}, ...
    CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE, baseSeed);

fprintf('\n=== Rerun A2 point(max=0.35): ETC+PI only ===\n');
fprintf('[base] %s\n', base_csv);

push_cfg(CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, base_csv, ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);

t0 = tic;
scene_dir = run_main_to_output(nRuns, baseSeed, 0, true);
elapsed = toc(t0);

fprintf('[done] runs=%d, elapsed=%.1fs -> %s\n', nRuns, elapsed, scene_dir);

txt_path = fullfile(out_root, 'a2_point035_etc_pi_only.txt');
fid = fopen(txt_path, 'w');
fprintf(fid, "A2 point(max=0.35) ETC+PI only\n");
fprintf(fid, "scene_dir=%s\n", scene_dir);
fprintf(fid, "baseline_csv=%s\n", base_csv);
fprintf(fid, "elapsed_sec=%.6f\n", elapsed);
fclose(fid);
fprintf('[OK] Summary TXT: %s\n', txt_path);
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
