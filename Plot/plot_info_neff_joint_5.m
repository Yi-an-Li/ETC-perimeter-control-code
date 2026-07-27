function plot_info_neff_joint_5(scene_dirs_TTC, scene_dirs_ETC, scene_dirs_ETC_L, scene_dirs_ETC_ADP, scene_dirs_ETC_ADP_L, varargin)
%PLOT_INFO_NEFF_JOINT_3  Paper-style 5-scenario box+trend + ETC-family zoom
%
% Scenarios (5):
%   1) TTC+PI
%   2) ETC+PI
%   3) ETC+PI+Luenberger
%   4) ETC+ADP
%   5) ETC+ADP+Luenberger
%
% Left panel:
%   - LeftMode = 'norm' (default): I / median(I_TTC within each bin)
%   - LeftMode = 'abs'            : absolute info (bits)
%   - 5 scenarios are OVERLAID at the SAME x (no dodge), using NESTED box widths.
%   - Auto y-limits are tightened (by non-TTC quantiles) to reduce empty space.
%
% Right panel:
%   - absolute info (bits) for ETC-family only:
%       ETC+PI, ETC+PI+L, ETC+ADP, ETC+ADP+L
%   - Tight y-lims + OVERLAID at same x using nested box widths.
%   - RightYLimBy controls whether y-lims are decided by all samples or medians only.
%
% Magnifier:
%   - Paper style: dashed rectangle + two connector lines (no arrow)
%   - Rectangle region is decided by quantiles of non-TTC (ETC-family) in LEFT panel.
%
% Required file per scene_dir:
%   <scene_dir>/summary/metrics_summary.csv
% Required cols: Ieff_all_bits
% Optional cols: Iwaste_all_bits (for Itot)

% ---------------- Parse ----------------
p = inputParser;
addRequired(p,'scene_dirs_TTC',        @(x)iscell(x)||isstring(x)||ischar(x));
addRequired(p,'scene_dirs_ETC',        @(x)iscell(x)||isstring(x)||ischar(x)); % ETC+PI
addRequired(p,'scene_dirs_ETC_L',      @(x)iscell(x)||isstring(x)||ischar(x)); % ETC+PI+L
addRequired(p,'scene_dirs_ETC_ADP',    @(x)iscell(x)||isstring(x)||ischar(x)); % ETC+ADP
addRequired(p,'scene_dirs_ETC_ADP_L',  @(x)iscell(x)||isstring(x)||ischar(x)); % ETC+ADP+L

addParameter(p,'InfoMode','Itot', @(s)ischar(s)||isstring(s));              % 'Ieff' | 'Itot'
addParameter(p,'BinLabels',{},    @(c)iscell(c)||isstring(c));
addParameter(p,'SavePath','',     @(s)ischar(s)||isstring(s));
addParameter(p,'DPI',300,         @(x)isnumeric(x)&&isscalar(x));

% Paper-style controls
addParameter(p,'ShowTitle',false, @(x)islogical(x)&&isscalar(x));           % default: NO titles
addParameter(p,'TitleLeft','',    @(s)ischar(s)||isstring(s));
addParameter(p,'TitleRight','',   @(s)ischar(s)||isstring(s));

% Left panel mode
addParameter(p,'LeftMode','norm', @(s)ischar(s)||isstring(s));              % 'norm'|'abs'
addParameter(p,'LeftYScale','log',@(s)ischar(s)||isstring(s));              % 'log'|'linear'
addParameter(p,'LeftYLim',[],     @(v)isnumeric(v)&& (isempty(v)||numel(v)==2)); % []=auto
addParameter(p,'LeftTightQuant',[0.08 0.92], @(v)isnumeric(v)&&numel(v)==2);    % tighter than before
addParameter(p,'LeftPadFrac',0.12, @(x)isnumeric(x)&&isscalar(x));
addParameter(p,'LeftIncludeOne',true, @(x)islogical(x)&&isscalar(x));           % for normalized plot

% Right panel (ETC-family abs zoom)
addParameter(p,'RightYScale','linear', @(s)ischar(s)||isstring(s));         % 'linear'|'log'
addParameter(p,'RightYLim',[], @(v)isnumeric(v)&& (isempty(v)||numel(v)==2));   % []=auto
addParameter(p,'RightTightQuant',[0.10 0.90], @(v)isnumeric(v)&&numel(v)==2);
addParameter(p,'RightPadFrac',0.10, @(x)isnumeric(x)&&isscalar(x));
addParameter(p,'RightYLimBy','all', @(s)ischar(s)||isstring(s));            % 'all' | 'medians'

