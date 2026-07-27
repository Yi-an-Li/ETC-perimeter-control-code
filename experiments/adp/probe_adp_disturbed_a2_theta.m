function probe_adp_disturbed_a2_theta(nRuns, baseSeed, sourceWeightName, theta_values)
% Probe ETC thresholds for disturbance-trained ADP under Cyber_Attack.
%
% The same disturbance-trained ADP weight is reused for all thresholds.
% Each threshold gets its own attack-free baseline before A2 bins are tested.

if nargin < 1 || isempty(nRuns), nRuns = 3; end
if nargin < 2 || isempty(baseSeed), baseSeed = 2025; end
if nargin < 3 || isempty(sourceWeightName), sourceWeightName = 'W_best_ttc_noisy.mat'; end
if nargin < 4 || isempty(theta_values), theta_values = [0.0005, 0.0010, 0.0020, 0.0030, 0.0050, 0.0100]; end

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
logf = fullfile(out_root, sprintf('adp_disturbed_a2_theta_probe_%s_%s.log', weight_tag, stamp));
plog(logf, sprintf('======== ADP DISTURBED A2 THETA PROBE START nRuns=%d baseSeed=%d weight=%s ========', nRuns, baseSeed, source_weight));

live = fullfile(root, 'W_best_ttc.mat');
bak = fullfile(root, 'W_best_ttc.__bak_adp_a2_theta_probe__.mat');
assert(isfile(source_weight), 'Missing source weight: %s', source_weight);
if isfile(live), copyfile(live, bak, 'f'); end
copyfile(source_weight, live, 'f');
cleanup_restore = onCleanup(@()restore_live_weight(live, bak)); %#ok<NASGU>

bins = [0 .1; .2 .3; .5 .6];
rows = {};

try
    for ti = 1:numel(theta_values)
        theta = theta_values(ti);
        plog(logf, sprintf('--- theta=%.4f ---', theta));
        base_dir = run_scn("None", 0, 0, 1, baseSeed, "", theta, logf, sprintf('BASE_theta_%0.4f', theta));
        base_summary = summarize_dir(base_dir);
        rows(end+1, :) = make_row(theta, 'BASE', base_dir, base_summary); %#ok<AGROW>
        plog_summary(logf, sprintf('BASE theta=%.4f', theta), base_summary, base_dir);

        if base_summary.conv_rate < 1
            plog(logf, sprintf('[SKIP] theta=%.4f attack bins skipped because nominal ETC+ADP did not converge.', theta));
            continue;
        end

        base_csv = fullfile(base_dir, '1.csv');
        for bi = 1:size(bins, 1)
            lo = bins(bi, 1);
            hi = bins(bi, 2);
            tag = sprintf('A2_bin%d_%0.1f-%0.1f', bi, lo, hi);
            d = run_scn("Cyber_Attack", lo, hi, nRuns, baseSeed, base_csv, theta, logf, tag);
            s = summarize_dir(d);
            rows(end+1, :) = make_row(theta, tag, d, s); %#ok<AGROW>
            plog_summary(logf, sprintf('A2 theta=%.4f bin=[%.1f,%.1f]', theta, lo, hi), s, d);
        end
    end
catch ME
    plog(logf, sprintf('[FATAL] %s', ME.message));
    if ~isempty(ME.stack)
        plog(logf, sprintf('        @ %s line %d', ME.stack(1).name, ME.stack(1).line));
    end
end

restore_live_weight(live, bak);

if ~isempty(rows)
    T = cell2table(rows, 'VariableNames', { ...
        'theta', 'tag', 'dir', 'n', 'n_conv', 'conv_rate', ...
        'trig_mean', 'eff_mean', 'Ieff_mean', 'Iwaste_mean', ...
        'cost_conv_mean', 'Rloss_conv_mean', 'cost_div_mean', 'Rloss_div_mean' ...
    });
    csv = fullfile(out_root, sprintf('adp_disturbed_a2_theta_probe_%s_n%d_%s.csv', weight_tag, nRuns, stamp));
    writetable(T, csv);
    plog(logf, sprintf('[OK] probe CSV: %s', csv));
end

plog(logf, '======== ADP DISTURBED A2 THETA PROBE DONE ========');
end

function d = run_scn(atk, lo, hi, nRuns, baseSeed, baseline_csv, theta, logf, tag)
assignin('base', 'CONTROLLER_MODE', "Static_ETC");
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
assignin('base', 'ETC_THETA_OVERRIDE', theta);
assignin('base', 'ADP_NOISY_OVERRIDE', []);
plog(logf, sprintf('  -> %-24s atk=%s bin=[%.1f,%.1f] n=%d theta=%.4f', tag, atk, lo, hi, nRuns, theta));
d = run_main_to_output(nRuns, baseSeed, 0, true);
end

function row = make_row(theta, tag, d, s)
row = {theta, tag, char(d), s.n, s.n_conv, s.conv_rate, ...
    s.trig_mean, s.eff_mean, s.Ieff_mean, s.Iwaste_mean, ...
    s.cost_conv_mean, s.Rloss_conv_mean, s.cost_div_mean, s.Rloss_div_mean};
end

function s = summarize_dir(d)
meta_files = dir(fullfile(d, '*_meta.json'));
vals = read_meta_values(d, meta_files);
conv = vals.converged == 1;
s.n = numel(vals.converged);
s.n_conv = nnz(conv);
s.conv_rate = mean(vals.converged, 'omitnan');
s.trig_mean = mean(vals.N_trig, 'omitnan');
s.eff_mean = mean(vals.N_eff, 'omitnan');
s.Ieff_mean = mean(vals.Ieff, 'omitnan');
s.Iwaste_mean = mean(vals.Iwaste, 'omitnan');
s.cost_conv_mean = mean(vals.cost(conv), 'omitnan');
s.Rloss_conv_mean = mean(vals.Rloss(conv), 'omitnan');
s.cost_div_mean = mean(vals.cost(~conv), 'omitnan');
s.Rloss_div_mean = mean(vals.Rloss(~conv), 'omitnan');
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

function plog_summary(logf, label, s, d)
plog(logf, sprintf('[OK] %s -> conv=%d/%d trig=%.3g Ieff=%.3g cost(conv)=%.6g Rloss(conv)=%.6g dir=%s', ...
    label, s.n_conv, s.n, s.trig_mean, s.Ieff_mean, s.cost_conv_mean, s.Rloss_conv_mean, d));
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
