function run_a1_pi_bins_suite_etc74
clc;
close all;

% Build missing A1 PI-bin data under current ETC7.4/output only.
% Backup ETC7.4 is read-only reference and will never be modified.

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
suite.base_seed = baseSeed;
suite.n_runs = nRuns;
suite.bins = bins;
suite.system_mode = char(SYSTEM_TRAN_MODE);
suite.demand_mode = char(DEMAND_MODE);

fprintf('\n=== A1 PI Bins Suite (ETC7.4 local output) ===\n');

% -------- TTC+PI (Close) --------
CONTROLLER_MODE = "TTC";
CONTROL_LAW_MODE = "PI";
SENSOR_OBSERVER_MODE = "Close";
ATTACK_MODE_OVERRIDE = "None";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.0;
BASELINE_CSV_OVERRIDE = "";
push_cfg();

fprintf('\n[TTC+PI | Close] baseline (no attack)...\n');
dir_ttc_base = run_main_to_output(1, baseSeed, 0, true);
csv_ttc_base = fullfile(dir_ttc_base, "1.csv");
assert(isfile(csv_ttc_base), 'Missing TTC+PI baseline CSV: %s', csv_ttc_base);

suite.ttc_pi_close = struct();
suite.ttc_pi_close.baseline_dir = char(dir_ttc_base);
suite.ttc_pi_close.baseline_csv = char(csv_ttc_base);
suite.ttc_pi_close.bin_dirs = strings(size(bins,1),1);

BASELINE_CSV_OVERRIDE = csv_ttc_base;
for i = 1:size(bins,1)
    ATTACK_MODE_OVERRIDE = "Information_Loss";
    ATTACK_LOW = bins(i,1);
    ATTACK_HIGH = bins(i,2);
    push_cfg();
    fprintf('[TTC+PI | Close] bin [%0.1f, %0.1f], n=%d ...\n', ATTACK_LOW, ATTACK_HIGH, nRuns);
    suite.ttc_pi_close.bin_dirs(i) = string(run_main_to_output(nRuns, baseSeed, 0, true));
end

% -------- ETC+PI (Close) --------
CONTROLLER_MODE = "Static_ETC";
CONTROL_LAW_MODE = "PI";
SENSOR_OBSERVER_MODE = "Close";
ATTACK_MODE_OVERRIDE = "None";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.0;
BASELINE_CSV_OVERRIDE = "";
push_cfg();

fprintf('\n[ETC+PI | Close] baseline (no attack)...\n');
dir_etc_close_base = run_main_to_output(1, baseSeed, 0, true);
csv_etc_close_base = fullfile(dir_etc_close_base, "1.csv");
assert(isfile(csv_etc_close_base), 'Missing ETC+PI(close) baseline CSV: %s', csv_etc_close_base);

suite.etc_pi_close = struct();
suite.etc_pi_close.baseline_dir = char(dir_etc_close_base);
suite.etc_pi_close.baseline_csv = char(csv_etc_close_base);
suite.etc_pi_close.bin_dirs = strings(size(bins,1),1);

BASELINE_CSV_OVERRIDE = csv_etc_close_base;
for i = 1:size(bins,1)
    ATTACK_MODE_OVERRIDE = "Information_Loss";
    ATTACK_LOW = bins(i,1);
    ATTACK_HIGH = bins(i,2);
    push_cfg();
    fprintf('[ETC+PI | Close] bin [%0.1f, %0.1f], n=%d ...\n', ATTACK_LOW, ATTACK_HIGH, nRuns);
    suite.etc_pi_close.bin_dirs(i) = string(run_main_to_output(nRuns, baseSeed, 0, true));
end

% -------- ETC+PI+Luenberger (Open) --------
CONTROLLER_MODE = "Static_ETC";
CONTROL_LAW_MODE = "PI";
SENSOR_OBSERVER_MODE = "Open";
ATTACK_MODE_OVERRIDE = "None";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.0;
BASELINE_CSV_OVERRIDE = "";
push_cfg();

