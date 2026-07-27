clc;
close all;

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
backup_files_root = char(backup74_root); % backup root contains point csv/json files directly

% ---------- Figure 5 data sources ----------
dir_base_ttc_pi = pick_best_dir(roots, { ...
    '*TTC_PI_0.00_None_Close_Trans_Static', ...
    '*TTC_0.00_None_Close_Trans_Static' ...
});
dir_ttc_pi = pick_best_dir(roots, { ...
    '*TTC_PI_0.35_Information_Loss_Close_Trans_Static', ...
    '*TTC_0.35_Information_Loss_Close_Trans_Static' ...
});

dir_base_etc_pi = pick_best_dir(roots, { ...
    '*Static_ETC_PI_0.00_None_Close_Trans_Static', ...
    '*Static_ETC_0.00_None_Close_Trans_Static' ...
});
dir_etc_pi = pick_best_dir(roots, { ...
    '*Static_ETC_PI_0.35_Information_Loss_Close_Trans_Static', ...
    '*Static_ETC_0.35_Information_Loss_Close_Trans_Static' ...
});
dir_etc_pi_l = pick_best_dir(roots, { ...
    '*Static_ETC_PI_0.35_Information_Loss_Open_Trans_Static', ...
    '*Static_ETC_0.35_Information_Loss_Open_Trans_Static' ...
});

dir_base_etc_adp = pick_best_dir(roots, {'*Static_ETC_ADP_0.00_None_Close_Trans_Static'});
dir_etc_adp = pick_best_dir(roots, {'*Static_ETC_ADP_0.35_Information_Loss_Close_Trans_Static'});
dir_etc_adp_l = pick_best_dir(roots, {'*Static_ETC_ADP_0.35_Information_Loss_Open_Trans_Static'});

dir_base_ttc_adp = pick_best_dir(roots, {'*TTC_ADP_0.00_None_Close_Trans_Static'});
dir_ttc_adp = pick_best_dir(roots, {'*TTC_ADP_0.35_Information_Loss_Close_Trans_Static'});

file_base_ttc_pi  = fullfile(dir_base_ttc_pi, '1.csv');
file_ttc_pi_local  = fullfile(dir_ttc_pi, '1.csv');
file_base_etc_pi   = fullfile(dir_base_etc_pi, '1.csv');
file_etc_pi_local  = fullfile(dir_etc_pi, '1.csv');
file_etc_pi_l_local= fullfile(dir_etc_pi_l, '1.csv');
file_base_etc_adp = fullfile(dir_base_etc_adp, '1.csv');
file_etc_adp_local = fullfile(dir_etc_adp, '1.csv');
file_etc_adp_l_local = fullfile(dir_etc_adp_l, '1.csv');
file_base_ttc_adp = fullfile(dir_base_ttc_adp, '1.csv');
file_ttc_adp      = fullfile(dir_ttc_adp, '1.csv');

% For A1 fixed-point (Table 3 / Figure 5), prioritize backup fixed-0.35 csvs
% when available, because they are exact-point records in manuscript history.
file_ttc_pi = pick_backup_or_local_csv(backup_files_root, ...
    {'*TTC_PI_0.35_Information_Loss_Close_Trans_Static.csv'}, file_ttc_pi_local);
file_etc_pi = pick_backup_or_local_csv(backup_files_root, ...
    {'*Static_ETC_PI_0.35_Information_Loss_Close_Trans_Static.csv'}, file_etc_pi_local);
file_etc_pi_l = pick_backup_or_local_csv(backup_files_root, ...
    {'*Static_ETC_PI_0.35_Information_Loss_Open_Trans_Static.csv'}, file_etc_pi_l_local);
file_etc_adp = pick_backup_or_local_csv(backup_files_root, ...
    {'*Static_ETC_ADP_0.35_Information_Loss_Close_Trans_Static.csv'}, file_etc_adp_local);
file_etc_adp_l = pick_backup_or_local_csv(backup_files_root, ...
    {'*Static_ETC_ADP_0.35_Information_Loss_Open_Trans_Static.csv'}, file_etc_adp_l_local);

