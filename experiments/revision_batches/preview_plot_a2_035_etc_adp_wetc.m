function preview_plot_a2_035_etc_adp_wetc(scene_dir)
if nargin < 1 || strlength(string(scene_dir)) == 0
    out_root = fullfile(pwd, 'output');
    d = dir(fullfile(out_root, '*Static_ETC_ADP_0.35_Cyber_Attack_Close_Trans_Static'));
    assert(~isempty(d), 'No A2-0.35 ETC+ADP scene directory found.');
    [~, idx] = max([d.datenum]);
    scene_dir = fullfile(d(idx).folder, d(idx).name);
end
scene_dir = char(scene_dir);
assert(exist(scene_dir, 'dir') == 7, 'Scene directory not found: %s', scene_dir);

preview_dir = fullfile(pwd, 'output', 'preview');
if ~exist(preview_dir, 'dir')
    mkdir(preview_dir);
end

[t, M, run_ids] = load_series_matrix(scene_dir, 'n1');
conv_flags = read_conv_flags(scene_dir, run_ids);

mu = mean(M, 2, 'omitnan');
sd = std(M, 0, 2, 'omitnan');

% Figure 1: all runs mean +/- std
fig1 = figure('Color', 'w', 'Position', [100 100 1100 700]);
ax1 = axes(fig1); %#ok<LAXES>
hold(ax1, 'on'); grid(ax1, 'on'); box(ax1, 'on');
set(ax1, 'FontName', 'Times New Roman', 'FontSize', 12, 'LineWidth', 1.0);
fill(ax1, [t; flipud(t)], [mu+sd; flipud(mu-sd)], [0.85 0.20 0.62], ...
    'FaceAlpha', 0.20, 'EdgeColor', 'none', 'HandleVisibility', 'off');
plot(ax1, t, mu, '-', 'Color', [0.85 0.20 0.62], 'LineWidth', 2.0, 'DisplayName', 'ETC+ADP mean');
xlim(ax1, [0, 3e4]); ylim(ax1, [2800, 5500]);
xlabel(ax1, 'Time (steps)');
ylabel(ax1, 'n1');
title(ax1, 'A2 max=0.35, ETC+ADP (W\_best\_etc): mean and variance band');
legend(ax1, 'Location', 'northeast', 'Box', 'on');
f1 = fullfile(preview_dir, 'A2_035_ETC_ADP_WbestETC_mean_std.png');
exportgraphics(fig1, f1, 'Resolution', 300);
close(fig1);

% Figure 2: converged vs non-converged
idx_conv = (conv_flags == 1);
idx_non  = (conv_flags == 0);
fig2 = figure('Color', 'w', 'Position', [120 120 1100 700]);
ax2 = axes(fig2); %#ok<LAXES>
hold(ax2, 'on'); grid(ax2, 'on'); box(ax2, 'on');
set(ax2, 'FontName', 'Times New Roman', 'FontSize', 12, 'LineWidth', 1.0);

if any(idx_conv)
    Mc = M(:, idx_conv);
    muc = mean(Mc, 2, 'omitnan');
    sdc = std(Mc, 0, 2, 'omitnan');
    fill(ax2, [t; flipud(t)], [muc+sdc; flipud(muc-sdc)], [0.85 0.20 0.62], ...
        'FaceAlpha', 0.20, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    plot(ax2, t, muc, '-', 'Color', [0.85 0.20 0.62], 'LineWidth', 2.0, ...
        'DisplayName', sprintf('converged mean (n=%d)', sum(idx_conv)));
end

if any(idx_non)
    Mn = M(:, idx_non);
    mun = mean(Mn, 2, 'omitnan');
    sdn = std(Mn, 0, 2, 'omitnan');
    fill(ax2, [t; flipud(t)], [mun+sdn; flipud(mun-sdn)], [0.97 0.72 0.88], ...
        'FaceAlpha', 0.35, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    plot(ax2, t, mun, '--', 'Color', [0.97 0.55 0.82], 'LineWidth', 2.0, ...
        'DisplayName', sprintf('non-converged mean (n=%d)', sum(idx_non)));
end

xlim(ax2, [0, 3e4]); ylim(ax2, [2800, 5500]);
xlabel(ax2, 'Time (steps)');
ylabel(ax2, 'n1');
title(ax2, 'A2 max=0.35, ETC+ADP (W\_best\_etc): converged vs non-converged');
legend(ax2, 'Location', 'northeast', 'Box', 'on');
f2 = fullfile(preview_dir, 'A2_035_ETC_ADP_WbestETC_split_conv.png');
exportgraphics(fig2, f2, 'Resolution', 300);
close(fig2);

fprintf('[PREVIEW] scene=%s\n', scene_dir);
fprintf('[PREVIEW] runs=%d, converged=%d, non_converged=%d, conv_rate=%.4f\n', ...
    numel(run_ids), sum(idx_conv), sum(idx_non), mean(idx_conv));
fprintf('[PREVIEW] n1 std max=%.6f, n1 std mean=%.6f\n', max(sd), mean(sd));
fprintf('[PREVIEW] fig1=%s\n', f1);
fprintf('[PREVIEW] fig2=%s\n', f2);
end

function [t_ref, data_mat, run_ids] = load_series_matrix(scene_dir, col_name)
files = dir(fullfile(scene_dir, '*.csv'));
names = {files.name};
is_num = ~cellfun(@isempty, regexp(names, '^\d+\.csv$', 'once'));
files = files(is_num);
assert(~isempty(files), 'No per-run csv files in: %s', scene_dir);

run_ids = zeros(numel(files), 1);
for i = 1:numel(files)
    run_ids(i) = sscanf(files(i).name, '%d');
end
[run_ids, ord] = sort(run_ids);
files = files(ord);

t_ref = [];
data_mat = [];
for i = 1:numel(files)
    fp = fullfile(files(i).folder, files(i).name);
    T = readtable(fp);
    assert(ismember('t', T.Properties.VariableNames), 'Missing t in %s', fp);
    assert(ismember(col_name, T.Properties.VariableNames), 'Missing %s in %s', col_name, fp);

    t = T.t;
    y = T.(col_name);
    if isempty(t_ref)
        t_ref = t;
        data_mat = nan(numel(t_ref), numel(files));
    else
        assert(isequal(t_ref, t), 'Time axis mismatch in %s', fp);
    end
    data_mat(:, i) = y;
end
end

function flags = read_conv_flags(scene_dir, run_ids)
csv_path = fullfile(scene_dir, 'summary', 'metrics_summary.csv');
assert(isfile(csv_path), 'Missing metrics summary: %s', csv_path);
T = readtable(csv_path);
assert(ismember('run', T.Properties.VariableNames), 'Missing run in %s', csv_path);
assert(ismember('converged', T.Properties.VariableNames), 'Missing converged in %s', csv_path);

keep = (T.run > 0);
T = T(keep, :);

flags = nan(size(run_ids));
for i = 1:numel(run_ids)
    idx = find(T.run == run_ids(i), 1, 'first');
    if ~isempty(idx)
        flags(i) = double(T.converged(idx) >= 0.5);
    end
end
end