fprintf('\n[ETC+PI+Luenberger | Open] baseline (no attack)...\n');
dir_etc_open_base = run_main_to_output(1, baseSeed, 0, true);
csv_etc_open_base = fullfile(dir_etc_open_base, "1.csv");
assert(isfile(csv_etc_open_base), 'Missing ETC+PI(open) baseline CSV: %s', csv_etc_open_base);

suite.etc_pi_open = struct();
suite.etc_pi_open.baseline_dir = char(dir_etc_open_base);
suite.etc_pi_open.baseline_csv = char(csv_etc_open_base);
suite.etc_pi_open.bin_dirs = strings(size(bins,1),1);

BASELINE_CSV_OVERRIDE = csv_etc_open_base;
for i = 1:size(bins,1)
    ATTACK_MODE_OVERRIDE = "Information_Loss";
    ATTACK_LOW = bins(i,1);
    ATTACK_HIGH = bins(i,2);
    push_cfg();
    fprintf('[ETC+PI+Luenberger | Open] bin [%0.1f, %0.1f], n=%d ...\n', ATTACK_LOW, ATTACK_HIGH, nRuns);
    suite.etc_pi_open.bin_dirs(i) = string(run_main_to_output(nRuns, baseSeed, 0, true));
end

out_root = fullfile(pwd, "output");
if ~exist(out_root, "dir")
    mkdir(out_root);
end
mat_path = fullfile(out_root, "a1_pi_bins_suite_etc74.mat");
txt_path = fullfile(out_root, "a1_pi_bins_suite_etc74.txt");
save(mat_path, "suite");

fid = fopen(txt_path, "w");
fprintf(fid, "A1 PI bins suite (ETC7.4 local output)\n");
fprintf(fid, "Generated at: %s\n", suite.generated_at);
fprintf(fid, "TTC+PI close baseline: %s\n", suite.ttc_pi_close.baseline_csv);
for i = 1:size(bins,1)
    fprintf(fid, "TTC+PI close bin [%0.1f,%0.1f]: %s\n", bins(i,1), bins(i,2), suite.ttc_pi_close.bin_dirs(i));
end
fprintf(fid, "ETC+PI close baseline: %s\n", suite.etc_pi_close.baseline_csv);
for i = 1:size(bins,1)
    fprintf(fid, "ETC+PI close bin [%0.1f,%0.1f]: %s\n", bins(i,1), bins(i,2), suite.etc_pi_close.bin_dirs(i));
end
fprintf(fid, "ETC+PI+Luenberger open baseline: %s\n", suite.etc_pi_open.baseline_csv);
for i = 1:size(bins,1)
    fprintf(fid, "ETC+PI+Luenberger open bin [%0.1f,%0.1f]: %s\n", bins(i,1), bins(i,2), suite.etc_pi_open.bin_dirs(i));
end
fclose(fid);

fprintf('\n[OK] Suite MAT: %s\n', mat_path);
fprintf('[OK] Suite TXT: %s\n', txt_path);

    function push_cfg()
        assignin('base', 'CONTROLLER_MODE', CONTROLLER_MODE);
        assignin('base', 'CONTROL_LAW_MODE', CONTROL_LAW_MODE);
        assignin('base', 'RUN_MODE', RUN_MODE);
        assignin('base', 'SYSTEM_TRAN_MODE', SYSTEM_TRAN_MODE);
        assignin('base', 'DEMAND_MODE', DEMAND_MODE);
        assignin('base', 'SENSOR_OBSERVER_MODE', SENSOR_OBSERVER_MODE);
        assignin('base', 'ATTACK_MODE_OVERRIDE', ATTACK_MODE_OVERRIDE);
        assignin('base', 'ATTACK_LOW', double(ATTACK_LOW));
        assignin('base', 'ATTACK_HIGH', double(ATTACK_HIGH));
        assignin('base', 'BASELINE_CSV_OVERRIDE', BASELINE_CSV_OVERRIDE);
        assignin('base', 'ENABLE_PLOTS_OVERRIDE', ENABLE_PLOTS_OVERRIDE);
        assignin('base', 'DBSTOP_ON_ERROR_OVERRIDE', DBSTOP_ON_ERROR_OVERRIDE);
    end
end