required_files = { ...
    file_base_ttc_pi, file_ttc_pi, ...
    file_base_etc_pi, file_etc_pi, file_etc_pi_l, ...
    file_base_etc_adp, file_etc_adp, file_etc_adp_l, ...
    file_base_ttc_adp, file_ttc_adp ...
};
for i = 1:numel(required_files)
    assert(isfile(required_files{i}), 'Missing file: %s', required_files{i});
end

T_base_ttc_pi  = readtable(file_base_ttc_pi);
T_ttc_pi       = readtable(file_ttc_pi);
T_base_etc_pi  = readtable(file_base_etc_pi);
T_etc_pi       = readtable(file_etc_pi);
T_etc_pi_l     = readtable(file_etc_pi_l);
T_base_etc_adp = readtable(file_base_etc_adp);
T_etc_adp      = readtable(file_etc_adp);
T_etc_adp_l    = readtable(file_etc_adp_l);
T_base_ttc_adp = readtable(file_base_ttc_adp);
T_ttc_adp      = readtable(file_ttc_adp);

tabs_all = { ...
    T_base_ttc_pi, T_ttc_pi, ...
    T_base_etc_pi, T_etc_pi, T_etc_pi_l, ...
    T_base_etc_adp, T_etc_adp, T_etc_adp_l, ...
    T_base_ttc_adp, T_ttc_adp ...
};
T_len = min(cellfun(@height, tabs_all));
for i = 1:numel(tabs_all)
    tabs_all{i} = tabs_all{i}(1:T_len, :);
end
[T_base_ttc_pi, T_ttc_pi, T_base_etc_pi, T_etc_pi, T_etc_pi_l, ...
 T_base_etc_adp, T_etc_adp, T_etc_adp_l, T_base_ttc_adp, T_ttc_adp] = tabs_all{:};

if all(cellfun(@(T) ismember('t', T.Properties.VariableNames), tabs_all))
    t0 = T_ttc_pi.t;
    time_ok = true;
    for i = 2:numel(tabs_all)
        if ~isequal(t0, tabs_all{i}.t)
            time_ok = false;
            break;
        end
    end
else
    time_ok = false;
end
if time_ok
    t = t0;
else
    t = (1:T_len)';
end

attack_tabs = {T_ttc_pi, T_etc_pi, T_etc_pi_l, T_ttc_adp, T_etc_adp, T_etc_adp_l};
info_any = false(T_len, 1);
for i = 1:numel(attack_tabs)
    if ismember('info_flag', attack_tabs{i}.Properties.VariableNames)
        info_any = info_any | logical(attack_tabs{i}.info_flag);
    end
end

names6 = { ...
    'TTC+PI', ...
    'ETC+PI', ...
    'ETC+PI+Luenberger', ...
    'TTC+ADP', ...
    'ETC+ADP', ...
    'ETC+ADP+Luenberger' ...
};
colors6 = { ...
    [0.90 0.10 0.10], ... % TTC+PI
    [0.10 0.20 0.90], ... % ETC+PI
    [0.15 0.65 0.20], ... % ETC+PI+L
    [0.55 0.25 0.75], ... % TTC+ADP
    [0.90 0.20 0.70], ... % ETC+ADP
    [0.00 0.75 0.80]  ... % ETC+ADP+L
};

% ---------- Figure 5a: raw accumulation ----------
y_raw = { ...
    T_ttc_pi.n1, ...
    T_etc_pi.n1, ...
    T_etc_pi_l.n1, ...
    T_ttc_adp.n1, ...
    T_etc_adp.n1, ...
    T_etc_adp_l.n1 ...
};
y_pool = vertcat(y_raw{:});
y_lb = min(y_pool);
y_ub = max(y_pool);
if y_lb == y_ub
    y_ub = y_lb + 1;
end
ypad = 0.05 * (y_ub - y_lb);
y_lb = y_lb - ypad;
y_ub = y_ub + ypad;