% Style (paper-ish)
addParameter(p,'FontName','Times New Roman', @(s)ischar(s)||isstring(s));
addParameter(p,'FontSize',11, @(x)isnumeric(x)&&isscalar(x));
addParameter(p,'AxisLineWidth',1.0, @(x)isnumeric(x)&&isscalar(x));
addParameter(p,'LineWidth',1.35, @(x)isnumeric(x)&&isscalar(x));
addParameter(p,'MarkerSize',5, @(x)isnumeric(x)&&isscalar(x));

addParameter(p,'GridOn',true, @(x)islogical(x)&&isscalar(x));
addParameter(p,'GridAlpha',0.10, @(x)isnumeric(x)&&isscalar(x));

addParameter(p,'ShowWhisker',true, @(x)islogical(x)&&isscalar(x));
addParameter(p,'BoxWidth',0.30, @(x)isnumeric(x)&&isscalar(x));             % base width
addParameter(p,'BoxAlpha',0.10, @(x)isnumeric(x)&&isscalar(x));

% Magnifier
addParameter(p,'ShowMagnifier',true, @(x)islogical(x)&&isscalar(x));
addParameter(p,'MagnifierQuant',[0.10 0.90], @(v)isnumeric(v)&&numel(v)==2);
addParameter(p,'MagnifierPadFrac',0.12, @(x)isnumeric(x)&&isscalar(x));
addParameter(p,'MagnifierColor',[0.20 0.20 0.20], @(v)isnumeric(v)&&numel(v)==3);
addParameter(p,'MagnifierLineWidth',1.0, @(x)isnumeric(x)&&isscalar(x));
addParameter(p,'MagnifierLineStyle','--', @(s)ischar(s)||isstring(s));

parse(p, scene_dirs_TTC, scene_dirs_ETC, scene_dirs_ETC_L, scene_dirs_ETC_ADP, scene_dirs_ETC_ADP_L, varargin{:});
opt = p.Results;

infoMode = lower(char(opt.InfoMode));
leftMode = lower(char(opt.LeftMode));
rightBy  = lower(char(opt.RightYLimBy));

dirsT  = normalize_dirs(scene_dirs_TTC);
dirsE  = normalize_dirs(scene_dirs_ETC);
dirsL  = normalize_dirs(scene_dirs_ETC_L);
dirsA  = normalize_dirs(scene_dirs_ETC_ADP);
dirsAL = normalize_dirs(scene_dirs_ETC_ADP_L);

nBins = max([numel(dirsT), numel(dirsE), numel(dirsL), numel(dirsA), numel(dirsAL)]);
if numel(dirsT)==1  && nBins>1, dirsT  = repmat(dirsT, nBins,1); end
if numel(dirsE)==1  && nBins>1, dirsE  = repmat(dirsE, nBins,1); end
if numel(dirsL)==1  && nBins>1, dirsL  = repmat(dirsL, nBins,1); end
if numel(dirsA)==1  && nBins>1, dirsA  = repmat(dirsA, nBins,1); end
if numel(dirsAL)==1 && nBins>1, dirsAL = repmat(dirsAL,nBins,1); end

if numel(dirsT)~=nBins || numel(dirsE)~=nBins || numel(dirsL)~=nBins || numel(dirsA)~=nBins || numel(dirsAL)~=nBins
    error('bins 数量不一致（或其中一个不是1）。');
end

% Labels
if isempty(opt.BinLabels)
    binLabels = arrayfun(@(i)sprintf('bin %d', i), 1:nBins, 'UniformOutput', false);
else
    binLabels = cellstr(opt.BinLabels);
    if numel(binLabels) ~= nBins
        error('BinLabels 数量必须与 bins 数量一致。');
    end
end

% X positions: NO DODGE
x0 = (1:nBins)';

% Colors
cTTC  = [0.20 0.45 0.70];   % TTC+PI
cETC  = [0.93 0.40 0.10];   % ETC+PI
cETCL = [0.20 0.65 0.30];   % ETC+PI+L
cADP  = [0.55 0.25 0.75];   % ETC+ADP
cADPL = [0.10 0.60 0.60];   % ETC+ADP+L

