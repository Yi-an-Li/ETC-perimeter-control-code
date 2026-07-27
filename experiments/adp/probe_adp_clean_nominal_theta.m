function probe_adp_clean_nominal_theta(baseSeed, sourceWeightName, theta_values)
% Probe nominal TTC+ADP and ETC+ADP thresholds for a disturbed ADP weight.

if nargin < 1 || isempty(baseSeed), baseSeed = 2025; end
if nargin < 2 || isempty(sourceWeightName), sourceWeightName = 'W_best_adp_disturbed.mat'; end
if nargin < 3 || isempty(theta_values)
    theta_values = [0.0005, 0.0010, 0.0020, 0.0030, 0.0050, 0.0100, 0.0200, 0.0500];
end

root = setup_project_paths();

out_root = fullfile(root, 'output');
if ~exist(out_root, 'dir'), mkdir(out_root); end
stamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
sourceWeightName = char(sourceWeightName);
source_weight = sourceWeightName;
if ~isfile(source_weight)
    source_weight = fullfile(root, sourceWeightName);
end
[~, weight_tag] = fileparts(source_weight);
weight_tag = regexprep(weight_tag, '[^\w.-]+', '_');
logf = fullfile(out_root, sprintf('adp_clean_nominal_theta_probe_%s_%s.log', weight_tag, stamp));
plog(logf, sprintf('======== ADP CLEAN NOMINAL/THETA PROBE START baseSeed=%d weight=%s ========', baseSeed, source_weight));

live = fullfile(root, 'W_best_ttc.mat');
bak = fullfile(root, 'W_best_ttc.__bak_adp_clean_nominal_probe__.mat');
assert(isfile(source_weight), 'Missing clean disturbance-trained weight: %s', source_weight);
if isfile(live), copyfile(live, bak, 'f'); end
copyfile(source_weight, live, 'f');
cleanup_restore = onCleanup(@()restore_live_weight(live, bak)); %#ok<NASGU>

rows = {};

try
    d = run_scn("TTC", [], baseSeed, logf, "TTC_nominal");
    m = read_mean_metrics(d);
    rows(end+1, :) = {"TTC", NaN, d, m.converged, m.N_trig, m.cost_tot_all, m.Ieff_all_bits}; %#ok<AGROW>
    plog(logf, sprintf('[OK] TTC nominal -> conv=%.3g trig=%.3g cost=%.6g Ieff=%.6g dir=%s', ...
        m.converged, m.N_trig, m.cost_tot_all, m.Ieff_all_bits, d));

    for i = 1:numel(theta_values)
        theta = theta_values(i);
        d = run_scn("Static_ETC", theta, baseSeed, logf, sprintf('ETC_theta_%0.4f', theta));
        m = read_mean_metrics(d);
        rows(end+1, :) = {"Static_ETC", theta, d, m.converged, m.N_trig, m.cost_tot_all, m.Ieff_all_bits}; %#ok<AGROW>
        plog(logf, sprintf('[OK] ETC theta=%.4f -> conv=%.3g trig=%.3g cost=%.6g Ieff=%.6g dir=%s', ...
            theta, m.converged, m.N_trig, m.cost_tot_all, m.Ieff_all_bits, d));
    end
catch ME
    plog(logf, sprintf('[FATAL] %s', ME.message));
    if ~isempty(ME.stack)
        plog(logf, sprintf('        @ %s line %d', ME.stack(1).name, ME.stack(1).line));
    end
end

restore_live_weight(live, bak);

if ~isempty(rows)
    T = cell2table(rows, 'VariableNames', {'controller', 'theta', 'dir', 'converged', 'N_trig', 'cost_tot_all', 'Ieff_all_bits'});
    csv = fullfile(out_root, sprintf('adp_clean_nominal_theta_probe_%s_%s.csv', weight_tag, stamp));
    writetable(T, csv);
    plog(logf, sprintf('[OK] probe CSV: %s', csv));
end

plog(logf, '======== ADP CLEAN NOMINAL/THETA PROBE DONE ========');
end

function d = run_scn(ctrl, theta, baseSeed, logf, tag)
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
if isempty(theta)
    assignin('base', 'ETC_THETA_OVERRIDE', []);
else
    assignin('base', 'ETC_THETA_OVERRIDE', theta);
end
assignin('base', 'ADP_NOISY_OVERRIDE', []);
plog(logf, sprintf('  -> %-18s ctrl=%s theta=%s', tag, ctrl, mat2str(theta)));
d = run_main_to_output(1, baseSeed, 0, true);
end

function m = read_mean_metrics(d)
T = readtable(fullfile(d, 'summary', 'metrics_summary.csv'));
idx = find(strcmp(string(T.csv_path), "MEAN"), 1);
if isempty(idx), idx = height(T); end
m = T(idx, :);
end

function restore_live_weight(live, bak)
if isfile(bak)
    copyfile(bak, live, 'f');
    delete(bak);
end
end

function plog(logf, msg)
fid = fopen(logf, 'a');
if fid > 0
    fprintf(fid, '%s\n', msg);
    fclose(fid);
end
fprintf('%s\n', msg);
end