fig1 = figure('Color', 'w', 'Position', [80 80 960 680]);
ax1 = axes(fig1); %#ok<LAXES>
hold(ax1, 'on');
grid(ax1, 'on');
box(ax1, 'on');
set(ax1, 'LooseInset', [0 0 0 0], 'FontName', 'Times New Roman', 'FontSize', 12, 'LineWidth', 1.0);
xlim(ax1, [t(1), t(end)]);
ylim(ax1, [y_lb, y_ub]);

h_patch1 = draw_info_patch(ax1, t, info_any, y_lb, y_ub, [0.70 0.70 1.00], 0.30, 'Information Loss');
h_raw = gobjects(1, 6);
for i = 1:6
    h_raw(i) = plot(ax1, t, y_raw{i}, '-', 'Color', colors6{i}, 'LineWidth', 1.8, 'DisplayName', names6{i});
end
xlabel(ax1, 'Time step');
ylabel(ax1, 'n_1 [veh]');
legend(ax1, [h_raw, h_patch1], [names6, {'Information Loss'}], 'Location', 'northeast', 'Box', 'on');
exportgraphics(fig1, fullfile(pic_dir, 'A1_region1_true_accum.png'), 'Resolution', 300);
close(fig1);

% ---------- Figure 5b: deviation ----------
dev1 = T_ttc_pi.n1   - T_base_ttc_pi.n1;
dev2 = T_etc_pi.n1   - T_base_etc_pi.n1;
dev3 = T_etc_pi_l.n1 - T_base_etc_pi.n1;
dev4 = T_ttc_adp.n1  - T_base_ttc_adp.n1;
dev5 = T_etc_adp.n1  - T_base_etc_adp.n1;
dev6 = T_etc_adp_l.n1- T_base_etc_adp.n1;
y_dev = {dev1, dev2, dev3, dev4, dev5, dev6};
y_pool_dev = vertcat(y_dev{:}, zeros(T_len,1));
y_lb_d = min(y_pool_dev);
y_ub_d = max(y_pool_dev);
if y_lb_d == y_ub_d
    y_ub_d = y_lb_d + 1;
end
ypad_d = 0.05 * (y_ub_d - y_lb_d);
y_lb_d = y_lb_d - ypad_d;
y_ub_d = y_ub_d + ypad_d;

fig2 = figure('Color', 'w', 'Position', [80 80 960 680]);
ax2 = axes(fig2); %#ok<LAXES>
hold(ax2, 'on');
grid(ax2, 'on');
box(ax2, 'on');
set(ax2, 'LooseInset', [0 0 0 0], 'FontName', 'Times New Roman', 'FontSize', 12, 'LineWidth', 1.0);
xlim(ax2, [t(1), t(end)]);
ylim(ax2, [y_lb_d, y_ub_d]);

h_patch2 = draw_info_patch(ax2, t, info_any, y_lb_d, y_ub_d, [0.70 0.70 1.00], 0.30, 'Information Loss');
h0 = plot(ax2, t, zeros(T_len,1), 'k-', 'LineWidth', 1.5, 'DisplayName', 'Baseline (=0)');
h_dev = gobjects(1, 6);
for i = 1:6
    h_dev(i) = plot(ax2, t, y_dev{i}, '-', 'Color', colors6{i}, 'LineWidth', 1.8, 'DisplayName', names6{i});
end
xlabel(ax2, 'Time step');
ylabel(ax2, '\Delta n_1 relative to baseline [veh]');
legend(ax2, [h0, h_dev, h_patch2], [{'Baseline (=0)'}, names6, {'Information Loss'}], 'Location', 'southeast', 'Box', 'on');
exportgraphics(fig2, fullfile(pic_dir, 'A1_region1_dev_accum.png'), 'Resolution', 300);
close(fig2);

% ---------- Figure 7: A1 information requirement with TTC+ADP ----------
bin_labels = {'0-0.1','0.1-0.2','0.2-0.3','0.3-0.4','0.4-0.5','0.5-0.6'};

n_bins = numel(bin_labels);
x0 = (1:n_bins)';

dirs_ttc_pi    = cell(n_bins, 1);
dirs_etc_pi    = cell(n_bins, 1);
dirs_etc_pi_l  = cell(n_bins, 1);
dirs_ttc_adp   = cell(n_bins, 1);
dirs_etc_adp   = cell(n_bins, 1);
dirs_etc_adp_l = cell(n_bins, 1);