% Nested widths (outer -> inner). Draw wide first, narrow last.
wBase = opt.BoxWidth;
wTTC  = wBase * 1.25;   % widest
wETCL = wBase * 1.05;
wETC  = wBase * 0.88;
wADPL = wBase * 0.74;
wADP  = wBase * 0.62;   % narrowest (topmost)

% ---------------- Read & compute stats ----------------
TTC_abs   = cell(nBins,1);
ETC_abs   = cell(nBins,1);
ETCL_abs  = cell(nBins,1);
ADP_abs   = cell(nBins,1);
ADPL_abs  = cell(nBins,1);

TTC_left  = cell(nBins,1);
ETC_left  = cell(nBins,1);
ETCL_left = cell(nBins,1);
ADP_left  = cell(nBins,1);
ADPL_left = cell(nBins,1);

base_ttc = nan(nBins,1);

for i=1:nBins
    yt  = read_info(dirsT{i},  infoMode);
    ye  = read_info(dirsE{i},  infoMode);
    yl  = read_info(dirsL{i},  infoMode);
    ya  = read_info(dirsA{i},  infoMode);
    yal = read_info(dirsAL{i}, infoMode);

    yt  = yt(isfinite(yt)  & yt>0);
    ye  = ye(isfinite(ye)  & ye>0);
    yl  = yl(isfinite(yl)  & yl>0);
    ya  = ya(isfinite(ya)  & ya>0);
    yal = yal(isfinite(yal) & yal>0);

    TTC_abs{i}  = yt;
    ETC_abs{i}  = ye;
    ETCL_abs{i} = yl;
    ADP_abs{i}  = ya;
    ADPL_abs{i} = yal;

    b = median(yt,'omitnan');
    if ~isfinite(b) || b<=0
        b = median([yt;ye;yl;ya;yal],'omitnan');
        if ~isfinite(b) || b<=0, b = 1; end
    end
    base_ttc(i) = b;

    switch leftMode
        case 'norm'
            TTC_left{i}  = yt  ./ b;
            ETC_left{i}  = ye  ./ b;
            ETCL_left{i} = yl  ./ b;
            ADP_left{i}  = ya  ./ b;
            ADPL_left{i} = yal ./ b;
        case 'abs'
            TTC_left{i}  = yt;
            ETC_left{i}  = ye;
            ETCL_left{i} = yl;
            ADP_left{i}  = ya;
            ADPL_left{i} = yal;
        otherwise
            error('LeftMode must be ''norm'' or ''abs''.');
    end
end

% Median trends (left)
med_TTC_left  = cellfun(@(v)median(v,'omitnan'), TTC_left);
med_ETC_left  = cellfun(@(v)median(v,'omitnan'), ETC_left);
med_ETCL_left = cellfun(@(v)median(v,'omitnan'), ETCL_left);
med_ADP_left  = cellfun(@(v)median(v,'omitnan'), ADP_left);
med_ADPL_left = cellfun(@(v)median(v,'omitnan'), ADPL_left);

% Median trends (abs, for right panel)
med_ETC_abs   = cellfun(@(v)median(v,'omitnan'), ETC_abs);
med_ETCL_abs  = cellfun(@(v)median(v,'omitnan'), ETCL_abs);
med_ADP_abs   = cellfun(@(v)median(v,'omitnan'), ADP_abs);
med_ADPL_abs  = cellfun(@(v)median(v,'omitnan'), ADPL_abs);

% ---------------- Figure layout ----------------
fig = figure('Color','w','Position',[120 120 1320 520]);
tiledlayout(fig, 1, 2, 'Padding','compact', 'TileSpacing','compact');

% ================= Left panel =================
ax1 = nexttile; hold(ax1,'on');
apply_paper_axes(ax1, opt);
if opt.GridOn, grid(ax1,'on'); ax1.GridAlpha = opt.GridAlpha; else, grid(ax1,'off'); end

set(ax1,'XTick',x0,'XTickLabel',binLabels);
xlim(ax1,[0.4, nBins+0.6]);
xlabel(ax1,'Attack probability bin');

set(ax1,'YScale', char(opt.LeftYScale));

if strcmpi(leftMode,'norm')
    ylabel(ax1,'Normalized info  I / median(I^{TTC}_{bin})');
    yline(ax1, 1, '--', 'Color',[0.25 0.25 0.25], 'LineWidth', 1.1, 'HandleVisibility','off');
