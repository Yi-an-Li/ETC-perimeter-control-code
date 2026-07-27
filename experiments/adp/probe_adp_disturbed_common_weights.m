function probe_adp_disturbed_common_weights()
% Probe existing disturbance-trained ADP weights under attack-free TTC/ETC.
% The goal is to choose one common ADP policy for the final paired comparison.

root = setup_project_paths();

out_root = fullfile(root, 'output');
if ~exist(out_root, 'dir'), mkdir(out_root); end
logf = fullfile(out_root, 'adp_disturbed_weight_probe.log');
plog(logf, '======== ADP DISTURBED COMMON WEIGHT PROBE START ========');

live = fullfile(root, 'W_best_ttc.mat');
bak = fullfile(root, 'W_best_ttc.__bak_probe_adp_disturbed__.mat');
if isfile(live)
    copyfile(live, bak, 'f');
end

weights = {
    'ttc_disturbed', fullfile(root, 'W_best_ttc_noisy.mat');
    'etc_disturbed', fullfile(root, 'W_best_etc_noisy.mat')
};
controllers = {
    'TTC', 'TTC';
    'Static_ETC', 'ETC'
};

rows = {};
try
    for wi = 1:size(weights, 1)
        wtag = weights{wi, 1};
        wfile = weights{wi, 2};
        if ~isfile(wfile)
            plog(logf, sprintf('[SKIP] missing %s', wfile));
            continue;
        end
        copyfile(wfile, live, 'f');
        for ci = 1:size(controllers, 1)
            ctrl = string(controllers{ci, 1});
            ctag = controllers{ci, 2};
            tag = sprintf('%s_%s_attackfree', wtag, ctag);
            try
                d = run_one(ctrl);
                m = read_mean_metrics(d);
                rows(end+1, :) = {wtag, ctag, d, m.converged, m.N_trig, m.cost_tot_all, m.Ieff_all_bits}; %#ok<AGROW>
                plog(logf, sprintf('[OK] %s -> conv=%.3g trig=%.3g cost=%.6g Ieff=%.6g dir=%s', ...
                    tag, m.converged, m.N_trig, m.cost_tot_all, m.Ieff_all_bits, d));
            catch ME
                rows(end+1, :) = {wtag, ctag, '', NaN, NaN, NaN, NaN}; %#ok<AGROW>
                plog(logf, sprintf('[FAIL] %s: %s', tag, ME.message));
            end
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
    T = cell2table(rows, 'VariableNames', {'weight', 'controller', 'dir', 'converged', 'N_trig', 'cost_tot_all', 'Ieff_all_bits'});
    writetable(T, fullfile(out_root, 'adp_disturbed_weight_probe.csv'));
end

plog(logf, '======== ADP DISTURBED COMMON WEIGHT PROBE DONE ========');
end

function d = run_one(ctrl)
assignin('base', 'CONTROLLER_MODE', ctrl);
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
assignin('base', 'ETC_THETA_OVERRIDE', []);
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
