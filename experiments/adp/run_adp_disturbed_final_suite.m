function run_adp_disturbed_final_suite(nRuns, baseSeed, sourceWeightName, etc_theta)
% Final ADP experiment matrix for the revision.
%
% One common disturbance-trained ADP policy is used for both TTC+ADP and
% ETC+ADP.  ETC+ADP uses a tuned triggering threshold that was selected from
% attack-free nominal and small-sample A2 stability probes.

if nargin < 1 || isempty(nRuns), nRuns = 30; end
if nargin < 2 || isempty(baseSeed), baseSeed = 2025; end
if nargin < 3 || isempty(sourceWeightName), sourceWeightName = 'W_best_adp_disturbed_n020_convselect.mat'; end
if nargin < 4 || isempty(etc_theta), etc_theta = 0.0018; end

root = setup_project_paths();

out_root = fullfile(root, 'output');
if ~exist(out_root, 'dir'), mkdir(out_root); end
stamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
logf = fullfile(out_root, sprintf('adp_disturbed_final_suite_%s.log', stamp));
sourceWeightName = char(sourceWeightName);
source_weight = sourceWeightName;
if ~isfile(source_weight)
    source_weight = fullfile(root, sourceWeightName);
end
plog(logf, sprintf('======== ADP DISTURBED FINAL SUITE START nRuns=%d baseSeed=%d weight=%s theta=%.4g ========', ...
    nRuns, baseSeed, source_weight, etc_theta));

assert(isfile(source_weight), 'Missing disturbance-trained ADP weight: %s', source_weight);

live = fullfile(root, 'W_best_ttc.mat');
bak = fullfile(root, 'W_best_ttc.__bak_adp_disturbed_final__.mat');
if isfile(live), copyfile(live, bak, 'f'); end
copyfile(source_weight, live, 'f');
cleanup_restore = onCleanup(@()restore_live_weight(live, bak)); %#ok<NASGU>

bins = [0 .1; .1 .2; .2 .3; .3 .4; .4 .5; .5 .6];
configs = {
    "TTC",        "TTC_ADP", [];
    "Static_ETC", "ETC_ADP", etc_theta
};
attacks = {
    "Information_Loss", "A1";
    "Cyber_Attack",    "A2"
};

index = {};
try
    baseline_csv = containers.Map;

    for ci = 1:size(configs, 1)
        ctrl = configs{ci, 1};
        cfg = configs{ci, 2};
        theta = configs{ci, 3};
        tag = sprintf('BASE_%s', cfg);
        d = run_scn(ctrl, "None", 0, 0, 1, baseSeed, "", theta, logf, tag);
        baseline_csv(char(cfg)) = char(fullfile(d, '1.csv'));
        index(end+1, :) = {tag, d}; %#ok<AGROW>
    end

    for ai = 1:size(attacks, 1)
        atk = attacks{ai, 1};
        atag = attacks{ai, 2};
        for ci = 1:size(configs, 1)
            ctrl = configs{ci, 1};
            cfg = configs{ci, 2};
            theta = configs{ci, 3};
            base_csv = baseline_csv(char(cfg));
            for bi = 1:size(bins, 1)
                lo = bins(bi, 1);
                hi = bins(bi, 2);
                tag = sprintf('%s_%s_bin%d_%0.1f-%0.1f', atag, cfg, bi, lo, hi);
                d = run_scn(ctrl, atk, lo, hi, nRuns, baseSeed, base_csv, theta, logf, tag);
                index(end+1, :) = {tag, d}; %#ok<AGROW>
                plog(logf, sprintf('[OK] %-28s -> %s', tag, d));
            end
        end
    end
catch ME
    plog(logf, sprintf('[FATAL] %s', ME.message));
    if ~isempty(ME.stack)
        plog(logf, sprintf('        @ %s line %d', ME.stack(1).name, ME.stack(1).line));
    end
end

restore_live_weight(live, bak);

if ~isempty(index)
    T = cell2table(index, 'VariableNames', {'tag', 'dir'});
    index_csv = fullfile(out_root, sprintf('adp_disturbed_final_index_n%d_%s.csv', nRuns, stamp));
    writetable(T, index_csv);
    summary_csv = fullfile(out_root, sprintf('adp_disturbed_final_2subset_n%d_%s.csv', nRuns, stamp));
    summarize_index(T, summary_csv);
    plog(logf, sprintf('[OK] index: %s', index_csv));
    plog(logf, sprintf('[OK] 2-subset summary: %s', summary_csv));