else
    ylabel(ax1, info_ylabel(infoMode));
end

if opt.ShowTitle
    tL = char(opt.TitleLeft);
    if isempty(tL), tL = ' '; end
    title(ax1, tL, 'Interpreter','none', 'FontWeight','normal');
end

% Draw nested boxes at same x (wide first, narrow last)
for i=1:nBins
    draw_box(ax1, x0(i), TTC_left{i},  cTTC,  wTTC,  opt.ShowWhisker, opt.BoxAlpha);
    draw_box(ax1, x0(i), ETCL_left{i}, cETCL, wETCL, opt.ShowWhisker, opt.BoxAlpha);
    draw_box(ax1, x0(i), ETC_left{i},  cETC,  wETC,  opt.ShowWhisker, opt.BoxAlpha);
    draw_box(ax1, x0(i), ADPL_left{i}, cADPL, wADPL, opt.ShowWhisker, opt.BoxAlpha);
    draw_box(ax1, x0(i), ADP_left{i},  cADP,  wADP,  opt.ShowWhisker, opt.BoxAlpha);
end

% Trend lines (median) at SAME x
hT = plot(ax1, x0, med_TTC_left,  '-o', 'Color', cTTC,  'LineWidth', opt.LineWidth, ...
    'MarkerFaceColor','w', 'MarkerEdgeColor', cTTC, 'MarkerSize', opt.MarkerSize, 'DisplayName','TTC+PI median');

hE = plot(ax1, x0, med_ETC_left,  '-s', 'Color', cETC,  'LineWidth', opt.LineWidth, ...
    'MarkerFaceColor', cETC, 'MarkerEdgeColor','k', 'MarkerSize', opt.MarkerSize, 'DisplayName','ETC+PI median');

hL = plot(ax1, x0, med_ETCL_left, '-^', 'Color', cETCL, 'LineWidth', opt.LineWidth, ...
    'MarkerFaceColor', cETCL,'MarkerEdgeColor','k', 'MarkerSize', opt.MarkerSize, 'DisplayName','ETC+PI+Luenberger median');

hA = plot(ax1, x0, med_ADP_left,  '-d', 'Color', cADP,  'LineWidth', opt.LineWidth, ...
    'MarkerFaceColor', cADP, 'MarkerEdgeColor','k', 'MarkerSize', opt.MarkerSize, 'DisplayName','ETC+ADP median');

hAL = plot(ax1, x0, med_ADPL_left, '-v', 'Color', cADPL, 'LineWidth', opt.LineWidth, ...
    'MarkerFaceColor', cADPL,'MarkerEdgeColor','k', 'MarkerSize', opt.MarkerSize, 'DisplayName','ETC+ADP+Luenberger median');

lgd1 = legend(ax1, [hT hE hL hA hAL], 'Location','northeast', 'Interpreter','none');
lgd1.Box='off';

% -------- Left y-limits (optimize) --------
if isempty(opt.LeftYLim)
    % tighten by non-TTC (avoid being dominated by TTC baseline line)
    pool = [vertcat(ETC_left{:}); vertcat(ETCL_left{:}); vertcat(ADP_left{:}); vertcat(ADPL_left{:})];
    pool = pool(isfinite(pool) & pool>0);

    if ~isempty(pool)
        [ylim_lo, ylim_hi] = auto_ylim_by_quant(pool, opt.LeftTightQuant, opt.LeftPadFrac, char(opt.LeftYScale));
        if strcmpi(leftMode,'norm') && opt.LeftIncludeOne
            ylim_hi = max(ylim_hi, 1.05);
            % ensure 1 is inside
            if ylim_lo > 1, ylim_lo = 0.95; end
        end
        ylim(ax1, [ylim_lo ylim_hi]);
    end
else
    ylim(ax1, opt.LeftYLim);
end

% ================= Right panel (ETC-family abs zoom) =================
ax2 = nexttile; hold(ax2,'on');
apply_paper_axes(ax2, opt);
if opt.GridOn, grid(ax2,'on'); ax2.GridAlpha = opt.GridAlpha; else, grid(ax2,'off'); end

set(ax2,'XTick',x0,'XTickLabel',binLabels);
xlim(ax2,[0.4, nBins+0.6]);
xlabel(ax2,'Attack probability bin');
ylabel(ax2, info_ylabel(infoMode));
set(ax2,'YScale', char(opt.RightYScale));

