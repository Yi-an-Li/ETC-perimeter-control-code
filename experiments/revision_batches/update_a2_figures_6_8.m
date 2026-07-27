clc;
close all;

addpath(genpath('.\Plot'));

repo_root = pwd;
pic_dir = fullfile(repo_root, 'Manuscript', 'Pic');
if ~exist(pic_dir, 'dir')
    mkdir(pic_dir);
end

parent_etc = fileparts(repo_root);
backup74_root = "";
cand = dir(fullfile(parent_etc, '*ETC7.4*'));
for i = 1:numel(cand)
    if cand(i).isdir && ~strcmpi(cand(i).name, 'ETC7.4')
        backup74_root = string(fullfile(parent_etc, cand(i).name));
        break;
    end
end
assert(strlength(backup74_root) > 0, 'Backup ETC7.4 directory not found under: %s', parent_etc);

out_74 = fullfile(repo_root, 'output');
out_74_bak = fullfile(backup74_root, 'output');
roots = {out_74, out_74_bak}; % local first, backup second (backup is read-only)

% ---------------- A2 fixed-intensity point dirs (for Figure 8 panels) ----------------
dir_ttc_pi_point  = pick_best_dir(roots, {'*TTC_PI_0.35_Cyber_Attack_Close_Trans_Static', '*TTC_0.35_Cyber_Attack_Close_Trans_Static'});
dir_etc_pi_point  = pick_best_dir(roots, {'*Static_ETC_PI_0.35_Cyber_Attack_Close_Trans_Static', '*Static_ETC_0.35_Cyber_Attack_Close_Trans_Static'});
dir_ttc_adp_point = pick_best_dir(roots, {'*TTC_ADP_0.35_Cyber_Attack_Close_Trans_Static'});
dir_etc_adp_point = pick_best_dir(roots, {'*Static_ETC_ADP_0.35_Cyber_Attack_Close_Trans_Static'});

must_dirs = {dir_ttc_pi_point, dir_etc_pi_point, dir_ttc_adp_point, dir_etc_adp_point};
for i = 1:numel(must_dirs)
    assert(exist(must_dirs{i}, 'dir') == 7, 'Missing directory: %s', must_dirs{i});
end

% ---------------- A2 bin dirs (for Figure 11 and multi-intensity panels) ----------------
bin_labels = {'0-0.1','0.1-0.2','0.2-0.3','0.3-0.4','0.4-0.5','0.5-0.6'};
n_bins = numel(bin_labels);
x0 = (1:n_bins)';

dirs_ttc_pi  = cell(n_bins,1);
dirs_etc_pi  = cell(n_bins,1);
dirs_ttc_adp = cell(n_bins,1);
dirs_etc_adp = cell(n_bins,1);

