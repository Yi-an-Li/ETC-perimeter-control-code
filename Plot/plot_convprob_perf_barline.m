function plot_convprob_perf_barline(scene_dirs, varargin)
%PLOT_CONVPROB_PERF_BARLINE
%  Convergence probability (bar, left y-axis) + Performance distribution (custom box, right y-axis)
%  (NO toolbox required)
%
%  Each scene_dir should contain:
%     <scene_dir>/summary/metrics_summary.csv
%  metrics_summary.csv should contain columns like:
%     run, seed, csv_path, converged, N_trig, N_eff, cost_tot_all, Ieff_all_bits, Iwaste_all_bits, Rloss_all
%
%  Usage (UNCHANGED):
%     plot_convprob_perf_barline(scene_dirs, 'PerfCol','Rloss_all', 'BinLabels',labels, 'Title','...', 'SavePath','...');
%
%  Name-Value (UNCHANGED):
%     'PerfCol'   : performance column name, default 'Rloss_all'
%     'BinLabels' : cellstr labels for x-axis, default auto
%     'Title'     : figure title, default auto
%     'SavePath'  : if not empty, save png to this path
%     'DPI'       : default 200
%     'PerfYLim'  : right-axis ylim [ymin ymax], default [0 8000]

% ---------------- Parse options ----------------
p = inputParser;
addRequired(p, 'scene_dirs', @(x) iscell(x) || isstring(x) || ischar(x));
addParameter(p, 'PerfCol',   'Rloss_all', @(s)ischar(s)||isstring(s));
addParameter(p, 'BinLabels', {}, @(c)iscell(c) || isstring(c));
addParameter(p, 'Title',     '', @(s)ischar(s)||isstring(s));
addParameter(p, 'SavePath',  '', @(s)ischar(s)||isstring(s));
addParameter(p, 'DPI',       200, @(x)isnumeric(x)&&isscalar(x));
addParameter(p, 'PerfYLim',  [0 8000], @(v)isnumeric(v)&&numel(v)==2);
parse(p, scene_dirs, varargin{:});
opt = p.Results;