if opt.ShowTitle
    tR = char(opt.TitleRight);
    if isempty(tR), tR = ' '; end
    title(ax2, tR, 'Interpreter','none', 'FontWeight','normal');
end

% -------- Right y-limits (optimize) --------
if isempty(opt.RightYLim)
    switch rightBy
        case 'medians'
            poolR = [med_ETC_abs(:); med_ETCL_abs(:); med_ADP_abs(:); med_ADPL_abs(:)];
        otherwise % 'all'
            poolR = [vertcat(ETC_abs{:}); vertcat(ETCL_abs{:}); vertcat(ADP_abs{:}); vertcat(ADPL_abs{:})];
    end
    poolR = poolR(isfinite(poolR) & poolR>0);

    if ~isempty(poolR)
        [yl2, yh2] = auto_ylim_by_quant(poolR, opt.RightTightQuant, opt.RightPadFrac, char(opt.RightYScale));
        ylim(ax2, [yl2 yh2]);
    end
else
    ylim(ax2, opt.RightYLim);
end

% Nested boxes at same x (ETC-family only, 4 scenarios)
wE2  = wBase * 1.10;  % widest
wL2  = wBase * 0.92;
wA2  = wBase * 0.76;
wAL2 = wBase * 0.62;  % narrowest (topmost)

for i=1:nBins
    draw_box(ax2, x0(i), ETC_abs{i},  cETC,  wE2,  opt.ShowWhisker, opt.BoxAlpha);
    draw_box(ax2, x0(i), ETCL_abs{i}, cETCL, wL2,  opt.ShowWhisker, opt.BoxAlpha);
    draw_box(ax2, x0(i), ADP_abs{i},  cADP,  wA2,  opt.ShowWhisker, opt.BoxAlpha);
    draw_box(ax2, x0(i), ADPL_abs{i}, cADPL, wAL2, opt.ShowWhisker, opt.BoxAlpha);
end

hE2  = plot(ax2, x0, med_ETC_abs,  '-s', 'Color', cETC,  'LineWidth', opt.LineWidth, ...
    'MarkerFaceColor', cETC,  'MarkerEdgeColor','k', 'MarkerSize', opt.MarkerSize, 'DisplayName','ETC+PI median');

hL2  = plot(ax2, x0, med_ETCL_abs, '-^', 'Color', cETCL, 'LineWidth', opt.LineWidth, ...
    'MarkerFaceColor', cETCL, 'MarkerEdgeColor','k', 'MarkerSize', opt.MarkerSize, 'DisplayName','ETC+PI+L median');

hA2  = plot(ax2, x0, med_ADP_abs,  '-d', 'Color', cADP,  'LineWidth', opt.LineWidth, ...
    'MarkerFaceColor', cADP,  'MarkerEdgeColor','k', 'MarkerSize', opt.MarkerSize, 'DisplayName','ETC+ADP median');

hAL2 = plot(ax2, x0, med_ADPL_abs, '-v', 'Color', cADPL, 'LineWidth', opt.LineWidth, ...
    'MarkerFaceColor', cADPL, 'MarkerEdgeColor','k', 'MarkerSize', opt.MarkerSize, 'DisplayName','ETC+ADP+L median');

lgd2 = legend(ax2, [hE2 hL2 hA2 hAL2], 'Location','southeast', 'Interpreter','none');
lgd2.Box='off';

