function probe_adp_disturbed_etc_theta()
% Probe ETC thresholds for one common disturbance-trained ADP weight.

root = setup_project_paths();

out_root = fullfile(root, 'output');
if ~exist(out_root, 'dir'), mkdir(out_root); end
logf = fullfile(out_root, 'adp_disturbed_etc_theta_probe.log');
plog(logf, '======== ADP DISTURBED ETC THETA PROBE START ========');

source_weight = fullfile(root, 'W_best_ttc_noisy.mat');
live = fullfile(root, 'W_best_ttc.mat');
bak = fullfile(root, 'W_best_ttc.__bak_adp_theta_probe__.mat');
assert(isfile(source_weight), 'Missing source weight: %s', source_weight);
if isfile(live), copyfile(live, bak, 'f'); end
copyfile(source_weight, live, 'f');

theta_values = [0.001, 0.002, 0.005, 0.010, 0.020, 0.030, 0.050];
rows = {};

try
    for i = 1:numel(theta_values)
        theta = theta_values(i);
        try
            d = eval_etc(theta);
            m = read_mean_metrics(d);
            rows(end+1, :) = {theta, d, m.converged, m.N_trig, m.cost_tot_all, m.Ieff_all_bits}; %#ok<AGROW>
            plog(logf, sprintf('[OK] theta=%.4f -> conv=%.3g trig=%.3g cost=%.6g Ieff=%.6g dir=%s', ...
                theta, m.converged, m.N_trig, m.cost_tot_all, m.Ieff_all_bits, d));
        catch ME
            rows(end+1, :) = {theta, '', NaN, NaN, NaN, NaN}; %#ok<AGROW>
            plog(logf, sprintf('[FAIL] theta=%.4f: %s', theta, ME.message));
        end
    end
catch ME
    plog(logf, sprintf('[FATAL] %s', ME.message));
end

if isfile(bak)
    copyfile(bak, live, 'f');
    delete(bak);
end

if ~isempty(rows)
    T = cell2table(rows, 'VariableNames', {'theta', 'dir', 'converged', 'N_trig', 'cost_tot_all', 'Ieff_all_bits'});
    writetable(T, fullfile(out_root, 'adp_disturbed_etc_theta_probe.csv'));
end

plog(logf, '======== ADP DISTURBED ETC THETA PROBE DONE ========');
end

function d = eval_etc(theta)
assignin('base', 'CONTROLLER_MODE', "Static_ETC");
assignin('base', 'CONTROL_LAW_MODE', "ADP");
assignin('base', 'RUN_MODE', "Test");
assignin('base', 'SYSTEM_TRAN_MODE', "Trans");
assignin('base', 'DEMAND_MODE', "Static");
assignin('base', 'SENSOR_OBSERVER_MODE', "Close");
assignin('base', 'ATTACK_MODE_OVERRIDE', "None");
assignin('base', 'ATTACK_LOW', 0.0);
assignin('base', 'ATTACK_HIGH', 0.0);
assignin('base', 'BASELINE_CSV_OVERRIDE', "");
assignin('base', 'ENABLE_PLOTS_OVERRIDE', 0);
assignin('base', 'DBSTOP_ON_ERROR_OVERRIDE', 0);
assignin('base', 'SKIP_WORKSPACE_SAVE_OVERRIDE', 1);
assignin('base', 'FIXED_INFO_STEPS_OVERRIDE', []);
assignin('base', 'FIXED_CYBER_T0_STEPS_OVERRIDE', []);
assignin('base', 'ATTACK_SIGN_OVERRIDE', []);
assignin('base', 'L_OVERRIDE', []);
assignin('base', 'ETC_THETA_OVERRIDE', theta);
assignin('base', 'ADP_NOISY_OVERRIDE', []);
d = run_main_to_output(1, 2025, 0, true);
end

function m = read_mean_metrics(d)
T = readtable(fullfile(d, 'summary', 'metrics_summary.csv'));
idx = find(strcmp(string(T.csv_path), "MEAN"), 1);
if isempty(idx), idx = height(T); end
m = T(idx, :);
end

function plog(logf, msg)
fid = fopen(logf, 'a');
if fid > 0
    fprintf(fid, '%s\n', msg);
    fclose(fid);
end
fprintf('%s\n', msg);
end
