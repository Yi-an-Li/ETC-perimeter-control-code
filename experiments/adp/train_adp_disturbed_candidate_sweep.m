function train_adp_disturbed_candidate_sweep()
% Train candidate disturbance-trained ADP weights and test nominal TTC/ETC.
% This script does not edit manuscript files.

root = setup_project_paths();

out_root = fullfile(root, 'output');
if ~exist(out_root, 'dir'), mkdir(out_root); end
logf = fullfile(out_root, 'adp_disturbed_candidate_sweep.log');
plog(logf, '======== ADP DISTURBED CANDIDATE SWEEP START ========');

live = fullfile(root, 'W_best_ttc.mat');
bak = fullfile(root, 'W_best_ttc.__bak_adp_disturbed_sweep__.mat');
if isfile(live)
    copyfile(live, bak, 'f');
end

noise_levels = [0.05, 0.10, 0.20, 0.30];
candidate_iter_time = 20;
candidate_sample_time = 2000;
rows = {};

try
    for ni = 1:numel(noise_levels)
        nl = noise_levels(ni);
        tag = sprintf('n%03d', round(100 * nl));
        weight_file = fullfile(root, sprintf('W_best_adp_disturbed_%s.mat', tag));

        plog(logf, sprintf('--- train candidate %s noise=%.2f ---', tag, nl));
        train_one(nl, weight_file, candidate_iter_time, candidate_sample_time);

        if ~isfile(weight_file)
            plog(logf, sprintf('[FAIL] missing trained weight: %s', weight_file));
            continue;
        end

        copyfile(weight_file, live, 'f');
        controllers = {'TTC', 'TTC'; 'Static_ETC', 'ETC'};
        for ci = 1:size(controllers, 1)
            ctrl = string(controllers{ci, 1});
            ctag = controllers{ci, 2};
            try
                d = eval_nominal(ctrl);
                m = read_mean_metrics(d);
                rows(end+1, :) = {tag, nl, ctag, weight_file, d, m.converged, m.N_trig, m.cost_tot_all, m.Ieff_all_bits}; %#ok<AGROW>
                plog(logf, sprintf('[OK] %s/%s -> conv=%.3g trig=%.3g cost=%.6g Ieff=%.6g', ...
                    tag, ctag, m.converged, m.N_trig, m.cost_tot_all, m.Ieff_all_bits));
            catch ME
                rows(end+1, :) = {tag, nl, ctag, weight_file, '', NaN, NaN, NaN, NaN}; %#ok<AGROW>
                plog(logf, sprintf('[FAIL] %s/%s: %s', tag, ctag, ME.message));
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
    T = cell2table(rows, 'VariableNames', ...
        {'tag', 'noise_level', 'controller', 'weight_file', 'dir', 'converged', 'N_trig', 'cost_tot_all', 'Ieff_all_bits'});
    writetable(T, fullfile(out_root, 'adp_disturbed_candidate_sweep.csv'));
end

plog(logf, '======== ADP DISTURBED CANDIDATE SWEEP DONE ========');
end

function train_one(noise_level, save_name, iter_time, sample_time)
assignin('base', 'CONTROLLER_MODE', "TTC");
assignin('base', 'CONTROL_LAW_MODE', "ADP");
assignin('base', 'RUN_MODE', "Train");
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
assignin('base', 'ADP_NOISY_OVERRIDE', 1);
assignin('base', 'ADP_NOISE_LEVEL_OVERRIDE', noise_level);
assignin('base', 'ADP_NOISY_SAVENAME_OVERRIDE', char(save_name));
assignin('base', 'ADP_ITERTIME_OVERRIDE', iter_time);
assignin('base', 'ADP_SAMPLETIME_OVERRIDE', sample_time);
evalin('base', 'rng(7001); Main');
assignin('base', 'ADP_NOISY_OVERRIDE', []);
end

function d = eval_nominal(ctrl)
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
