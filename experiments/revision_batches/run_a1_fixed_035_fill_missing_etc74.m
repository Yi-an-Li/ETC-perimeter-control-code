function run_a1_fixed_035_fill_missing_etc74
clc;
close all;

% Fill missing A1 fixed-intensity(0.35) scenes under current ETC7.4/output.
% Only missing scenes are executed; existing scenes are reused.

RUN_MODE = "Test";
SYSTEM_TRAN_MODE = "Trans";
DEMAND_MODE = "Static";
ENABLE_PLOTS_OVERRIDE = 0;
DBSTOP_ON_ERROR_OVERRIDE = 0;
ATTACK_MODE_OVERRIDE = "Information_Loss";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.35;
baseSeed = 2025;
nRuns = 1;

out_root = fullfile(pwd, "output");
if ~exist(out_root, "dir")
    mkdir(out_root);
end

suite = struct();
suite.generated_at = char(datetime("now"));
suite.base_seed = baseSeed;
suite.n_runs = nRuns;
suite.attack_mode = char(ATTACK_MODE_OVERRIDE);
suite.attack_high = ATTACK_HIGH;

cases = {
    struct( ...
        "tag", "ttc_pi_close", ...
        "controller", "TTC", ...
        "law", "PI", ...
        "observer", "Close", ...
        "scene_patterns", {{'*TTC_PI_0.35_Information_Loss_Close_Trans_Static', '*TTC_0.35_Information_Loss_Close_Trans_Static'}}, ...
        "base_patterns",  {{'*TTC_PI_0.00_None_Close_Trans_Static', '*TTC_PI_0.0_None_Close_Trans_Static', '*TTC_0.00_None_Close_Trans_Static', '*TTC_0.0_None_Close_Trans_Static'}} ...
    ), ...
    struct( ...
        "tag", "etc_pi_close", ...
        "controller", "Static_ETC", ...
        "law", "PI", ...
        "observer", "Close", ...
        "scene_patterns", {{'*Static_ETC_PI_0.35_Information_Loss_Close_Trans_Static', '*Static_ETC_0.35_Information_Loss_Close_Trans_Static'}}, ...
        "base_patterns",  {{'*Static_ETC_PI_0.00_None_Close_Trans_Static', '*Static_ETC_PI_0.0_None_Close_Trans_Static', '*Static_ETC_0.00_None_Close_Trans_Static', '*Static_ETC_0.0_None_Close_Trans_Static'}} ...
    ), ...
    struct( ...
        "tag", "etc_pi_open", ...
        "controller", "Static_ETC", ...
        "law", "PI", ...
        "observer", "Open", ...
        "scene_patterns", {{'*Static_ETC_PI_0.35_Information_Loss_Open_Trans_Static', '*Static_ETC_0.35_Information_Loss_Open_Trans_Static'}}, ...
        "base_patterns",  {{'*Static_ETC_PI_0.00_None_Open_Trans_Static', '*Static_ETC_PI_0.0_None_Open_Trans_Static', '*Static_ETC_0.00_None_Open_Trans_Static', '*Static_ETC_0.0_None_Open_Trans_Static'}} ...
    ), ...
    struct( ...
        "tag", "etc_adp_close", ...
        "controller", "Static_ETC", ...
        "law", "ADP", ...
        "observer", "Close", ...
        "scene_patterns", {{'*Static_ETC_ADP_0.35_Information_Loss_Close_Trans_Static', '*Static_ETC_0.35_Information_Loss_Close_Trans_Static'}}, ...
        "base_patterns",  {{'*Static_ETC_ADP_0.00_None_Close_Trans_Static', '*Static_ETC_ADP_0.0_None_Close_Trans_Static', '*Static_ETC_0.00_None_Close_Trans_Static', '*Static_ETC_0.0_None_Close_Trans_Static'}} ...
    ), ...
    struct( ...
        "tag", "etc_adp_open", ...
        "controller", "Static_ETC", ...
        "law", "ADP", ...
        "observer", "Open", ...
        "scene_patterns", {{'*Static_ETC_ADP_0.35_Information_Loss_Open_Trans_Static', '*Static_ETC_0.35_Information_Loss_Open_Trans_Static'}}, ...
        "base_patterns",  {{'*Static_ETC_ADP_0.00_None_Open_Trans_Static', '*Static_ETC_ADP_0.0_None_Open_Trans_Static', '*Static_ETC_0.00_None_Open_Trans_Static', '*Static_ETC_0.0_None_Open_Trans_Static'}} ...
    )
};

fprintf('\n=== A1 fixed-0.35 fill-missing suite (ETC7.4 local output) ===\n');

for i = 1:numel(cases)
    c = cases{i};
    fprintf('\n--- %s (%s+%s, %s) ---\n', c.tag, c.controller, c.law, c.observer);

    [scene_dir, runs] = pick_best_scene(out_root, c.scene_patterns);
    if runs >= nRuns
        fprintf('[reuse] scene already exists (runs=%d): %s\n', runs, scene_dir);
        suite.(c.tag) = struct("scene_dir", char(scene_dir), "runs", runs, "baseline_csv", "");
        continue;
    end

    [base_csv, base_dir] = ensure_baseline(out_root, c.base_patterns, ...
        c.controller, c.law, c.observer, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
        ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE, baseSeed);

    push_cfg(c.controller, c.law, c.observer, RUN_MODE, SYSTEM_TRAN_MODE, DEMAND_MODE, ...
        ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, base_csv, ENABLE_PLOTS_OVERRIDE, DBSTOP_ON_ERROR_OVERRIDE);

    fprintf('[run ] A1 fixed 0.35, n=%d ...\n', nRuns);
    t_case = tic;
    scene_new = run_main_to_output(nRuns, baseSeed, 0, true);
    sec = toc(t_case);
    [~, runs_new] = get_run_count(scene_new);
    fprintf('[done] runs=%d, elapsed=%.1fs -> %s\n', runs_new, sec, scene_new);

    suite.(c.tag) = struct("scene_dir", char(scene_new), "runs", runs_new, "baseline_csv", char(base_csv), "baseline_dir", char(base_dir));
end

mat_path = fullfile(out_root, "a1_fixed_035_fill_missing_etc74.mat");
txt_path = fullfile(out_root, "a1_fixed_035_fill_missing_etc74.txt");
save(mat_path, "suite");

fid = fopen(txt_path, "w");
fprintf(fid, "A1 fixed-0.35 fill-missing suite (ETC7.4 local output)\n");
fprintf(fid, "Generated at: %s\n", suite.generated_at);
tags = fieldnames(suite);
for i = 1:numel(tags)
    tag = tags{i};
    if isstruct(suite.(tag))
        s = suite.(tag);
        if isfield(s, "scene_dir")
            fprintf(fid, "%s: runs=%d | scene=%s\n", tag, s.runs, s.scene_dir);
        end
    end
end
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
    lines = string(splitlines(fileread(sm)));
    mask = ~ismissing(lines) & strlength(strtrim(lines)) > 0;
    lines = lines(mask);
    runs = sum(~cellfun(@isempty, regexp(cellstr(lines), '^[1-9]\d*,', 'once')));
    ok = runs > 0;
catch
    ok = false;
    runs = 0;
end
end