for i = 1:n_bins
    hi = sprintf('0.%d0', i);
    hs = sprintf('0.%d', i);
    dirs_ttc_pi{i} = pick_best_dir(roots, { ...
        ['*TTC_PI_', hi, '_Information_Loss_Close_Trans_Static'], ...
        ['*TTC_PI_', hs, '_Information_Loss_Close_Trans_Static'], ...
        ['*TTC_', hi, '_Information_Loss_Close_Trans_Static'], ...
        ['*TTC_', hs, '_Information_Loss_Close_Trans_Static'] ...
    });
    dirs_etc_pi{i} = pick_best_dir(roots, { ...
        ['*Static_ETC_PI_', hi, '_Information_Loss_Close_Trans_Static'], ...
        ['*Static_ETC_PI_', hs, '_Information_Loss_Close_Trans_Static'], ...
        ['*Static_ETC_', hi, '_Information_Loss_Close_Trans_Static'], ...
        ['*Static_ETC_', hs, '_Information_Loss_Close_Trans_Static'] ...
    });
    dirs_etc_pi_l{i} = pick_best_dir(roots, { ...
        ['*Static_ETC_PI_', hi, '_Information_Loss_Open_Trans_Static'], ...
        ['*Static_ETC_PI_', hs, '_Information_Loss_Open_Trans_Static'], ...
        ['*Static_ETC_', hi, '_Information_Loss_Open_Trans_Static'], ...
        ['*Static_ETC_', hs, '_Information_Loss_Open_Trans_Static'] ...
    });
    dirs_ttc_adp{i} = pick_best_dir(roots, { ...
        ['*TTC_ADP_', hi, '_Information_Loss_Close_Trans_Static'], ...
        ['*TTC_ADP_', hs, '_Information_Loss_Close_Trans_Static'] ...
    });
    dirs_etc_adp{i} = pick_best_dir(roots, { ...
        ['*Static_ETC_ADP_', hi, '_Information_Loss_Close_Trans_Static'], ...
        ['*Static_ETC_ADP_', hs, '_Information_Loss_Close_Trans_Static'] ...
    });
    dirs_etc_adp_l{i} = pick_best_dir(roots, { ...
        ['*Static_ETC_ADP_', hi, '_Information_Loss_Open_Trans_Static'], ...
        ['*Static_ETC_ADP_', hs, '_Information_Loss_Open_Trans_Static'] ...
    });
end

I_ttc_pi    = cell(n_bins,1);
I_etc_pi    = cell(n_bins,1);
I_etc_pi_l  = cell(n_bins,1);
I_ttc_adp   = cell(n_bins,1);
I_etc_adp   = cell(n_bins,1);
I_etc_adp_l = cell(n_bins,1);

N_ttc_pi    = cell(n_bins,1);
N_etc_pi    = cell(n_bins,1);
N_etc_pi_l  = cell(n_bins,1);
N_ttc_adp   = cell(n_bins,1);
N_etc_adp   = cell(n_bins,1);
N_etc_adp_l = cell(n_bins,1);

for i = 1:n_bins
    I_ttc_pi{i}    = read_metric_vector(dirs_ttc_pi{i}, 'Ieff_all_bits');
    I_etc_pi{i}    = read_metric_vector(dirs_etc_pi{i}, 'Ieff_all_bits');
    I_etc_pi_l{i}  = read_metric_vector(dirs_etc_pi_l{i}, 'Ieff_all_bits');
    I_ttc_adp{i}   = read_metric_vector(dirs_ttc_adp{i}, 'Ieff_all_bits');
    I_etc_adp{i}   = read_metric_vector(dirs_etc_adp{i}, 'Ieff_all_bits');
    I_etc_adp_l{i} = read_metric_vector(dirs_etc_adp_l{i}, 'Ieff_all_bits');

    base_ttc = median(I_ttc_pi{i}, 'omitnan');
    if ~isfinite(base_ttc) || base_ttc <= 0
        base_ttc = 1;
    end

    N_ttc_pi{i}    = I_ttc_pi{i}    ./ base_ttc;
    N_etc_pi{i}    = I_etc_pi{i}    ./ base_ttc;
    N_etc_pi_l{i}  = I_etc_pi_l{i}  ./ base_ttc;
    N_ttc_adp{i}   = I_ttc_adp{i}   ./ base_ttc;
    N_etc_adp{i}   = I_etc_adp{i}   ./ base_ttc;
    N_etc_adp_l{i} = I_etc_adp_l{i} ./ base_ttc;
