function scene_dir = run_a2_035_etc_adp_wetc_preview
clc;
close all;

% Targeted rerun:
% A2 (Cyber_Attack), max intensity 0.35, controller=Static_ETC, law=ADP
% Use W_best_etc.mat by temporarily swapping W_best_ttc.mat.

RUN_MODE = "Test";
SYSTEM_TRAN_MODE = "Trans";
DEMAND_MODE = "Static";
SENSOR_OBSERVER_MODE = "Close";
ENABLE_PLOTS_OVERRIDE = 0;
DBSTOP_ON_ERROR_OVERRIDE = 0;

CONTROLLER_MODE = "Static_ETC";
CONTROL_LAW_MODE = "ADP";
ATTACK_MODE_OVERRIDE = "Cyber_Attack";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.35;

baseSeed = 2025;
nRuns = 100;

repo_root = pwd;
out_root = fullfile(repo_root, "output");
if ~exist(out_root, "dir")
    mkdir(out_root);
end

% --- temporary weight swap ---
dst = fullfile(repo_root, "W_best_ttc.mat");
src = fullfile(repo_root, "W_best_etc.mat");
bak = fullfile(repo_root, "W_best_ttc.__bak_for_a2_035_etcadp__.mat");
assert(isfile(src), "Missing weight file: %s", src);
assert(isfile(dst), "Missing weight file: %s", dst);
if isfile(bak)
    delete(bak);
end
copyfile(dst, bak, 'f');
copyfile(src, dst, 'f');
weight_cleanup = onCleanup(@()restore_weight_file(dst, bak)); %#ok<NASGU>

[base_csv, base_dir] = ensure_baseline(out_root, ...
    {'*Static_ETC_ADP_0.00_None_Close_Trans_Static'}, ...
    CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE, baseSeed);

fprintf('\n=== Targeted rerun: A2 max=0.35 ETC+ADP (W_best_etc) ===\n');
fprintf('[base] %s\n', base_csv);

push_cfg(CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
    ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, base_csv, ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);

t0 = tic;
scene_dir = run_main_to_output(nRuns, baseSeed, 0, true);
elapsed = toc(t0);
fprintf('[done] runs=%d, elapsed=%.1fs -> %s\n', nRuns, elapsed, scene_dir);

txt_path = fullfile(out_root, "a2_035_etc_adp_wetc_preview.txt");
fid = fopen(txt_path, "w");
fprintf(fid, "A2 max=0.35 ETC+ADP rerun with W_best_etc\n");
fprintf(fid, "scene_dir=%s\n", scene_dir);
fprintf(fid, "baseline_dir=%s\n", base_dir);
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

function restore_weight_file(dst, bak)
if isfile(bak)
    movefile(bak, dst, 'f');
end
end