% ================= Magnifier (paper style: dashed box + connectors) =================
if opt.ShowMagnifier
    poolM = [vertcat(ETC_left{:}); vertcat(ETCL_left{:}); vertcat(ADP_left{:}); vertcat(ADPL_left{:})];
    poolM = poolM(isfinite(poolM) & poolM>0);
    if ~isempty(poolM)
        % y-range to highlight (tight & padded)
        ylo = quantile_noToolbox(poolM, opt.MagnifierQuant(1));
        yhi = quantile_noToolbox(poolM, opt.MagnifierQuant(2));
        if ~isfinite(ylo), ylo = min(poolM); end
        if ~isfinite(yhi), yhi = max(poolM); end
        if yhi<=ylo, yhi = ylo*1.2; end

        pad = opt.MagnifierPadFrac*(yhi-ylo);
        ylo = max(eps, ylo-pad);
        yhi = yhi+pad;

        % x-range: cover all bins (slightly padded by widest box)
        xlo = min(x0) - wTTC*0.80;
        xhi = max(x0) + wTTC*0.80;

        rectN = dataRect_to_figNorm(ax1, [xlo xhi], [ylo yhi]);
        annotation(fig, 'rectangle', rectN, ...
            'Color', opt.MagnifierColor, ...
            'LineWidth', opt.MagnifierLineWidth, ...
            'LineStyle', char(opt.MagnifierLineStyle));

        % connectors: two subtle lines to the left edge of the right axes
        ax2pos = ax2.Position; % normalized

        % source points: right-top and right-bottom of rectangle
        sx1 = rectN(1) + rectN(3); sy1 = rectN(2) + rectN(4);
        sx2 = rectN(1) + rectN(3); sy2 = rectN(2);

        % target points: left-top and left-bottom of right axes (slightly inset)
        ex  = ax2pos(1) + 0.005;
        ey1 = ax2pos(2) + 0.82*ax2pos(4);
        ey2 = ax2pos(2) + 0.18*ax2pos(4);

        annotation(fig, 'line', [sx1 ex], [sy1 ey1], ...
            'Color', opt.MagnifierColor, 'LineWidth', opt.MagnifierLineWidth, ...
            'LineStyle', char(opt.MagnifierLineStyle));
        annotation(fig, 'line', [sx2 ex], [sy2 ey2], ...
            'Color', opt.MagnifierColor, 'LineWidth', opt.MagnifierLineWidth, ...
            'LineStyle', char(opt.MagnifierLineStyle));
    end
end

% ---------------- Save ----------------
if ~isempty(opt.SavePath)
    [outDir,~,~] = fileparts(char(opt.SavePath));
    if ~isempty(outDir) && ~exist(outDir,'dir'), mkdir(outDir); end
    set(fig,'Renderer','painters'); % paper-friendly renderer
    print(fig, char(opt.SavePath), '-dpng', sprintf('-r%d', opt.DPI));
    fprintf('[OK] Saved figure: %s\n', char(opt.SavePath));
end

end

% ===================== helper functions =====================

function apply_paper_axes(ax, opt)
    ax.FontName   = char(opt.FontName);
    ax.FontSize   = opt.FontSize;
    ax.LineWidth  = opt.AxisLineWidth;
    ax.TickDir    = 'out';
    ax.Layer      = 'top';
    box(ax,'off');
    ax.XMinorGrid = 'off';
    ax.YMinorGrid = 'off';
end

function [yl, yh] = auto_ylim_by_quant(x, qpair, padFrac, yscale)
    x = x(isfinite(x) & x>0);
    if isempty(x), yl=NaN; yh=NaN; return; end

    qlo = quantile_noToolbox(x, qpair(1));
    qhi = quantile_noToolbox(x, qpair(2));
    if ~isfinite(qlo), qlo = min(x); end
    if ~isfinite(qhi), qhi = max(x); end
    if qhi <= qlo, qhi = qlo*1.2; end

    if strcmpi(yscale,'log')
        % pad in log-space looks nicer
        loT = log10(qlo); hiT = log10(qhi);
        padT = padFrac*(hiT-loT);
        yl = 10^(loT - padT);
        yh = 10^(hiT + padT);
        yl = max(eps, yl);
    else
        pad = padFrac*(qhi-qlo);
        yl = max(eps, qlo - pad);
        yh = qhi + pad;
    end
end

function dirs = normalize_dirs(scene_dirs)
    if ischar(scene_dirs) || isstring(scene_dirs)
        dirs = cellstr(scene_dirs);
    else
        dirs = scene_dirs;
        if isstring(dirs), dirs = cellstr(dirs); end
    end
    dirs = dirs(:);
end

function info = read_info(scene_dir, infoMode)
    d0 = char(scene_dir);
    d = d0;
    if ~isfolder(d)
        d_try = fullfile(pwd,'output',d0);
        if isfolder(d_try), d = d_try; end
    end
    if ~isfolder(d), error('Folder not found: %s', d0); end

    csvp = fullfile(d,'summary','metrics_summary.csv');
    if ~isfile(csvp), error('Missing metrics_summary.csv: %s', csvp); end
    T = readtable(csvp);

    if ~ismember('Ieff_all_bits', T.Properties.VariableNames)
        error('Missing column Ieff_all_bits in %s', csvp);
    end
    Ieff = T.Ieff_all_bits;

    switch lower(infoMode)
        case 'ieff'
            info = Ieff;
        case 'itot'
            if ismember('Iwaste_all_bits', T.Properties.VariableNames)
                info = Ieff + T.Iwaste_all_bits;
            else
                info = Ieff;
            end
        otherwise
            info = Ieff;
    end
    info = info(:);
