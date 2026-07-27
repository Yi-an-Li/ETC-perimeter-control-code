function plot_info_bubble(scene_dirs_TTC, scene_dirs_ETC, varargin)
%PLOT_INFO_BUBBLE  Scheme A (clean log-scale, no x-offset)
%  x = attack probability bin center (or categorical index)
%  y = information (Ieff or Itot)
%  bubble size = N_eff (effective attacks)
%
%  Key improvements:
%   - single axis with log Y to show orders-of-magnitude cleanly
%   - no x-offset (TTC/ETC aligned on same bin)
%   - size mapping: power scaling + robust cap + wider size range
%   - size legend + per-bin ratio annotation TTC/ETC = ×k
%
% Each scene_dir contains:
%   <scene_dir>/summary/metrics_summary.csv
% Columns expected:
%   N_eff, Ieff_all_bits, (optional) Iwaste_all_bits
%
% Usage:
%   plot_info_bubble(scene_dirs_ttc, scene_dirs_etc, ...
%       'InfoMode','Itot', ...
%       'BinLabels', labels, ...
%       'BinCenters', [0.05 0.15 0.25 0.35 0.45 0.55], ...
%       'Title','Scheme A: Constrained exposure under ETC', ...
%       'SavePath', fullfile(pwd,'output','figure','xxx.png'), ...
%       'DPI', 250);

% ---------------- Parse options ----------------
p = inputParser;
addRequired(p, 'scene_dirs_TTC', @(x) iscell(x) || isstring(x) || ischar(x));
addRequired(p, 'scene_dirs_ETC', @(x) iscell(x) || isstring(x) || ischar(x));

addParameter(p, 'InfoMode', 'Ieff', @(s)ischar(s)||isstring(s));   % 'Ieff' or 'Itot'
addParameter(p, 'Stat', 'median', @(s)ischar(s)||isstring(s));     % 'median' or 'mean'
addParameter(p, 'BinLabels', {}, @(c)iscell(c) || isstring(c));
addParameter(p, 'BinCenters', [], @(v)isnumeric(v) && (isempty(v) || isvector(v)));

addParameter(p, 'Title', '', @(s)ischar(s)||isstring(s));
addParameter(p, 'SavePath', '', @(s)ischar(s)||isstring(s));
addParameter(p, 'DPI', 200, @(x)isnumeric(x)&&isscalar(x));

addParameter(p, 'YScale', 'log', @(s)ischar(s)||isstring(s));      % 'log' or 'linear'
addParameter(p, 'ConnectETC', true, @(x)islogical(x)&&isscalar(x));
addParameter(p, 'CollapseTTC', true, @(x)islogical(x)&&isscalar(x)); % "TTC one circle"
addParameter(p, 'ShowRatioText', true, @(x)islogical(x)&&isscalar(x));
addParameter(p, 'ShowSizeLegend', true, @(x)islogical(x)&&isscalar(x));

% bubble sizing
addParameter(p, 'BubbleMin', 60, @(x)isnumeric(x)&&isscalar(x));
addParameter(p, 'BubbleMax', 900, @(x)isnumeric(x)&&isscalar(x));     % make size visibly different
addParameter(p, 'SizeGamma', 0.85, @(x)isnumeric(x)&&isscalar(x));    % 1=linear, <1 expands small differences
addParameter(p, 'SizeCapQuantile', 0.95, @(x)isnumeric(x)&&isscalar(x) && x>0 && x<=1);

parse(p, scene_dirs_TTC, scene_dirs_ETC, varargin{:});
opt = p.Results;

infoMode = lower(char(opt.InfoMode));
statMode = lower(char(opt.Stat));
yscaleStr = lower(char(opt.YScale));

title_str = char(opt.Title);
savePath  = char(opt.SavePath);
dpi       = opt.DPI;

connectETC   = opt.ConnectETC;
collapseTTC  = opt.CollapseTTC;
showRatio    = opt.ShowRatioText;
showSizeLgd  = opt.ShowSizeLegend;

