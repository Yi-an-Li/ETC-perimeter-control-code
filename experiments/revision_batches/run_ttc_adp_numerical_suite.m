clc;
close all;

% TTC+ADP numerical suite aligned with manuscript settings.
% This script only runs simulations and collects output directories.

% Fixed controller-side settings
CONTROLLER_MODE = "TTC";
CONTROL_LAW_MODE = "ADP";
RUN_MODE = "Test";
SYSTEM_TRAN_MODE = "Trans";
DEMAND_MODE = "Static";
SENSOR_OBSERVER_MODE = "Close";
ENABLE_PLOTS_OVERRIDE = 0;
DBSTOP_ON_ERROR_OVERRIDE = 0;

baseSeed = 2025;
nRunsShort = 1;
nRunsLong = 100;

bins = [
    0.0 0.1;
    0.1 0.2;
    0.2 0.3;
    0.3 0.4;
    0.4 0.5;
    0.5 0.6
];

suite = struct();
suite.controller = char(CONTROLLER_MODE);
suite.control_law = char(CONTROL_LAW_MODE);
suite.sensor_observer = char(SENSOR_OBSERVER_MODE);
suite.enable_plots = double(ENABLE_PLOTS_OVERRIDE);
suite.dbstop_on_error = double(DBSTOP_ON_ERROR_OVERRIDE);
suite.base_seed = baseSeed;
suite.n_runs_short = nRunsShort;
suite.n_runs_long = nRunsLong;
suite.generated_at = char(datetime("now"));

fprintf("\n=== TTC+ADP Numerical Suite ===\n");
fprintf("Controller=%s | Law=%s | Observer=%s\n", CONTROLLER_MODE, CONTROL_LAW_MODE, SENSOR_OBSERVER_MODE);

% 1) Attack-free baseline (used as resilience reference for TTC+ADP)
fprintf("\n[1/5] Running attack-free TTC+ADP baseline...\n");
ATTACK_MODE_OVERRIDE = "None";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.0;
BASELINE_CSV_OVERRIDE = "";
dir_attackfree = run_main_to_output(nRunsShort, baseSeed);
baseline_csv = fullfile(dir_attackfree, "1.csv");
assert(isfile(baseline_csv), "Baseline CSV not found: %s", baseline_csv);

suite.attack_free = char(dir_attackfree);
suite.baseline_csv = char(baseline_csv);

% Reuse TTC+ADP baseline for resilience-loss calculation in attack cases
BASELINE_CSV_OVERRIDE = baseline_csv;

% 2) A1 fixed-intensity table case
fprintf("\n[2/5] Running A1 fixed intensity TTC+ADP (0.35)...\n");
ATTACK_MODE_OVERRIDE = "Information_Loss";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.35;
dir_a1_point = run_main_to_output(nRunsShort, baseSeed);
suite.a1_point_035 = char(dir_a1_point);

% 3) A1 sensitivity over bins (100 runs each)
fprintf("\n[3/5] Running A1 sensitivity TTC+ADP (6 bins x %d runs)...\n", nRunsLong);
a1_dirs = strings(size(bins,1),1);
for i = 1:size(bins,1)
    ATTACK_MODE_OVERRIDE = "Information_Loss";
    ATTACK_LOW = bins(i,1);
    ATTACK_HIGH = bins(i,2);
    fprintf("  A1 bin [%0.1f, %0.1f]\n", ATTACK_LOW, ATTACK_HIGH);
    a1_dirs(i) = string(run_main_to_output(nRunsLong, baseSeed));
end
suite.a1_bins = bins;
suite.a1_bin_dirs = cellstr(a1_dirs);

% 4) A2 fixed-intensity table case (100 runs)
fprintf("\n[4/5] Running A2 fixed intensity TTC+ADP (0.35, %d runs)...\n", nRunsLong);
ATTACK_MODE_OVERRIDE = "Cyber_Attack";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.35;
dir_a2_point = run_main_to_output(nRunsLong, baseSeed);
suite.a2_point_035 = char(dir_a2_point);

% 5) A2 sensitivity over bins (100 runs each)
fprintf("\n[5/5] Running A2 sensitivity TTC+ADP (6 bins x %d runs)...\n", nRunsLong);
a2_dirs = strings(size(bins,1),1);
for i = 1:size(bins,1)
    ATTACK_MODE_OVERRIDE = "Cyber_Attack";
    ATTACK_LOW = bins(i,1);
    ATTACK_HIGH = bins(i,2);
    fprintf("  A2 bin [%0.1f, %0.1f]\n", ATTACK_LOW, ATTACK_HIGH);
    a2_dirs(i) = string(run_main_to_output(nRunsLong, baseSeed));
end
suite.a2_bins = bins;
suite.a2_bin_dirs = cellstr(a2_dirs);

% Optional: generate mean-variance figure for A2 fixed-intensity TTC+ADP
try
    fig_dir = fullfile(dir_a2_point, "figure");
    if ~exist(fig_dir, "dir"), mkdir(fig_dir); end
    plot_mean_variance(dir_a2_point, "n1", ...
        "Label", "Region 1", ...
        "Title", "Mean ± Std: Region 1 (TTC+ADP, A2, intensity 0.35)", ...
        "SavePath", fullfile(fig_dir, "A2_region1_meanvar_TTC_ADP.png"));
    suite.a2_point_meanvar_n1 = char(fullfile(fig_dir, "A2_region1_meanvar_TTC_ADP.png"));
catch ME
    warning("Mean-variance plotting failed: %s", ME.message);
    suite.a2_point_meanvar_n1 = "";
end

summary_root = fullfile(pwd, "output");
if ~exist(summary_root, "dir"), mkdir(summary_root); end
summary_mat = fullfile(summary_root, "ttc_adp_suite_summary.mat");
save(summary_mat, "suite");

summary_txt = fullfile(summary_root, "ttc_adp_suite_summary.txt");
fid = fopen(summary_txt, "w");
fprintf(fid, "TTC+ADP Numerical Suite Summary\n");
fprintf(fid, "Generated at: %s\n", suite.generated_at);
fprintf(fid, "Attack-free: %s\n", suite.attack_free);
fprintf(fid, "Baseline CSV: %s\n", suite.baseline_csv);
fprintf(fid, "A1 point (0.35): %s\n", suite.a1_point_035);
for i = 1:size(bins,1)
    fprintf(fid, "A1 bin [%0.1f, %0.1f]: %s\n", bins(i,1), bins(i,2), suite.a1_bin_dirs{i});
end
fprintf(fid, "A2 point (0.35): %s\n", suite.a2_point_035);
for i = 1:size(bins,1)
    fprintf(fid, "A2 bin [%0.1f, %0.1f]: %s\n", bins(i,1), bins(i,2), suite.a2_bin_dirs{i});
end
if isfield(suite, "a2_point_meanvar_n1")
    fprintf(fid, "A2 mean-variance figure: %s\n", suite.a2_point_meanvar_n1);
end
fclose(fid);

fprintf("\n[OK] Suite finished.\n");
fprintf("[OK] Summary MAT: %s\n", summary_mat);
fprintf("[OK] Summary TXT: %s\n", summary_txt);