end

function s = info_ylabel(infoMode)
    switch lower(infoMode)
        case 'ieff'
            s = 'Information I_{eff} (bits)';
        case 'itot'
            s = 'Information I_{tot}=I_{eff}+I_{waste} (bits)';
        otherwise
            s = 'Information (bits)';
    end
end

function draw_box(ax, xc, y, color, w, showWhisker, boxAlpha)
    y = y(isfinite(y) & y>0);
    if numel(y) < 2, return; end

    q1 = quantile_noToolbox(y, 0.25);
    q2 = quantile_noToolbox(y, 0.50);
    q3 = quantile_noToolbox(y, 0.75);
    iqrV = q3-q1;

    xL = xc - w/2; xR = xc + w/2;

    patch(ax, [xL xR xR xL], [q1 q1 q3 q3], color, ...
        'FaceAlpha', boxAlpha, 'EdgeColor', color, 'LineWidth', 1.1, ...
        'HandleVisibility','off');

    plot(ax, [xL xR], [q2 q2], '-', 'Color', color, 'LineWidth', 1.3, ...
        'HandleVisibility','off');

    if ~showWhisker, return; end

    lowFence  = q1 - 1.5*iqrV;
    highFence = q3 + 1.5*iqrV;

    ys = sort(y(:));
    wlow  = min(ys(ys >= lowFence));
    whigh = max(ys(ys <= highFence));
    if isempty(wlow),  wlow  = ys(1); end
    if isempty(whigh), whigh = ys(end); end

    capW = 0.55*w;
    lc = color + (1-color)*0.15;

    plot(ax, [xc xc], [q3 whigh], '-', 'Color', lc, 'LineWidth', 1.0, 'HandleVisibility','off');
    plot(ax, [xc xc], [q1 wlow ], '-', 'Color', lc, 'LineWidth', 1.0, 'HandleVisibility','off');
    plot(ax, [xc-capW/2 xc+capW/2], [whigh whigh], '-', 'Color', lc, 'LineWidth', 1.0, 'HandleVisibility','off');
    plot(ax, [xc-capW/2 xc+capW/2], [wlow  wlow ], '-', 'Color', lc, 'LineWidth', 1.0, 'HandleVisibility','off');
end

function q = quantile_noToolbox(x, p)
    x = sort(x(:));
    n = numel(x);
    if n==0, q = NaN; return; end
    if p<=0, q = x(1); return; end
    if p>=1, q = x(end); return; end
    pos = 1 + (n-1)*p;
    lo = floor(pos); hi = ceil(pos);
    if lo==hi
        q = x(lo);
    else
        w = pos - lo;
        q = (1-w)*x(lo) + w*x(hi);
    end
end

function rectN = dataRect_to_figNorm(ax, xr, yr)
    axPos = ax.Position;

    xl = ax.XLim; yl = ax.YLim;
    xScale = ax.XScale; yScale = ax.YScale;

    if strcmpi(xScale,'log')
        xlT = log10(xl); xT = log10(xr);
    else
        xlT = xl; xT = xr;
    end
    if strcmpi(yScale,'log')
        ylT = log10(yl); yT = log10(yr);
    else
        ylT = yl; yT = yr;
    end

    xn1 = (xT(1)-xlT(1)) / (xlT(2)-xlT(1));
    xn2 = (xT(2)-xlT(1)) / (xlT(2)-xlT(1));
    yn1 = (yT(1)-ylT(1)) / (ylT(2)-ylT(1));
    yn2 = (yT(2)-ylT(1)) / (ylT(2)-ylT(1));

    xn1 = max(0,min(1,xn1)); xn2 = max(0,min(1,xn2));
    yn1 = max(0,min(1,yn1)); yn2 = max(0,min(1,yn2));

    x_fig = axPos(1) + axPos(3)*min(xn1,xn2);
    y_fig = axPos(2) + axPos(4)*min(yn1,yn2);
    w_fig = axPos(3)*abs(xn2-xn1);
    h_fig = axPos(4)*abs(yn2-yn1);

    rectN = [x_fig y_fig w_fig h_fig];
end