perf_col  = char(opt.PerfCol);
title_str = char(opt.Title);
savePath  = char(opt.SavePath);
dpi       = opt.DPI;
perfYLim  = double(opt.PerfYLim(:)');

% [ADD] nicer axis label
if strcmpi(perf_col, 'Rloss_all')
    ylab = 'Resilience loss';
else
    ylab = perf_col;  % fallback
end

% normalize scene_dirs to cellstr
if ischar(scene_dirs) || isstring(scene_dirs)
    scene_dirs = cellstr(scene_dirs);
end

nBins = numel(scene_dirs);
if nBins < 1
    error('scene_dirs 不能为空。');
end

% ---------------- Read each bin summary ----------------
convProb  = nan(nBins,1);
perfCell  = cell(nBins,1);
nRunsUsed = zeros(nBins,1);

for i = 1:nBins
    d0 = char(scene_dirs{i});

    % allow relative folder name
    d = d0;
    if ~isfolder(d)
        d_try = fullfile(pwd, 'output', d0);
        if isfolder(d_try)
            d = d_try;
        end
    end
    if ~isfolder(d)
        error('scene_dirs{%d} 不是有效文件夹：%s', i, d0);
    end

    summary_csv = fullfile(d, 'summary', 'metrics_summary.csv');
    if ~isfile(summary_csv)
        error('未找到 summary/metrics_summary.csv：%s', summary_csv);
    end

    T = readtable(summary_csv);

    % Exclude summary row (run==0 or csv_path=="MEAN") from distribution statistics.
    keep = true(height(T),1);
    if ismember('run', T.Properties.VariableNames)
        runv = T.run;
        if isnumeric(runv) || islogical(runv)
            keep = keep & (double(runv) > 0);
        else
            keep = keep & (string(runv) ~= "0");
        end
    end
    if ismember('csv_path', T.Properties.VariableNames)
        keep = keep & ~strcmpi(string(T.csv_path), "MEAN");
    end
    T = T(keep, :);

    % converged col: support 'converged' or 'is_converged'
    conv_col = '';
    if ismember('converged', T.Properties.VariableNames)
        conv_col = 'converged';
    elseif ismember('is_converged', T.Properties.VariableNames)
        conv_col = 'is_converged';
    else
        error('文件 %s 中不存在收敛列 converged/is_converged。可用列：%s', ...
            summary_csv, strjoin(T.Properties.VariableNames, ', '));
    end

    if ~ismember(perf_col, T.Properties.VariableNames)
        error('文件 %s 中不存在列 "%s"。可用列：%s', ...
            summary_csv, perf_col, strjoin(T.Properties.VariableNames, ', '));
    end

    conv_vec = toBinary01(T.(conv_col));
    perf_vec = T.(perf_col);

    conv_vec = conv_vec(~isnan(conv_vec));
    perf_vec = perf_vec(~isnan(perf_vec));

    if ~isempty(conv_vec)
        convProb(i) = mean(conv_vec);
    end

    perfCell{i} = perf_vec(:);
    nRunsUsed(i)= numel(perf_vec);

    if ~isempty(perf_vec)
        fprintf('[BIN %d] %s | convProb=%.3f | %s: median=%.4g IQR=%.4g | n=%d\n', ...
            i, stripFolderName(d), convProb(i), perf_col, median(perf_vec), iqr_noToolbox(perf_vec), nRunsUsed(i));
    else
        fprintf('[BIN %d] %s | convProb=%.3f | %s: (no valid data)\n', ...
            i, stripFolderName(d), convProb(i), perf_col);
    end
end

% ---------------- X labels ----------------
if isempty(opt.BinLabels)
    binLabels = cell(nBins,1);
    for i = 1:nBins
        binLabels{i} = stripFolderName(char(scene_dirs{i}));
    end
else
    binLabels = cellstr(opt.BinLabels);
    if numel(binLabels) ~= nBins
        error('BinLabels 数量 (%d) 必须与 scene_dirs 数量 (%d) 一致。', numel(binLabels), nBins);
    end
end

x = (1:nBins)';

% ---------------- Title default ----------------
if isempty(title_str)
    title_str = sprintf('Convergence prob (bar) + %s distribution (box)', perf_col);
end

% ============================================================
%                   Plot (beautified, NO TOOLBOX)
% ============================================================
fig = figure('Color','w','Position',[120 120 980 540]);
ax  = axes(fig); hold(ax,'on');
grid(ax,'on'); ax.GridAlpha = 0.12;
box(ax,'off');
ax.LineWidth = 1.0;
ax.FontSize  = 12;
ax.TickDir   = 'out';

% --- Colors ---
cBarFill = [98 146 140]/255;   % blue  (#4C78A8)
% cBarEdge = [91 107 69]/255;   % deeper blue
cPerf    = [235 229 208 ]/255;  % orange(#F58518)
cMean    = [47  48  63]/255;  % darker orange (mean marker/line)
raxis    = [202 162 117]/255;
cText = [0 0 0];  % [ADD] paper style: black text

% ---- Left axis: bars ----
yyaxis(ax,'left');
b = bar(ax, x, convProb, 0.62);
b.FaceColor = cBarFill;
b.FaceAlpha = 0.85;
b.EdgeColor = 'none';
b.LineWidth = 0.9;

ax.YColor = cText;
ylabel(ax,'Convergence probability');

% y-lim: prefer start at 0.4 but don't clip real data
yminData = min(convProb(~isnan(convProb)));
if isempty(yminData) || isnan(yminData), yminData = 0; end
yMinUse = 0;
if yminData < yMinUse
    yMinUse = max(0, floor(yminData*10)/10);
end
ylim(ax,[yMinUse 1.0]);
yticks(ax, yMinUse:0.1:1.0);

% ---- Right axis: custom "boxplot" ----
yyaxis(ax,'right');
ax.YColor = cText;
ylabel(ax, ylab);
ylim(ax, [0 8000]);   % 固定右轴范围，便于三个场景对比

ylim(ax, perfYLim);

% draw per-bin box (right axis)
meanPerf = nan(nBins,1);   % [ADD] store mean for each bin
boxW = 0.36;           % box width
capW = 0.20;           % whisker cap width
outJitter = 0.06;      % outlier jitter in x

for i = 1:nBins
    yi = perfCell{i};
    yi = yi(~isnan(yi));
    if numel(yi) < 2
        continue;
    end
    meanPerf(i) = mean(yi,'omitnan');  % [ADD]

    % robust quartiles (no toolbox)
    q1 = quantile_noToolbox(yi, 0.25);
    q2 = quantile_noToolbox(yi, 0.50);
    q3 = quantile_noToolbox(yi, 0.75);
    iqrV = q3 - q1;

    % whiskers (Tukey 1.5 IQR)
    lowFence  = q1 - 1.5*iqrV;
    highFence = q3 + 1.5*iqrV;

    yi_sorted = sort(yi(:));
    wlow  = min(yi_sorted(yi_sorted >= lowFence));
    whigh = max(yi_sorted(yi_sorted <= highFence));
    if isempty(wlow),  wlow  = yi_sorted(1); end
    if isempty(whigh), whigh = yi_sorted(end); end

    % outliers
    outMask = (yi < wlow) | (yi > whigh);
    yOut = yi(outMask);

    % --- box (q1~q3) ---
    xL = x(i) - boxW/2;  xR = x(i) + boxW/2;
    patch([xL xR xR xL], [q1 q1 q3 q3], cPerf, ...
        'FaceAlpha', 0.30, 'EdgeColor', cPerf, 'LineWidth', 1.2);

    % --- median line ---
    plot([xL xR], [q2 q2], '-', 'Color', cPerf, 'LineWidth', 1.6);

    % --- whiskers ---
    plot([x(i) x(i)], [q3 whigh], '-', 'Color', cPerf, 'LineWidth', 1.2);
    plot([x(i) x(i)], [q1 wlow ], '-', 'Color', cPerf, 'LineWidth', 1.2);

    % --- caps ---
    plot([x(i)-capW/2 x(i)+capW/2], [whigh whigh], '-', 'Color', cPerf, 'LineWidth', 1.2);
    plot([x(i)-capW/2 x(i)+capW/2], [wlow  wlow ], '-', 'Color', cPerf, 'LineWidth', 1.2);

    % --- outliers (dots) ---
    if ~isempty(yOut)
        xj = x(i) + (rand(size(yOut))-0.5)*2*outJitter;
        plot(xj, yOut, '.', 'Color', cPerf, 'MarkerSize', 10);
    end
end

% --- [ADD] mean overlay (trend + markers) ---
hold(ax,'on');
hMean = plot(x, meanPerf, '-o', ...
    'Color', cMean, 'LineWidth', 1.4, ...
    'MarkerSize', 5, 'MarkerFaceColor', 'w');

% ---- x axis / title ----
ax.XColor = cText;
set(ax,'XTick',x,'XTickLabel',binLabels);
xlabel(ax,'Attack probability bin');
% title(ax, title_str, 'Interpreter','none', 'FontWeight','bold');
xlim(ax,[0.5, nBins+0.5]);

% Legend (simple & clean)
legend(ax, [b hMean], {'Convergence prob','Mean Rloss'}, ...
    'Location','northwest', 'Interpreter','none');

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


% ================= helper: convert to 0/1 =================
function v01 = toBinary01(v)
    if islogical(v)
        v01 = double(v); return;
    end
    if isnumeric(v)
        v01 = double(v ~= 0);
        v01(isnan(v)) = NaN;
        return;
    end
    if isstring(v), v = cellstr(v); end
    if iscell(v)
        v01 = nan(size(v));
        for k = 1:numel(v)
            s = v{k};
            if ismissing(s) || isempty(s)
                v01(k) = NaN;
            else
                s = lower(string(s));
                if any(s == ["1","true","yes","y"])
                    v01(k) = 1;
                elseif any(s == ["0","false","no","n"])
                    v01(k) = 0;
                else
                    tmp = str2double(s);
                    if isnan(tmp), v01(k) = NaN;
                    else, v01(k) = double(tmp ~= 0); end
                end
            end
        end
        return;
    end
    v01 = double(v ~= 0);
end

% ================= helper: strip folder name =================
function name = stripFolderName(pathstr)
    try
        [~, name, ~] = fileparts(pathstr);
        if isempty(name), name = pathstr; end
    catch
        name = pathstr;
    end
end

% ================= helper: quantile (no toolbox) =================
function q = quantile_noToolbox(x, p)
    x = sort(x(:));
    n = numel(x);
    if n == 0
        q = NaN; return;
    end
    if p <= 0
        q = x(1); return;
    elseif p >= 1
        q = x(end); return;
    end
    % linear interpolation between order stats
    pos = 1 + (n-1)*p;
    lo = floor(pos);
    hi = ceil(pos);
    if lo == hi
        q = x(lo);
    else
        w = pos - lo;
        q = (1-w)*x(lo) + w*x(hi);
    end
end

% ================= helper: IQR (no toolbox) =================
function v = iqr_noToolbox(x)
    q1 = quantile_noToolbox(x, 0.25);
    q3 = quantile_noToolbox(x, 0.75);
    v = q3 - q1;
end