bMin = opt.BubbleMin;
bMax = opt.BubbleMax;
gamma = opt.SizeGamma;
capQ  = opt.SizeCapQuantile;

scene_dirs_TTC = normalize_dirs(scene_dirs_TTC);
scene_dirs_ETC = normalize_dirs(scene_dirs_ETC);

nT = numel(scene_dirs_TTC);
nE = numel(scene_dirs_ETC);
nBins = max(nT, nE);
if nT == 1 && nBins > 1, scene_dirs_TTC = repmat(scene_dirs_TTC, nBins, 1); end
if nE == 1 && nBins > 1, scene_dirs_ETC = repmat(scene_dirs_ETC, nBins, 1); end
if numel(scene_dirs_TTC) ~= nBins || numel(scene_dirs_ETC) ~= nBins
    error('scene_dirs_TTC 与 scene_dirs_ETC 数量必须一致，或其中一个为 1（自动复制）。');
end

% X
if isempty(opt.BinCenters)
    x = (1:nBins)';
    useNumericCenters = false;
else
    x = opt.BinCenters(:);
    if numel(x) ~= nBins
        error('BinCenters 数量 (%d) 必须与 bins 数量 (%d) 一致。', numel(x), nBins);
    end
    useNumericCenters = true;
end

% Labels
if isempty(opt.BinLabels)
    binLabels = cell(nBins,1);
    for i = 1:nBins
        binLabels{i} = stripFolderName(char(scene_dirs_ETC{i}));
    end
else
    binLabels = cellstr(opt.BinLabels);
    if numel(binLabels) ~= nBins
        error('BinLabels 数量 (%d) 必须与 bins 数量 (%d) 一致。', numel(binLabels), nBins);
    end
end

% Read data
Y_ttc = nan(nBins,1); S_ttc = nan(nBins,1);
Y_etc = nan(nBins,1); S_etc = nan(nBins,1);

for i = 1:nBins
    [Y_ttc(i), S_ttc(i)] = read_info_size(scene_dirs_TTC{i}, infoMode, statMode);
    [Y_etc(i), S_etc(i)] = read_info_size(scene_dirs_ETC{i}, infoMode, statMode);
end

% TTC collapsed
yTTC0 = stat_robust(Y_ttc, statMode);
sTTC0 = stat_robust(S_ttc, statMode);

% ---- size mapping (robust cap + power scaling) ----
S_all = [S_ttc(:); S_etc(:)];
S_all = S_all(isfinite(S_all) & ~isnan(S_all) & S_all>=0);
if isempty(S_all), S_all = 1; end

S_cap = quantile_noToolbox(S_all, capQ);
S_cap = max(S_cap, 1);

mapSize = @(S) bMin + (min(max(S,0), S_cap)/S_cap).^gamma * (bMax - bMin);

sz_ttc = mapSize(S_ttc);
sz_etc = mapSize(S_etc);
szTTC0 = mapSize(sTTC0);

% Colors
cTTC = [0.20 0.45 0.70];
cETC = [0.93 0.40 0.10];

% ---------------- Plot ----------------
fig = figure('Color','w','Position',[120 120 1020 520]);
ax = axes(fig); hold(ax,'on');

% cleaner grid (no dotted minor grid)
grid(ax,'on'); ax.GridAlpha = 0.10;
ax.XMinorGrid = 'off'; ax.YMinorGrid = 'off';
box(ax,'off');
ax.Layer = 'top';
ax.FontSize = 12;
ax.TickDir  = 'out';
ax.LineWidth = 1.0;

if strcmpi(yscaleStr,'log')
    set(ax,'YScale','log');
end

% ETC trend (line + bubbles)
if connectETC
    plot(ax, x, Y_etc, '-', 'Color', cETC, 'LineWidth', 1.3, 'HandleVisibility','off');
end
hETC = scatter(ax, x, Y_etc, sz_etc, 's', ...
    'MarkerEdgeColor', cETC, 'MarkerFaceColor', cETC, ...
    'MarkerFaceAlpha', 0.20, 'MarkerEdgeAlpha', 0.95, 'LineWidth', 1.2);

