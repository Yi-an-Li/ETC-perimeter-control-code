clc;
close all;
root = setup_project_paths();

% Shared settings
CONTROLLER_MODE = "TTC";
CONTROL_LAW_MODE = "ADP";
RUN_MODE = "Test";
SYSTEM_TRAN_MODE = "Trans";
DEMAND_MODE = "Static";
SENSOR_OBSERVER_MODE = "Close";
ENABLE_PLOTS_OVERRIDE = 0;
DBSTOP_ON_ERROR_OVERRIDE = 0;

% Generate a local attack-free baseline in the current clone.
ATTACK_MODE_OVERRIDE = "None";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.0;
BASELINE_CSV_OVERRIDE = "";
base_dir = run_main_to_output(1, 2025);
BASELINE_CSV_OVERRIDE = string(fullfile(base_dir, "1.csv"));

% A1 fixed intensity 0.35
ATTACK_MODE_OVERRIDE = "Information_Loss";
ATTACK_LOW = 0.0;
ATTACK_HIGH = 0.35;
d = run_main_to_output(1, 2025);
disp(d);

% A1 bins: [0,0.1]...[0.3,0.4]
bins = [
    0.0 0.1;
    0.1 0.2;
    0.2 0.3;
    0.3 0.4
];
for i = 1:size(bins,1)
    ATTACK_LOW = bins(i,1);
    ATTACK_HIGH = bins(i,2);
    d = run_main_to_output(100, 2025);
    disp(d);
end
