function plot_mean_variance(target, column_name, varargin)
%PLOT_MEAN_VARIANCE  从多份 csv 中画 mean ± std 阴影图
%
%   方式一：target 为“场景目录”
%       plot_mean_variance('output/log_2025..._Static_ETC_Trans_Static_Cyber_Attack.csv', 'n1');
%
%   方式二：target 为“通配符模式”（兼容旧用法）
%       plot_mean_variance('log_*_Static_ETC_Trans_Static_Cyber_Attack.csv', 'n1');
%
%   可选参数（Name-Value）：
%       'Label'    : 图例标签（默认用 column_name）
%       'Color'    : [r g b] 颜色（默认 [0 0.4470 0.7410]）
%       'Title'    : 图像标题（默认空）
%       'SavePath' : 若非空字符串，则将图片保存到此路径（如 'figure/MeanVar_n1.png'）
%       'DPI'      : 保存分辨率，默认 150
%
%   要求：
%       - 每个 csv 中必须有列 t（时间）和 column_name（例如 'n1'/'n2'/'u12' 等）
%       - 所有文件的 t 必须完全一致，否则报错

    % ---------- 参数解析 ----------
    p = inputParser;
    addRequired(p, 'target',      @(s)ischar(s) || isstring(s));
    addRequired(p, 'column_name', @(s)ischar(s) || isstring(s));
    addParameter(p, 'Label',    '', @(s)ischar(s) || isstring(s));
    addParameter(p, 'Color',    [0 0.4470 0.7410], @(v)isnumeric(v) && numel(v)==3);
    addParameter(p, 'Title',    '', @(s)ischar(s) || isstring(s));
    addParameter(p, 'SavePath', '', @(s)ischar(s) || isstring(s));
    addParameter(p, 'DPI',      150, @(x)isnumeric(x) && isscalar(x));
    addParameter(p, 'XLim', [], @(v)isnumeric(v) && (isempty(v) || numel(v)==2));
    addParameter(p, 'YLim', [], @(v)isnumeric(v) && (isempty(v) || numel(v)==2));
    x_lb = 0; x_ub = 3e4; y_lb = 2800; y_ub = 5500;

    parse(p, target, column_name, varargin{:});
    opt = p.Results;

    target      = char(opt.target);
    column_name = char(opt.column_name);
    label       = char(opt.Label);
    if isempty(label)
        label = column_name;
    end

    % ---------- 1. 收集文件 ----------
    if isfolder(target)
        % 认为 target 是一个目录：读取目录下所有 *.csv
        files = dir(fullfile(target, '*.csv'));
    else
        % 认为 target 是一个通配符模式
        files = dir(target);
    end

    if isempty(files)
        error('plot_mean_variance:NoFiles', ...
              '没有匹配到任何 csv 文件：%s', target);
    end

    nRuns = numel(files);
    fprintf('[INFO] 共找到 %d 个 csv 用于统计：\n', nRuns);
    for k = 1:nRuns
        fprintf('  [%2d] %s\n', k, fullfile(files(k).folder, files(k).name));
    end

    % ---------- 2. 逐个读入，检查时间轴并堆成矩阵 ----------
    t_ref   = [];
    dataMat = [];

    for k = 1:nRuns
        filePath = fullfile(files(k).folder, files(k).name);
        T = readtable(filePath);

        % 检查是否存在 t 和目标列
        if ~ismember('t', T.Properties.VariableNames)
            error('文件 %s 中不存在时间列 t。', files(k).name);
        end
        if ~ismember(column_name, T.Properties.VariableNames)
            error('文件 %s 中不存在列 "%s"。\n可用列：%s', ...
                files(k).name, column_name, ...
                strjoin(T.Properties.VariableNames, ', '));
        end

        t  = T.t;
        yk = T.(column_name);

        if isempty(t_ref)
            % 第一份文件：建立参考时间轴
            t_ref   = t;
            dataMat = zeros(length(t_ref), nRuns);
            dataMat(:,k) = yk;
        else
            % 之后的文件：检查时间轴是否完全一致
            if ~isequal(t_ref, t)
                error('文件 %s 的时间轴与前面文件不同，无法直接求 mean/var。', ...
                      files(k).name);
            end
            dataMat(:,k) = yk;
        end
    end

    % ---------- 3. 计算均值 & 标准差 ----------
    mu    = mean(dataMat, 2);
    sigma = std(dataMat, 0, 2);

    % ---------- 4. 画图（均值 + 阴影带） ----------
    figure('Name', ['MeanVar: ', column_name], 'NumberTitle', 'off');
    hold on;
    grid on;
    box on;

    t = t_ref;

    upper = mu + sigma;
    lower = mu - sigma;

    % 阴影区域
    fill([t; flipud(t)], [upper; flipud(lower)], opt.Color, ...
        'FaceAlpha', 0.15, 'EdgeColor', 'none');

    % 均值实线
    plot(t, mu, 'LineWidth', 1.8, 'Color', opt.Color);

    % ---------- 坐标范围：优先用参数，其次用全局默认 ----------
    if ~isempty(opt.XLim)
        xlim(opt.XLim);
    elseif exist('x_lb','var') && exist('x_ub','var') && ~isempty(x_lb) && ~isempty(x_ub)
        xlim([x_lb x_ub]);
    end
    
    if ~isempty(opt.YLim)
        ylim(opt.YLim);
    elseif exist('y_lb','var') && exist('y_ub','var') && ~isempty(y_lb) && ~isempty(y_ub)
        ylim([y_lb y_ub]);
    end


    xlabel('Time (steps)');
    ylabel(column_name);
    
    % ===== [MOD] 禁用 TeX 解释器，避免 "_" 变成下标 =====
    if ~isempty(opt.Title)
        title(opt.Title, 'Interpreter', 'none');
    end
    legend(label, 'Location', 'best', 'Interpreter', 'none');
    
    set(gca, 'LooseInset', [0 0 0 0]);


    % ---------- 5. 可选保存 ----------
    if ~isempty(opt.SavePath)
        savePath = char(opt.SavePath);
        [outDir, ~, ~] = fileparts(savePath);
        if ~isempty(outDir) && ~exist(outDir, 'dir')
            mkdir(outDir);
        end
        print(gcf, savePath, '-dpng', sprintf('-r%d', opt.DPI));
        fprintf('[OK] 已保存 mean/var 图：%s\n', savePath);
    end
end