% TTC baseline
if collapseTTC
    plot(ax, [min(x) max(x)], [yTTC0 yTTC0], '-', 'Color', cTTC, 'LineWidth', 1.3, ...
        'HandleVisibility','off');
    hTTC = scatter(ax, median(x), yTTC0, szTTC0, 'o', ...
        'MarkerEdgeColor', cTTC, 'MarkerFaceColor', cTTC, ...
        'MarkerFaceAlpha', 0.28, 'MarkerEdgeAlpha', 0.95, 'LineWidth', 1.2);
else
    plot(ax, x, Y_ttc, '-', 'Color', cTTC, 'LineWidth', 1.3, 'HandleVisibility','off');
    hTTC = scatter(ax, x, Y_ttc, sz_ttc, 'o', ...
        'MarkerEdgeColor', cTTC, 'MarkerFaceColor', cTTC, ...
        'MarkerFaceAlpha', 0.28, 'MarkerEdgeAlpha', 0.95, 'LineWidth', 1.2);
end

% Title/labels
if isempty(title_str)
    title_str = sprintf('Scheme A: x=attack prob, y=info (%s), size=N_{eff}', infoMode);
end
title(ax, title_str, 'Interpreter','none', 'FontWeight','bold');

if useNumericCenters
    xlabel(ax, 'Attack probability (bin center)');
else
    xlabel(ax, 'Attack probability bin');
end

switch infoMode
    case 'ieff'
        ylabel(ax, 'Information (I_{eff}, bits)');
    case 'itot'
        ylabel(ax, 'Information (I_{eff}+I_{waste}, bits)');
    otherwise
        ylabel(ax, 'Information (bits)');
end

set(ax,'XTick',x,'XTickLabel',binLabels);
xlim(ax, [min(x)-0.5, max(x)+0.5]);

% Y limits (tight, not ugly)
yy = [Y_etc(:); Y_ttc(:)];
yy = yy(isfinite(yy) & yy>0);
if ~isempty(yy)
    if strcmpi(yscaleStr,'log')
        ylim(ax, [min(yy)*0.75, max(yy)*1.35]);
    else
        r = max(yy)-min(yy);
        ylim(ax, [min(yy)-0.12*r, max(yy)+0.12*r]);
    end
end

% Legend (method)
lgd = legend(ax, [hTTC hETC], {'TTC (baseline)', 'ETC (bins)'}, ...
    'Location','southeast', 'Interpreter','none');
lgd.Box = 'off';