for i = 1:n_bins
    hi = sprintf('0.%d0', i);
    hs = sprintf('0.%d', i);
    dirs_ttc_pi{i} = pick_best_dir(roots, { ...
        ['*TTC_PI_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_PI_', hs, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_', hs, '_Cyber_Attack_Close_Trans_Static'] ...
    });
    dirs_etc_pi{i} = pick_best_dir(roots, { ...
        ['*Static_ETC_PI_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_PI_', hs, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_', hs, '_Cyber_Attack_Close_Trans_Static'] ...
    });
    dirs_ttc_adp{i} = pick_best_dir(roots, { ...
        ['*TTC_ADP_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_ADP_', hs, '_Cyber_Attack_Close_Trans_Static'] ...
    });
    dirs_etc_adp{i} = pick_best_dir(roots, { ...
        ['*Static_ETC_ADP_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_ADP_', hs, '_Cyber_Attack_Close_Trans_Static'] ...
    });
end

for i = 1:n_bins
    assert(exist(dirs_ttc_pi{i},  'dir') == 7, 'Missing A2 TTC+PI bin dir: %s', dirs_ttc_pi{i});
    assert(exist(dirs_etc_pi{i},  'dir') == 7, 'Missing A2 ETC+PI bin dir: %s', dirs_etc_pi{i});
    assert(exist(dirs_ttc_adp{i}, 'dir') == 7, 'Missing A2 TTC+ADP bin dir: %s', dirs_ttc_adp{i});
    assert(exist(dirs_etc_adp{i}, 'dir') == 7, 'Missing A2 ETC+ADP bin dir: %s', dirs_etc_adp{i});
end

% ---------------- Figure 8 panels: no top titles, ADP split by convergence ----------------
c_ttc_pi  = [0.20 0.45 0.70];
c_etc_pi  = [0.93 0.40 0.10];
c_ttc_adp = [0.55 0.25 0.75];
c_etc_adp = [0.90 0.20 0.70];

plot_meanvar_panel(dir_ttc_pi_point,  fullfile(pic_dir, 'A2_region1_meanvar_TTC.png'),     'TTC+PI',  c_ttc_pi,  true);
plot_meanvar_panel(dir_etc_pi_point,  fullfile(pic_dir, 'A2_region1_meanvar_ETC.png'),     'ETC+PI',  c_etc_pi,  true);
plot_meanvar_panel(dir_ttc_adp_point, fullfile(pic_dir, 'A2_region1_meanvar_TTC_ADP.png'), 'TTC+ADP', c_ttc_adp, true);
plot_meanvar_panel(dir_etc_adp_point, fullfile(pic_dir, 'A2_region1_meanvar_ADP.png'),     'ETC+ADP', c_etc_adp, true);

% ---------------- Multi-intensity panels (optional, slower) ----------------
RUN_MULTI_INTENSITY = false;
if RUN_MULTI_INTENSITY
    plot_mean_variance_multi(dirs_ttc_pi, 'n1', ...
        'Title', '', ...
        'SavePath', fullfile(pic_dir, '20260117_152958_TTC_multi_intensity_n1.png'), ...
        'XLim', [0 3e4], 'YLim', [2800 5500]);

    plot_mean_variance_multi(dirs_etc_pi, 'n1', ...
        'Title', '', ...
        'SavePath', fullfile(pic_dir, '20260117_142942_Static_ETC_multi_intensity_n1.png'), ...
        'XLim', [0 3e4], 'YLim', [2800 5500]);

    plot_mean_variance_multi(dirs_ttc_adp, 'n1', ...
        'Title', '', ...
        'SavePath', fullfile(pic_dir, 'TTC_ADP_multi_intensity_n1.png'), ...
        'XLim', [0 3e4], 'YLim', [2800 5500]);

    plot_mean_variance_multi(dirs_etc_adp, 'n1', ...
        'Title', '', ...
        'SavePath', fullfile(pic_dir, 'ADP_multi_intensity_n1.png'), ...
        'XLim', [0 3e4], 'YLim', [2800 5500]);
end

% ---------------- Figure 11: add TTC+ADP on normalized panel ----------------
I_ttc_pi  = cell(n_bins,1);
I_etc_pi  = cell(n_bins,1);
I_ttc_adp = cell(n_bins,1);
I_etc_adp = cell(n_bins,1);
N_ttc_pi  = cell(n_bins,1);
N_etc_pi  = cell(n_bins,1);
N_ttc_adp = cell(n_bins,1);
N_etc_adp = cell(n_bins,1);

for i = 1:n_bins
    I_ttc_pi{i}  = read_metric_vector(dirs_ttc_pi{i},  'Ieff_all_bits');
    I_etc_pi{i}  = read_metric_vector(dirs_etc_pi{i},  'Ieff_all_bits');
    I_ttc_adp{i} = read_metric_vector(dirs_ttc_adp{i}, 'Ieff_all_bits');
    I_etc_adp{i} = read_metric_vector(dirs_etc_adp{i}, 'Ieff_all_bits');

    base_ttc = median(I_ttc_pi{i}, 'omitnan');
    if ~isfinite(base_ttc) || base_ttc <= 0
        base_ttc = 1;
    end
    N_ttc_pi{i}  = I_ttc_pi{i}  ./ base_ttc;
    N_etc_pi{i}  = I_etc_pi{i}  ./ base_ttc;
    N_ttc_adp{i} = I_ttc_adp{i} ./ base_ttc;
    N_etc_adp{i} = I_etc_adp{i} ./ base_ttc;
end

fig = figure('Color', 'w', 'Position', [90 90 1650 650]);
tiledlayout(fig, 1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

% Left panel: normalized (TTC+PI, ETC+PI, TTC+ADP, ETC+ADP)
axL = nexttile;
hold(axL, 'on');
grid(axL, 'on');
axL.GridAlpha = 0.10;
set(axL, 'FontName', 'Times New Roman', 'FontSize', 12, 'LineWidth', 1.0, 'TickDir', 'out');
set(axL, 'YScale', 'log');
set(axL, 'XTick', x0, 'XTickLabel', bin_labels);
xlim(axL, [0.4, n_bins + 0.6]);
ylim(axL, [0.055, 1.05]);
yline(axL, 1, '--', 'Color', [0.25 0.25 0.25], 'LineWidth', 1.1, 'HandleVisibility', 'off');
xlabel(axL, 'Attack probability bin');
ylabel(axL, 'Normalized info I / median(I^{TTC}_{bin})');

w0 = 0.30;
w_ttc    = w0 * 1.24;
w_ttcadp = w0 * 1.04;
w_etc    = w0 * 0.86;
w_etcadp = w0 * 0.68;

for i = 1:n_bins
    draw_box(axL, x0(i), N_ttc_pi{i},  c_ttc_pi,  w_ttc,    0.10);
    draw_box(axL, x0(i), N_ttc_adp{i}, c_ttc_adp, w_ttcadp, 0.10);
    draw_box(axL, x0(i), N_etc_pi{i},  c_etc_pi,  w_etc,    0.10);
    draw_box(axL, x0(i), N_etc_adp{i}, [0.20 0.65 0.30], w_etcadp, 0.10);
end

hL1 = plot(axL, x0, cellfun(@(v)median(v,'omitnan'), N_ttc_pi),  '-o', 'Color', c_ttc_pi,  'LineWidth', 1.5, 'MarkerFaceColor', 'w',        'MarkerSize', 6, 'DisplayName', 'TTC+PI median');
hL2 = plot(axL, x0, cellfun(@(v)median(v,'omitnan'), N_etc_pi),  '-s', 'Color', c_etc_pi,  'LineWidth', 1.5, 'MarkerFaceColor', c_etc_pi,   'MarkerEdgeColor', 'k', 'MarkerSize', 6, 'DisplayName', 'ETC+PI median');
hL3 = plot(axL, x0, cellfun(@(v)median(v,'omitnan'), N_ttc_adp), '-p', 'Color', c_ttc_adp, 'LineWidth', 1.5, 'MarkerFaceColor', c_ttc_adp,  'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'DisplayName', 'TTC+ADP median');
hL4 = plot(axL, x0, cellfun(@(v)median(v,'omitnan'), N_etc_adp), '-^', 'Color', [0.20 0.65 0.30], 'LineWidth', 1.5, 'MarkerFaceColor', [0.20 0.65 0.30], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'DisplayName', 'ETC+ADP median');
legend(axL, [hL1 hL2 hL3 hL4], 'Location', 'northeast', 'Box', 'off');

% Right panel: absolute ETC-family (ETC+PI and ETC+ADP)
axR = nexttile;
hold(axR, 'on');
grid(axR, 'on');
axR.GridAlpha = 0.10;
set(axR, 'FontName', 'Times New Roman', 'FontSize', 12, 'LineWidth', 1.0, 'TickDir', 'out');
set(axR, 'XTick', x0, 'XTickLabel', bin_labels);
xlim(axR, [0.4, n_bins + 0.95]);
xlabel(axR, 'Attack probability bin');
ylabel(axR, 'Information I_{eff} (bits)');

w1 = w0 * 1.06;
w2 = w0 * 0.86;
for i = 1:n_bins
    draw_box(axR, x0(i), I_etc_pi{i},  c_etc_pi,  w1, 0.10);
    draw_box(axR, x0(i), I_etc_adp{i}, [0.20 0.65 0.30], w2, 0.10);
end
mR1 = cellfun(@(v)median(v,'omitnan'), I_etc_pi);
mR2 = cellfun(@(v)median(v,'omitnan'), I_etc_adp);
plot(axR, x0, mR1, '-s', 'Color', c_etc_pi, 'LineWidth', 1.5, 'MarkerFaceColor', c_etc_pi, 'MarkerEdgeColor', 'k', 'MarkerSize', 6, 'DisplayName', 'ETC+PI median');
plot(axR, x0, mR2, '-^', 'Color', [0.20 0.65 0.30], 'LineWidth', 1.5, 'MarkerFaceColor', [0.20 0.65 0.30], 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'DisplayName', 'ETC+ADP median');
poolR = [vertcat(I_etc_pi{:}); vertcat(I_etc_adp{:})];
poolR = poolR(isfinite(poolR) & poolR > 0);
if isempty(poolR)
    ylim(axR, [1 2]);
else
    ylo = min(poolR);
    yhi = max(poolR);
    if yhi <= ylo
        yhi = ylo + 1;
    end
    pad = 0.08 * (yhi - ylo);
    ylim(axR, [max(1, ylo - pad), yhi + pad]);
end
add_tail_labels(axR, x0(end), ...
    [mR1(end), mR2(end)], ...
    {'ETC+PI median', 'ETC+ADP median'}, ...
    {c_etc_pi, [0.20 0.65 0.30]});

exportgraphics(fig, fullfile(pic_dir, 'A2_Exposure_TTC_ETC_and_Zoom.png'), 'Resolution', 300);
close(fig);

fprintf('\n[OK] A2 figure assets refreshed for issues 6-8.\n');

function plot_meanvar_panel(scene_dir, save_path, label_text, line_color, split_conv)
    [t, M, run_ids] = load_series_matrix(scene_dir, 'n1');
    assert(~isempty(t) && ~isempty(M), 'No valid run matrix in: %s', scene_dir);

    fig = figure('Color', 'w', 'Position', [80 80 960 680]);
    ax = axes(fig); %#ok<LAXES>
    if isprop(ax, 'Toolbar') && ~isempty(ax.Toolbar)
        ax.Toolbar.Visible = 'off';
    end
    hold(ax, 'on');
    grid(ax, 'on');
    box(ax, 'on');
    set(ax, 'LooseInset', [0 0 0 0], 'FontName', 'Times New Roman', 'FontSize', 12, 'LineWidth', 1.0);
    xlim(ax, [0, 3e4]);
    ylim(ax, [2800, 5500]);
    xlabel(ax, 'Time (steps)');
    ylabel(ax, 'n1');

    if ~split_conv
        mu = mean(M, 2, 'omitnan');
        sg = std(M, 0, 2, 'omitnan');
        fill(ax, [t; flipud(t)], [mu + sg; flipud(mu - sg)], line_color, ...
            'FaceAlpha', 0.14, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        h = plot(ax, t, mu, '-', 'Color', line_color, 'LineWidth', 2.0, 'DisplayName', label_text);
        legend(ax, h, 'Location', 'northeast', 'Box', 'on', 'Interpreter', 'none');
    else
        conv_flags = read_conv_flags(scene_dir, run_ids);
        idx_conv = (conv_flags == 1);
        idx_non  = (conv_flags == 0);

        hs = gobjects(0);
        ls = {};

        if any(idx_conv)
            mu_c = mean(M(:, idx_conv), 2, 'omitnan');
            sg_c = std(M(:, idx_conv), 0, 2, 'omitnan');
            fill(ax, [t; flipud(t)], [mu_c + sg_c; flipud(mu_c - sg_c)], line_color, ...
                'FaceAlpha', 0.16, 'EdgeColor', 'none', 'HandleVisibility', 'off');
            h_c = plot(ax, t, mu_c, '-', 'Color', line_color, 'LineWidth', 2.0);
            hs(end+1) = h_c; %#ok<AGROW>
            ls{end+1} = sprintf('%s converged', label_text); %#ok<AGROW>
        end

        c_non = min(1, 0.55 * line_color + 0.45);
        if any(idx_non)
            mu_n = mean(M(:, idx_non), 2, 'omitnan');
            sg_n = std(M(:, idx_non), 0, 2, 'omitnan');
            fill(ax, [t; flipud(t)], [mu_n + sg_n; flipud(mu_n - sg_n)], c_non, ...
                'FaceAlpha', 0.18, 'EdgeColor', 'none', 'HandleVisibility', 'off');
            h_n = plot(ax, t, mu_n, '--', 'Color', c_non, 'LineWidth', 2.0);
            hs(end+1) = h_n; %#ok<AGROW>
            ls{end+1} = sprintf('%s non-converged', label_text); %#ok<AGROW>
        end

        if isempty(hs)
            mu = mean(M, 2, 'omitnan');
            sg = std(M, 0, 2, 'omitnan');
            fill(ax, [t; flipud(t)], [mu + sg; flipud(mu - sg)], line_color, ...
                'FaceAlpha', 0.14, 'EdgeColor', 'none', 'HandleVisibility', 'off');
            h = plot(ax, t, mu, '-', 'Color', line_color, 'LineWidth', 2.0, 'DisplayName', label_text);
            legend(ax, h, 'Location', 'northeast', 'Box', 'on', 'Interpreter', 'none');
        else
            legend(ax, hs, ls, 'Location', 'northeast', 'Box', 'on', 'Interpreter', 'none');
        end
    end

    exportgraphics(fig, save_path, 'Resolution', 300);
    close(fig);
end

function [t_ref, data_mat, run_ids] = load_series_matrix(scene_dir, col_name)
    files = dir(fullfile(scene_dir, '*.csv'));
    names = {files.name};
    is_num = ~cellfun(@isempty, regexp(names, '^\d+\.csv$', 'once'));
    files = files(is_num);
    if isempty(files)
        t_ref = [];
        data_mat = [];
        run_ids = [];
        return;
    end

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

function vals = read_metric_vector(scene_dir, col_name)
    csv_path = fullfile(scene_dir, 'summary', 'metrics_summary.csv');
    assert(isfile(csv_path), 'Missing metrics summary: %s', csv_path);
    T = readtable(csv_path);
    keep = true(height(T), 1);
    if ismember('run', T.Properties.VariableNames)
        keep = keep & (T.run > 0);
    end
    if ismember('csv_path', T.Properties.VariableNames)
        keep = keep & ~strcmpi(string(T.csv_path), "MEAN");
    end
    vals = double(T.(col_name)(keep));
    vals = vals(isfinite(vals) & vals > 0);
end

function draw_box(ax, xc, y, color, w, alpha_val)
    y = y(isfinite(y) & y > 0);
    if numel(y) < 2
        return;
    end
    q1 = quantile_no_toolbox(y, 0.25);
    q2 = quantile_no_toolbox(y, 0.50);
    q3 = quantile_no_toolbox(y, 0.75);
    iqr_v = q3 - q1;

    xL = xc - w/2;
    xR = xc + w/2;
    patch(ax, [xL xR xR xL], [q1 q1 q3 q3], color, ...
        'FaceAlpha', alpha_val, 'EdgeColor', color, 'LineWidth', 1.1, 'HandleVisibility', 'off');
    plot(ax, [xL xR], [q2 q2], '-', 'Color', color, 'LineWidth', 1.2, 'HandleVisibility', 'off');

    low_fence = q1 - 1.5 * iqr_v;
    high_fence = q3 + 1.5 * iqr_v;
    ys = sort(y(:));
    wlow = min(ys(ys >= low_fence));
    whi  = max(ys(ys <= high_fence));
    if isempty(wlow), wlow = ys(1); end
    if isempty(whi), whi = ys(end); end
    capw = 0.55 * w;
    lc = color + (1 - color) * 0.15;
    plot(ax, [xc xc], [q3 whi], '-', 'Color', lc, 'LineWidth', 1.0, 'HandleVisibility', 'off');
    plot(ax, [xc xc], [q1 wlow], '-', 'Color', lc, 'LineWidth', 1.0, 'HandleVisibility', 'off');
    plot(ax, [xc - capw/2, xc + capw/2], [whi whi], '-', 'Color', lc, 'LineWidth', 1.0, 'HandleVisibility', 'off');
    plot(ax, [xc - capw/2, xc + capw/2], [wlow wlow], '-', 'Color', lc, 'LineWidth', 1.0, 'HandleVisibility', 'off');
end

function add_tail_labels(ax, x_end, y_vals, labels, colors)
    n = numel(labels);
    if n == 0
        return;
    end
    y_vals = y_vals(:);
    y_lim = ylim(ax);
    yr = max(eps, y_lim(2) - y_lim(1));
    min_gap = 0.035 * yr;

    [ys, ord] = sort(y_vals, 'ascend');
    ys_adj = ys;
    for i = 2:n
        if ys_adj(i) - ys_adj(i-1) < min_gap
            ys_adj(i) = ys_adj(i-1) + min_gap;
        end
    end
    overflow = ys_adj(end) - (y_lim(2) - 0.02 * yr);
    if overflow > 0
        ys_adj = ys_adj - overflow;
    end
    underflow = (y_lim(1) + 0.02 * yr) - ys_adj(1);
    if underflow > 0
        ys_adj = ys_adj + underflow;
    end

    y_adj = zeros(size(y_vals));
    y_adj(ord) = ys_adj;

    x_lim = xlim(ax);
    x_text = min(x_lim(2) - 0.04, x_end + 0.13);
    x_join = x_text - 0.02;

    for i = 1:n
        c = colors{i};
        plot(ax, [x_end, x_join], [y_vals(i), y_adj(i)], '-', ...
            'Color', c, 'LineWidth', 0.9, 'HandleVisibility', 'off');
        text(ax, x_text, y_adj(i), labels{i}, ...
            'Color', c, ...
            'FontName', 'Times New Roman', ...
            'FontSize', 10, ...
            'Interpreter', 'none', ...
            'HorizontalAlignment', 'left', ...
            'VerticalAlignment', 'middle', ...
            'Clipping', 'on');
    end
end

function q = quantile_no_toolbox(x, p)
    x = sort(x(:));
    n = numel(x);
    if n == 0
        q = NaN;
        return;
    end
    if p <= 0
        q = x(1);
        return;
    end
    if p >= 1
        q = x(end);
        return;
    end
    pos = 1 + (n - 1) * p;
    lo = floor(pos);
    hi = ceil(pos);
    if lo == hi
        q = x(lo);
    else
        w = pos - lo;
        q = (1 - w) * x(lo) + w * x(hi);
    end
end

function best_dir = pick_best_dir(roots, patterns)
    cands = struct('path', {}, 'runs', {}, 'datenum', {});
    for r = 1:numel(roots)
        root = roots{r};
        if exist(root, 'dir') ~= 7
            continue;
        end
        for p = 1:numel(patterns)
            d = dir(fullfile(root, patterns{p}));
            for k = 1:numel(d)
                if ~d(k).isdir
                    continue;
                end
                scene = fullfile(d(k).folder, d(k).name);
                [ok, nruns] = get_run_count(scene);
                if ~ok
                    continue;
                end
                cands(end+1).path = scene; %#ok<AGROW>
                cands(end).runs = nruns;
                cands(end).datenum = d(k).datenum;
            end
        end
    end

    assert(~isempty(cands), 'No matching scene dir found for patterns: %s', strjoin(patterns, ', '));

    runs = [cands.runs]';
    tms  = [cands.datenum]';
    [~, idx] = sortrows([runs, tms], [-1, -2]); % prefer more runs, then newer
    best_dir = cands(idx(1)).path;
end

function [ok, nruns] = get_run_count(scene_dir)
    ok = false;
    nruns = 0;
    sm = fullfile(scene_dir, 'summary', 'metrics_summary.csv');
    if ~isfile(sm)
        return;
    end
    try
        T = readtable(sm);
        if ~ismember('run', T.Properties.VariableNames)
            return;
        end
        nruns = sum(T.run > 0);
        ok = (nruns > 0);
    catch
        ok = false;
        nruns = 0;
    end
end
