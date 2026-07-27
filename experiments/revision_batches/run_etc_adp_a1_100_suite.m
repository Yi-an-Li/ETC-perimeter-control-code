function run_etc_adp_a1_100_suite
clc;
close all;

% A1 sensitivity suite for ETC+ADP and ETC+ADP+Luenberger.
% Goal: ensure each probability bin has 100 runs for both scenarios.
% NOTE: Main.m currently loads W_best_ttc.mat for ADP. For ETC+ADP runs,
% swap W_best_etc.mat -> W_best_ttc.mat temporarily and auto-restore.

repo_root = pwd;
dst = fullfile(repo_root, "W_best_ttc.mat");
src = fullfile(repo_root, "W_best_etc.mat");
bak = fullfile(repo_root, "W_best_ttc.__bak_for_run_etc_adp_a1_100_suite__.mat");
assert(isfile(src), "Missing ETC ADP weight file: %s", src);
assert(isfile(dst), "Missing TTC ADP weight file: %s", dst);
if isfile(bak)
    delete(bak);
end
copyfile(dst, bak, 'f');
copyfile(src, dst, 'f');
weight_cleanup = onCleanup(@()restore_weight_file(dst, bak)); %#ok<NASGU>

CONTROLLER_MODE = "Static_ETC";
CONTROL_LAW_MODE = "ADP";
RUN_MODE = "Test";
SYSTEM_TRAN_MODE = "Trans";
DEMAND_MODE = "Static";
ENABLE_PLOTS_OVERRIDE = 0;
DBSTOP_ON_ERROR_OVERRIDE = 0;

baseSeed = 2025;
nRuns = 100;

bins = [
    0.0 0.1;
    0.1 0.2;
    0.2 0.3;
    0.3 0.4;
    0.4 0.5;
    0.5 0.6
];

suite = struct();
suite.generated_at = char(datetime("now"));
suite.controller = char(CONTROLLER_MODE);
suite.control_law = char(CONTROL_LAW_MODE);
suite.base_seed = baseSeed;
suite.n_runs = nRuns;
suite.bins = bins;

fprintf('\n=== ETC+ADP A1 100-run Suite ===\n');

% ---------- Close observer ----------
SENSOR_OBSERVER_MODE = "Close";
ATTACK_MODE_OVERRIDE = "None";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.0;
BASELINE_CSV_OVERRIDE = "";
fprintf('\n[Close] Baseline run (no attack)...\n');
push_run_cfg(SENSOR_OBSERVER_MODE, ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, BASELINE_CSV_OVERRIDE);
dir_close_base = run_main_to_output(1, baseSeed);
csv_close_base = fullfile(dir_close_base, "1.csv");
assert(isfile(csv_close_base), 'Missing baseline CSV: %s', csv_close_base);

suite.close = struct();
suite.close.baseline_dir = char(dir_close_base);
suite.close.baseline_csv = char(csv_close_base);
suite.close.bin_dirs = strings(size(bins,1),1);

BASELINE_CSV_OVERRIDE = csv_close_base;
for i = 1:size(bins,1)
    ATTACK_MODE_OVERRIDE = "Information_Loss";
    ATTACK_LOW = bins(i,1);
    ATTACK_HIGH = bins(i,2);
    push_run_cfg(SENSOR_OBSERVER_MODE, ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, BASELINE_CSV_OVERRIDE);
    fprintf('[Close] Bin [%0.1f, %0.1f], n=%d...\n', ATTACK_LOW, ATTACK_HIGH, nRuns);
    suite.close.bin_dirs(i) = string(run_main_to_output(nRuns, baseSeed));
end