end

plog(logf, '======== ADP DISTURBED FINAL SUITE DONE ========');
end

function d = run_scn(ctrl, atk, lo, hi, nRuns, baseSeed, baseline_csv, theta, logf, tag)
assignin('base', 'CONTROLLER_MODE', ctrl);
assignin('base', 'CONTROL_LAW_MODE', "ADP");
assignin('base', 'RUN_MODE', "Test");
assignin('base', 'SYSTEM_TRAN_MODE', "Trans");
assignin('base', 'DEMAND_MODE', "Static");
assignin('base', 'SENSOR_OBSERVER_MODE', "Close");
assignin('base', 'ATTACK_MODE_OVERRIDE', atk);
assignin('base', 'ATTACK_LOW', double(lo));
assignin('base', 'ATTACK_HIGH', double(hi));
assignin('base', 'BASELINE_CSV_OVERRIDE', baseline_csv);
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
plog(logf, sprintf('  -> %-28s ctrl=%s atk=%s bin=[%.1f,%.1f] n=%d theta=%s', ...
    tag, ctrl, atk, lo, hi, nRuns, mat2str(theta)));
d = run_main_to_output(nRuns, baseSeed, 0, true);
end

function summarize_index(T, summary_csv)
rows = {};
for i = 1:height(T)
    tag = string(T.tag{i});
    d = string(T.dir{i});
    meta_files = dir(fullfile(d, '*_meta.json'));
    if isempty(meta_files)
        continue;
    end
    vals = read_meta_values(d, meta_files);
    conv = vals.converged == 1;
    n = numel(vals.converged);
    n_conv = nnz(conv);
    n_div = n - n_conv;
    conv_rate = mean(vals.converged, 'omitnan');
    rows(end+1, :) = { ...
        char(tag), char(d), n, n_conv, conv_rate, ...
        mean(vals.N_trig, 'omitnan'), mean(vals.N_eff, 'omitnan'), ...
        mean(vals.Ieff, 'omitnan'), mean(vals.Iwaste, 'omitnan'), ...
        mean(vals.cost(conv), 'omitnan'), mean(vals.Rloss(conv), 'omitnan'), ...
        n_div, mean(vals.cost(~conv), 'omitnan'), mean(vals.Rloss(~conv), 'omitnan') ...
    }; %#ok<AGROW>
end
S = cell2table(rows, 'VariableNames', { ...
    'tag', 'dir', 'n', 'n_conv', 'conv_rate', ...
    'trig_mean', 'eff_mean', 'Ieff_mean', 'Iwaste_mean', ...
    'cost_conv_mean', 'Rloss_conv_mean', 'n_div', ...
    'cost_div_mean', 'Rloss_div_mean' ...
});
writetable(S, summary_csv);
end

function vals = read_meta_values(d, meta_files)
n = numel(meta_files);
vals.converged = nan(n, 1);
vals.N_trig = nan(n, 1);
vals.N_eff = nan(n, 1);
vals.Ieff = nan(n, 1);
vals.Iwaste = nan(n, 1);
vals.cost = nan(n, 1);
vals.Rloss = nan(n, 1);
for k = 1:n
    m = jsondecode(fileread(fullfile(d, meta_files(k).name)));
    vals.converged(k) = scalar_meta(m, 'converged_flag');
    vals.N_trig(k) = scalar_meta(m, 'N_trig');
    vals.N_eff(k) = scalar_meta(m, 'N_eff');
    vals.Ieff(k) = scalar_meta(m, 'Ieff_all');
    vals.Iwaste(k) = scalar_meta(m, 'Iwaste_all');
    vals.cost(k) = scalar_meta(m, 'cost_tot_all');
    vals.Rloss(k) = scalar_meta(m, 'Rloss_all');
end
end

function v = scalar_meta(m, field)
v = NaN;
if ~isfield(m, field)
    return;
end
raw = m.(field);
if isempty(raw) || ~isnumeric(raw) || ~isscalar(raw)
    return;
end
v = double(raw);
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