% Size legend (N_eff)
if showSizeLgd
    S_show = [quantile_noToolbox(S_all,0.2), quantile_noToolbox(S_all,0.5), quantile_noToolbox(S_all,0.8)];
    S_show = unique(round(S_show));
    if numel(S_show) < 3
        S_show = unique(round(linspace(min(S_all), max(S_all), 3)));
    end
    S_show = S_show(:)';
    % dummy handles
    hS = gobjects(numel(S_show),1);
    for k = 1:numel(S_show)
        hS(k) = scatter(ax, nan, nan, mapSize(S_show(k)), 'o', ...
            'MarkerEdgeColor',[0.2 0.2 0.2], 'MarkerFaceColor',[0.2 0.2 0.2], ...
            'MarkerFaceAlpha',0.12, 'MarkerEdgeAlpha',0.5, 'LineWidth',1.0);
    end
    % Add second legend for sizes (compact)
    lgd2 = legend(ax, [hTTC hETC; hS'], ...
        [{'TTC (baseline)','ETC (bins)'}, arrayfun(@(v)sprintf('N_{eff}=%d',v), S_show, 'UniformOutput',false)], ...
        'Location','eastoutside', 'Interpreter','tex');
    lgd2.Box = 'off';
end

% Ratio text TTC/ETC
if showRatio && isfinite(yTTC0) && yTTC0>0
    for i = 1:nBins
        if isfinite(Y_etc(i)) && Y_etc(i)>0
            r = yTTC0 / Y_etc(i);
            yTxt = Y_etc(i) * (strcmpi(yscaleStr,'log')*1.35 + ~strcmpi(yscaleStr,'log')*1.05);
            text(ax, x(i), yTxt, sprintf('\\times%.1f', r), ...
                'HorizontalAlignment','center', 'VerticalAlignment','bottom', ...
                'Color',[0.25 0.25 0.25], 'FontSize', 10);
        end
    end
end

% ---------------- Save ----------------
if ~isempty(savePath)
    [outDir,~,~] = fileparts(savePath);
    if ~isempty(outDir) && ~exist(outDir,'dir')
        mkdir(outDir);
    end
    print(fig, savePath, '-dpng', sprintf('-r%d', dpi));
    fprintf('[OK] Saved figure: %s\n', savePath);
end

end

% ================= helpers =================
function dirs = normalize_dirs(scene_dirs)
    if ischar(scene_dirs) || isstring(scene_dirs)
        dirs = cellstr(scene_dirs);
    else
        dirs = scene_dirs;
        if isstring(dirs), dirs = cellstr(dirs); end
    end
    dirs = dirs(:);
end

function [yStat, sStat] = read_info_size(scene_dir, infoMode, statMode)
    d0 = char(scene_dir);
    d = d0;
    if ~isfolder(d)
        d_try = fullfile(pwd, 'output', d0);
        if isfolder(d_try), d = d_try; end
    end
    if ~isfolder(d)
        error('不是有效文件夹：%s', d0);
    end

    summary_csv = fullfile(d, 'summary', 'metrics_summary.csv');
    if ~isfile(summary_csv)
        error('未找到 summary/metrics_summary.csv：%s', summary_csv);
    end
    T = readtable(summary_csv);

    if ~ismember('N_eff', T.Properties.VariableNames)
        error('文件 %s 缺少列 N_eff。', summary_csv);
    end
    if ~ismember('Ieff_all_bits', T.Properties.VariableNames)
        error('文件 %s 缺少列 Ieff_all_bits。', summary_csv);
    end

    Neff = T.N_eff;
    Ieff = T.Ieff_all_bits;

    switch lower(infoMode)
        case 'ieff'
            info = Ieff;
        case 'itot'
            if ~ismember('Iwaste_all_bits', T.Properties.VariableNames)
                error('InfoMode=Itot 但文件 %s 缺少列 Iwaste_all_bits。', summary_csv);
            end
            info = Ieff + T.Iwaste_all_bits;
        otherwise
            error('InfoMode 仅支持 Ieff / Itot。');
    end

    mask = isfinite(info) & isfinite(Neff) & ~isnan(info) & ~isnan(Neff);
    info = info(mask);
    Neff = Neff(mask);

    if isempty(info)
        yStat = NaN; sStat = NaN; return;
    end

    switch lower(statMode)
        case 'median'
            yStat = median(info);
            sStat = median(Neff);
        case 'mean'
            yStat = mean(info);
            sStat = mean(Neff);
        otherwise
            yStat = median(info);
            sStat = median(Neff);
    end
end

function v = stat_robust(x, statMode)
    x = x(isfinite(x) & ~isnan(x));
    if isempty(x), v = NaN; return; end
    switch lower(statMode)
        case 'median'
            v = median(x);
        case 'mean'
            v = mean(x);
        otherwise
            v = median(x);
    end
end

function q = quantile_noToolbox(x, p)
    x = sort(x(:));
    n = numel(x);
    if n == 0, q = NaN; return; end
    if p <= 0, q = x(1); return; end
    if p >= 1, q = x(end); return; end
    pos = 1 + (n-1)*p;
    lo = floor(pos); hi = ceil(pos);
    if lo == hi
        q = x(lo);
    else
        w = pos - lo;
        q = (1-w)*x(lo) + w*x(hi);
    end
end

function name = stripFolderName(pathstr)
    try
        [~, name, ~] = fileparts(pathstr);
        if isempty(name), name = pathstr; end
    catch
        name = pathstr;
    end
end