% ---------- Open observer (Luenberger) ----------
SENSOR_OBSERVER_MODE = "Open";
ATTACK_MODE_OVERRIDE = "None";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.0;
BASELINE_CSV_OVERRIDE = "";
fprintf('\n[Open] Baseline run (no attack)...\n');
push_run_cfg(SENSOR_OBSERVER_MODE, ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, BASELINE_CSV_OVERRIDE);
dir_open_base = run_main_to_output(1, baseSeed);
csv_open_base = fullfile(dir_open_base, "1.csv");
assert(isfile(csv_open_base), 'Missing baseline CSV: %s', csv_open_base);

suite.open = struct();
suite.open.baseline_dir = char(dir_open_base);
suite.open.baseline_csv = char(csv_open_base);
suite.open.bin_dirs = strings(size(bins,1),1);

BASELINE_CSV_OVERRIDE = csv_open_base;
for i = 1:size(bins,1)
    ATTACK_MODE_OVERRIDE = "Information_Loss";
    ATTACK_LOW = bins(i,1);
    ATTACK_HIGH = bins(i,2);
    push_run_cfg(SENSOR_OBSERVER_MODE, ATTACK_MODE_OVERRIDE, ATTACK_LOW, ATTACK_HIGH, BASELINE_CSV_OVERRIDE);
    fprintf('[Open ] Bin [%0.1f, %0.1f], n=%d...\n', ATTACK_LOW, ATTACK_HIGH, nRuns);
    suite.open.bin_dirs(i) = string(run_main_to_output(nRuns, baseSeed));
end

% ---------- Save summary ----------
out_root = fullfile(pwd, "output");
if ~exist(out_root, "dir")
    mkdir(out_root);
end

mat_path = fullfile(out_root, "etc_adp_a1_100_suite_summary.mat");
txt_path = fullfile(out_root, "etc_adp_a1_100_suite_summary.txt");
save(mat_path, "suite");

fid = fopen(txt_path, "w");
fprintf(fid, "ETC+ADP A1 100-run suite summary\n");
fprintf(fid, "Generated at: %s\n", suite.generated_at);
fprintf(fid, "Close baseline: %s\n", suite.close.baseline_csv);
for i = 1:size(bins,1)
    fprintf(fid, "Close bin [%0.1f,%0.1f]: %s\n", bins(i,1), bins(i,2), suite.close.bin_dirs(i));
end
fprintf(fid, "Open baseline: %s\n", suite.open.baseline_csv);
for i = 1:size(bins,1)
    fprintf(fid, "Open bin [%0.1f,%0.1f]: %s\n", bins(i,1), bins(i,2), suite.open.bin_dirs(i));
end
fclose(fid);

fprintf('\n[OK] Summary MAT: %s\n', mat_path);
fprintf('[OK] Summary TXT: %s\n', txt_path);

    function push_run_cfg(observer_mode, attack_mode, attack_low, attack_high, baseline_csv)
        % Main.m runs in base workspace; explicitly push overrides there.
        assignin('base', 'CONTROLLER_MODE', CONTROLLER_MODE);
        assignin('base', 'CONTROL_LAW_MODE', CONTROL_LAW_MODE);
        assignin('base', 'RUN_MODE', RUN_MODE);
        assignin('base', 'SYSTEM_TRAN_MODE', SYSTEM_TRAN_MODE);
        assignin('base', 'DEMAND_MODE', DEMAND_MODE);
        assignin('base', 'ENABLE_PLOTS_OVERRIDE', ENABLE_PLOTS_OVERRIDE);
        assignin('base', 'DBSTOP_ON_ERROR_OVERRIDE', DBSTOP_ON_ERROR_OVERRIDE);
        assignin('base', 'SENSOR_OBSERVER_MODE', observer_mode);
        assignin('base', 'ATTACK_MODE_OVERRIDE', attack_mode);
        assignin('base', 'ATTACK_LOW', double(attack_low));
        assignin('base', 'ATTACK_HIGH', double(attack_high));
        assignin('base', 'BASELINE_CSV_OVERRIDE', baseline_csv);
    end
end

function restore_weight_file(dst, bak)
if isfile(bak)
    movefile(bak, dst, 'f');
end
end
