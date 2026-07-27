function plot_compare_series(fileA, fileB, columns, varargin)
%PLOT_COMPARE_SERIES_CSV
%   将两次实验的 n 或 u 等曲线画在一张图上对比（多子图）。
%   要求两份 CSV 的时间轴严格一致（长度相同且逐点值完全相等），否则报错。
%
%   用法示例：
%       plot_compare_series_csv('log_TTC_None_*.csv', 'log_TTC_Attack_*.csv', 'n1');
%       plot_compare_series_csv('a.csv', 'b.csv', {'n1','n2','u12'}, ...
%                               'LabelA','No Attack', ...
%                               'LabelB','Under Attack', ...
%                               'Title','Compare TTC runs', ...
%                               'SaveDir','figure', ...
%                               'DPI',150);
%
%   输入参数
%   ----------
%   fileA, fileB : char / string
%       两次实验的 CSV 路径。
%
%   columns : char / string / cellstr / string array
%       要对比的列名（例如 'n1'、'n2'、'u12'、'u21' 等）。
%       传入单个列名会生成 1 张图；传入列表会生成多行子图。
%
%   可选 name-value 参数
%   ---------------------
%   'LabelA' : char
%       第一条实验曲线的图例（默认用 fileA 的文件名 stem）。
%
%   'LabelB' : char
%       第二条实验曲线的图例（默认用 fileB 的文件名 stem）。
%
%   'Title' : char
%       整体标题（对应 Python 中的 title）。
%
%   'SaveDir' : char
%       若提供目录，则函数会在该目录下按时间戳保存一张
%       "<YYYYMMDD_HHMMSS>_Compare_in_Accumulation.png" 的图片。
%       若不提供，则不保存，只显示。
%
%   'DPI' : double
%       保存图片的分辨率（默认 160）。

    % -------- 0. 解析参数 --------
    p = inputParser;
    addRequired(p, 'fileA', @(s)ischar(s) || isstring(s));
    addRequired(p, 'fileB', @(s)ischar(s) || isstring(s));
    % columns 单独处理
    addParameter(p, 'LabelA', '', @(s)ischar(s) || isstring(s));
    addParameter(p, 'LabelB', '', @(s)ischar(s) || isstring(s));
    addParameter(p, 'Title',  '', @(s)ischar(s) || isstring(s));
    addParameter(p, 'SaveDir','', @(s)ischar(s) || isstring(s));
    addParameter(p, 'DPI',    160, @(x)isnumeric(x) && isscalar(x) && x>0);

    % 把 columns 从位置参数挪进来（inputParser 不太好混位置+自定义）
    parse(p, fileA, fileB, varargin{:});
    labelA  = char(p.Results.LabelA);
    labelB  = char(p.Results.LabelB);
    ttl     = char(p.Results.Title);
    saveDir = char(p.Results.SaveDir);
    dpi     = p.Results.DPI;

    fileA = char(fileA);
    fileB = char(fileB);

    % -------- 1. 读取 CSV --------
    T_a = readtable(fileA);
    T_b = readtable(fileB);

    % 时间列名假定为 't'
    if ~ismember('t', T_a.Properties.VariableNames) || ...
       ~ismember('t', T_b.Properties.VariableNames)
        error('两份 CSV 中都必须包含名为 "t" 的时间列。');
    end

    t_a = T_a.t;
    t_b = T_b.t;

    % —— 严格时间轴一致性检查 —— %
    if length(t_a) ~= length(t_b) || ~isequal(t_a, t_b)
        error(['时间轴不一致：\n' ...
               '- %s: 长度=%d, 首尾=(%g, %g)\n' ...
               '- %s: 长度=%d, 首尾=(%g, %g)\n' ...
               '请确保两次实验使用相同的采样步长与时长，或先对齐后再画。'], ...
               fileA, length(t_a), t_a(1), t_a(end), ...
               fileB, length(t_b), t_b(1), t_b(end));
    end

    % -------- 2. 规范 columns 列表 --------
    if ischar(columns) || isstring(columns)
        cols = {char(columns)};
    elseif iscellstr(columns) || isstring(columns)
        cols = cellstr(columns);
    else
        error('columns 必须是 char/string 或 cellstr/string array。');
    end

    % 检查每个列名在两个表中都存在
    for i = 1:numel(cols)
        c = cols{i};
        miss_a = ~ismember(c, T_a.Properties.VariableNames);
        miss_b = ~ismember(c, T_b.Properties.VariableNames);
        if miss_a || miss_b
            error('找不到列 "%s"（%s 是否包含：%d；%s 是否包含：%d）。\n%s 可用列：\n- %s: %s\n- %s: %s', ...
                  c, ...
                  fileA, ~miss_a, ...
                  fileB, ~miss_b, ...
                  '请检查列名是否正确。', ...
                  fileA, strjoin(T_a.Properties.VariableNames, ', '), ...
                  fileB, strjoin(T_b.Properties.VariableNames, ', '));
        end
    end

    % 默认 label：文件名（不含路径和后缀）
    if isempty(labelA)
        [~, stemA, ~] = fileparts(fileA);
        labelA = stemA;
    end
    if isempty(labelB)
        [~, stemB, ~] = fileparts(fileB);
        labelB = stemB;
    end

    % -------- 3. 画图 --------
    nrows = numel(cols);
    figsize = [10, 3.4 * nrows];  % 这个只是逻辑上的，MATLAB 用 Position 调整

    % 创建 figure
    fig = figure('Name', 'Compare Series', 'NumberTitle', 'off');
    % 尝试让大小略接近 Python 逻辑（单位是像素）
    set(fig, 'Units', 'pixels');
    pos = get(fig, 'Position');
    pos(3) = 80 * figsize(1);       % 粗略比例
    pos(4) = 80 * figsize(2) / 10;  % 保持纵横比
    set(fig, 'Position', pos);

    % 为每个列创建一个 subplot
    for i = 1:nrows
        c = cols{i};
        ax = subplot(nrows, 1, i);
        hold(ax, 'on');
        plot(ax, t_a, T_a.(c), 'LineWidth', 1.6, 'Color', [0 0 0]+0.1, 'DisplayName', labelA);
        plot(ax, t_b, T_b.(c), 'LineWidth', 1.6, 'LineStyle', '--', 'Color', [0 0 0]+0.6, 'DisplayName', labelB);
        ylabel(ax, c, 'Interpreter','none');
        grid(ax, 'on');
        set(ax, 'GridLineStyle', ':', 'GridAlpha', 0.6);
        legend(ax, 'Location', 'best', 'Box', 'off');
        if i < nrows
            set(ax, 'XTickLabel', []);   % 上面几个 subplot 不显示 x 轴标签
        else
            xlabel(ax, 'Time (steps)');
        end
    end

    if ~isempty(ttl)
        sgtitle(ttl, 'Interpreter','none');   % 相当于 fig.suptitle
    end

    % 自适应布局
    tightfig_if_possible(fig);

    % -------- 4. 保存图片（如果需要） --------
    if ~isempty(saveDir)
        if ~exist(saveDir, 'dir')
            mkdir(saveDir);
        end
        stamp = datestr(now, 'yyyymmdd_HHMMSS');
        outFile = fullfile(saveDir, sprintf('%s_Compare_in_Accumulation.png', stamp));

        % 用 print 设置分辨率
        print(fig, outFile, '-dpng', sprintf('-r%d', dpi));
        fprintf('[OK] 已保存：%s\n', outFile);
    end
end

function tightfig_if_possible(fig)
% 尝试“紧缩”布局，类似 matplotlib 的 tight_layout。
    if nargin < 1
        fig = gcf;
    end
    try
        % R2018b+ 有 tiledlayout/tile，或者 layoutTight
        % 这里简单用 outerposition 调整一点间距
        drawnow;
        outerpos = get(fig, 'OuterPosition');
        outerpos(2) = outerpos(2) + 30;
        outerpos(4) = outerpos(4) - 30;
        set(fig, 'OuterPosition', outerpos);
    catch
        % 不支持就忽略
    end
end