end

c_ttc_pi    = [0.20 0.45 0.70];
c_etc_pi    = [0.93 0.40 0.10];
c_etc_pi_l  = [0.20 0.65 0.30];
c_ttc_adp   = [0.65 0.35 0.85];
c_etc_adp   = [0.55 0.25 0.75];
c_etc_adp_l = [0.10 0.60 0.60];

fig3 = figure('Color', 'w', 'Position', [90 90 1650 650]);
tiledlayout(fig3, 1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

% Left panel (normalized, now with TTC+ADP)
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
w_ttc    = w0 * 1.26;
w_etc_l  = w0 * 1.10;
w_etc    = w0 * 0.94;
w_ttc_adp= w0 * 0.80;
w_adp_l  = w0 * 0.68;
w_adp    = w0 * 0.58;

for i = 1:n_bins
    draw_box(axL, x0(i), N_ttc_pi{i},    c_ttc_pi,    w_ttc,    0.10);
    draw_box(axL, x0(i), N_etc_pi_l{i},  c_etc_pi_l,  w_etc_l,  0.10);
    draw_box(axL, x0(i), N_etc_pi{i},    c_etc_pi,    w_etc,    0.10);
    draw_box(axL, x0(i), N_ttc_adp{i},   c_ttc_adp,   w_ttc_adp,0.10);
    draw_box(axL, x0(i), N_etc_adp_l{i}, c_etc_adp_l, w_adp_l,  0.10);
    draw_box(axL, x0(i), N_etc_adp{i},   c_etc_adp,   w_adp,    0.10);
end

hL1 = plot(axL, x0, cellfun(@(v)median(v,'omitnan'), N_ttc_pi),    '-o', 'Color', c_ttc_pi,    'LineWidth', 1.5, 'MarkerFaceColor', 'w',        'MarkerSize', 6, 'DisplayName', 'TTC+PI median');
hL2 = plot(axL, x0, cellfun(@(v)median(v,'omitnan'), N_etc_pi),    '-s', 'Color', c_etc_pi,    'LineWidth', 1.5, 'MarkerFaceColor', c_etc_pi,   'MarkerEdgeColor', 'k', 'MarkerSize', 6, 'DisplayName', 'ETC+PI median');
hL3 = plot(axL, x0, cellfun(@(v)median(v,'omitnan'), N_etc_pi_l),  '-^', 'Color', c_etc_pi_l,  'LineWidth', 1.5, 'MarkerFaceColor', c_etc_pi_l, 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'DisplayName', 'ETC+PI+Luenberger median');
hL4 = plot(axL, x0, cellfun(@(v)median(v,'omitnan'), N_ttc_adp),   '-p', 'Color', c_ttc_adp,   'LineWidth', 1.5, 'MarkerFaceColor', c_ttc_adp,  'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'DisplayName', 'TTC+ADP median');
hL5 = plot(axL, x0, cellfun(@(v)median(v,'omitnan'), N_etc_adp),   '-d', 'Color', c_etc_adp,   'LineWidth', 1.5, 'MarkerFaceColor', c_etc_adp,  'MarkerEdgeColor', 'k', 'MarkerSize', 6, 'DisplayName', 'ETC+ADP median');
hL6 = plot(axL, x0, cellfun(@(v)median(v,'omitnan'), N_etc_adp_l), '-v', 'Color', c_etc_adp_l, 'LineWidth', 1.5, 'MarkerFaceColor', c_etc_adp_l,'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'DisplayName', 'ETC+ADP+Luenberger median');
legend(axL, [hL1 hL2 hL3 hL4 hL5 hL6], 'Location', 'northeast', 'Box', 'off');

% Right panel (ETC-family absolute information)
axR = nexttile;
hold(axR, 'on');
grid(axR, 'on');
axR.GridAlpha = 0.10;
set(axR, 'FontName', 'Times New Roman', 'FontSize', 12, 'LineWidth', 1.0, 'TickDir', 'out');
set(axR, 'XTick', x0, 'XTickLabel', bin_labels);
xlim(axR, [0.4, n_bins + 0.95]);
xlabel(axR, 'Attack probability bin');
ylabel(axR, 'Information I_{eff} (bits)');

w1 = w0 * 1.10;
w2 = w0 * 0.92;
w3 = w0 * 0.76;
w4 = w0 * 0.62;
for i = 1:n_bins
    draw_box(axR, x0(i), I_etc_pi{i},    c_etc_pi,    w1, 0.10);
    draw_box(axR, x0(i), I_etc_pi_l{i},  c_etc_pi_l,  w2, 0.10);
    draw_box(axR, x0(i), I_etc_adp{i},   c_etc_adp,   w3, 0.10);
    draw_box(axR, x0(i), I_etc_adp_l{i}, c_etc_adp_l, w4, 0.10);
end
mR1 = cellfun(@(v)median(v,'omitnan'), I_etc_pi);
mR2 = cellfun(@(v)median(v,'omitnan'), I_etc_pi_l);
mR3 = cellfun(@(v)median(v,'omitnan'), I_etc_adp);
mR4 = cellfun(@(v)median(v,'omitnan'), I_etc_adp_l);
plot(axR, x0, mR1, '-s', 'Color', c_etc_pi,    'LineWidth', 1.5, 'MarkerFaceColor', c_etc_pi,   'MarkerEdgeColor', 'k', 'MarkerSize', 6, 'DisplayName', 'ETC+PI median');
plot(axR, x0, mR2, '-^', 'Color', c_etc_pi_l,  'LineWidth', 1.5, 'MarkerFaceColor', c_etc_pi_l, 'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'DisplayName', 'ETC+PI+L median');
plot(axR, x0, mR3, '-d', 'Color', c_etc_adp,   'LineWidth', 1.5, 'MarkerFaceColor', c_etc_adp,  'MarkerEdgeColor', 'k', 'MarkerSize', 6, 'DisplayName', 'ETC+ADP median');
plot(axR, x0, mR4, '-v', 'Color', c_etc_adp_l, 'LineWidth', 1.5, 'MarkerFaceColor', c_etc_adp_l,'MarkerEdgeColor', 'k', 'MarkerSize', 7, 'DisplayName', 'ETC+ADP+L median');
poolR = [vertcat(I_etc_pi{:}); vertcat(I_etc_pi_l{:}); vertcat(I_etc_adp{:}); vertcat(I_etc_adp_l{:})];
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
    [mR1(end), mR2(end), mR3(end), mR4(end)], ...
    {'ETC+PI median', 'ETC+PI+L median', 'ETC+ADP median', 'ETC+ADP+L median'}, ...
    {c_etc_pi, c_etc_pi_l, c_etc_adp, c_etc_adp_l});

exportgraphics(fig3, fullfile(pic_dir, 'A1_sensitivity_information.png'), 'Resolution', 300);
close(fig3);

% ---------- Table 4 TTC+ADP baseline check ----------
fprintf('\n=== A1 Table 4 check: TTC+ADP baseline and means ===\n');
for i = 1:n_bins
    meta_path = fullfile(dirs_ttc_adp{i}, '1_meta.json');
    assert(isfile(meta_path), 'Missing meta file: %s', meta_path);
    meta = jsondecode(fileread(meta_path));
    M = readtable(fullfile(dirs_ttc_adp{i}, 'summary', 'metrics_summary.csv'));
    mean_idx = find_mean_row(M);
    fprintf('bin %s | baseline=%s\n', bin_labels{i}, string(meta.baseline_csv_for_resilience));
    fprintf('  conv=%.2f, N_trig=%.2f, N_eff=%.2f, cost=%.3f, Ieff=%.1f, Iwaste=%.1f, Rloss=%.3f\n', ...
        M.converged(mean_idx), M.N_trig(mean_idx), M.N_eff(mean_idx), ...
        M.cost_tot_all(mean_idx), M.Ieff_all_bits(mean_idx), M.Iwaste_all_bits(mean_idx), M.Rloss_all(mean_idx));
end
fprintf('=== Done: Figure 5 and Figure 7 regenerated ===\n');

function h_patch = draw_info_patch(ax, t, info_any, y_lb, y_ub, c, alpha_val, display_name)
    h_patch = fill(ax, nan, nan, c, 'FaceAlpha', alpha_val, 'EdgeColor', 'none', 'DisplayName', display_name);
    if ~any(info_any)
        return;
    end
    starts = find(diff([false; info_any]) == 1);
    ends   = find(diff([info_any; false]) == -1);
    if numel(t) > 1
        dt_last = median(diff(double(t)));
        if ~isfinite(dt_last) || dt_last <= 0
            dt_last = 1;
        end
    else
        dt_last = 1;
    end
    for k = 1:numel(starts)
        i0 = starts(k);
        i1 = ends(k);
        t0 = t(i0);
        if i1 < numel(t)
            t1 = t(i1 + 1);
        else
            t1 = t(i1) + dt_last;
        end
        hp = fill(ax, [t0 t1 t1 t0], [y_lb y_lb y_ub y_ub], c, ...
            'FaceAlpha', alpha_val, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        if k == 1
            set(hp, 'HandleVisibility', 'on', 'DisplayName', display_name);
            h_patch = hp;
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

function idx = find_mean_row(T)
    idx = [];
    if ismember('csv_path', T.Properties.VariableNames)
        idx = find(strcmpi(string(T.csv_path), "MEAN"), 1, 'first');
    end
    if isempty(idx) && ismember('run', T.Properties.VariableNames)
        idx = find(T.run == 0, 1, 'first');
    end
    if isempty(idx)
        idx = height(T);
    end
end

function csv_path = pick_csv_near_attack(scene_dir, target_abs_attack)
    scene_dir = char(scene_dir);
    assert(exist(scene_dir, 'dir') == 7, 'Missing scene dir: %s', scene_dir);
    meta_files = dir(fullfile(scene_dir, '*_meta.json'));
    assert(~isempty(meta_files), 'No meta files found in: %s', scene_dir);

    best_idx = 1;
    best_gap = inf;
    for i = 1:numel(meta_files)
        meta_path = fullfile(scene_dir, meta_files(i).name);
        m = jsondecode(fileread(meta_path));
        if isfield(m, 'attack_strength_col') && ~isempty(m.attack_strength_col)
            a = abs(double(m.attack_strength_col));
        else
            a = NaN;
        end
        if isfinite(a)
            gap = abs(a - target_abs_attack);
        else
            gap = inf;
        end
        if gap < best_gap
            best_gap = gap;
            best_idx = i;
        end
    end

    tk = regexp(meta_files(best_idx).name, '^(\d+)_meta\.json$', 'tokens', 'once');
    assert(~isempty(tk), 'Unexpected meta file naming: %s', meta_files(best_idx).name);
    run_id = tk{1};
    csv_path = fullfile(scene_dir, [run_id, '.csv']);
    assert(isfile(csv_path), 'Missing csv for selected run: %s', csv_path);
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

function csv_path = pick_backup_or_local_csv(backup_root, backup_patterns, local_csv)
    csv_path = local_csv;
    if exist(local_csv, 'file') ~= 2
        csv_path = local_csv;
    end
    if exist(backup_root, 'dir') ~= 7
        return;
    end
    best = "";
    best_time = -inf;
    for i = 1:numel(backup_patterns)
        d = dir(fullfile(backup_root, backup_patterns{i}));
        for k = 1:numel(d)
            if d(k).isdir
                continue;
            end
            p = fullfile(d(k).folder, d(k).name);
            if d(k).datenum > best_time
                best = string(p);
                best_time = d(k).datenum;
            end
        end
    end
    if strlength(best) > 0 && isfile(best)
        csv_path = char(best);
    end
end
