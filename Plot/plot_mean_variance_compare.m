function plot_mean_variance_compare(folder_a, folder_b, column_name, varargin)
%PLOT_MEAN_VARIANCE_COMPARE
%   对比两个场景（每个场景一个目录，内含 1.csv...n.csv）的
%   mean ± std 曲线，并可选在背景标出 cyber/info 攻击时间（A/B 并集）。
%
%   说明：
%   - [MOD] load_mean_std_and_flags 优先读取 “纯数字命名”的 csv（1.csv,2.csv,...）
%         避免混入 meta.csv/其它 csv 导致统计错误
%   - [MOD] 增加 DRAW_ATTACK_PATCH 内部开关（默认 false，不作为函数参数）

    % ---------- 参数解析 ----------
    p = inputParser;
    addRequired(p, 'folder_a',   @(s)ischar(s) || isstring(s));
    addRequired(p, 'folder_b',   @(s)ischar(s) || isstring(s));
    addRequired(p, 'column_name',@(s)ischar(s) || isstring(s));
    addParameter(p, 'LabelA',  'A', @(s)ischar(s) || isstring(s));
    addParameter(p, 'LabelB',  'B', @(s)ischar(s) || isstring(s));
    addParameter(p, 'ColorA',  [0 0.4470 0.7410], @(v)isnumeric(v) && numel(v)==3);
    addParameter(p, 'ColorB',  [0.8500 0.3250 0.0980], @(v)isnumeric(v) && numel(v)==3);
    addParameter(p, 'Title',   '', @(s)ischar(s) || isstring(s));
    addParameter(p, 'SavePath','', @(s)ischar(s) || isstring(s));
    addParameter(p, 'DPI',     150, @(x)isnumeric(x) && isscalar(x));

    parse(p, folder_a, folder_b, column_name, varargin{:});
    opt = p.Results;

    folder_a    = char(opt.folder_a);
    folder_b    = char(opt.folder_b);
    column_name = char(opt.column_name);
    labelA      = char(opt.LabelA);
    labelB      = char(opt.LabelB);

    % ---------- [MOD] 背景攻击块开关（默认不画，想画就改 true） ----------
    DRAW_ATTACK_PATCH = false;   % <<<<<< 你想要背景就改成 true

    % ---------- 1. 读入两个场景的数据，算 mean & std & 攻击标记 ----------
    [t_a, mu_a, sig_a, cyber_a, info_a] = load_mean_std_and_flags(folder_a, column_name);
    [t_b, mu_b, sig_b, cyber_b, info_b] = load_mean_std_and_flags(folder_b, column_name);

    % 时间轴必须一致
    if ~isequal(t_a, t_b)
        error('两个场景时间轴不一致，无法直接对比。');
    end
    t = t_a;

    % 两个场景的上下包络
    upper_a = mu_a + sig_a;
    lower_a = mu_a - sig_a;
    upper_b = mu_b + sig_b;
    lower_b = mu_b - sig_b;

    % 全局 y 轴范围
    y_min = min([lower_a; lower_b]);
    y_max = max([upper_a; upper_b]);
    if y_max == y_min
        y_max = y_min + 1;
    end
    margin = 0.05*(y_max - y_min);
    y_lb = y_min - margin;
    y_ub = y_max + margin;

    % 合并 cyber / info 标记（A 与 B 的并集）——这就是 multi 的逻辑
    cyber_any = cyber_a | cyber_b;
    info_any  = info_a  | info_b;

    % ---------- 2. 开始画图 ----------
    figure('Name', ['Compare mean\pmstd: ', column_name], 'NumberTitle', 'off');
    hold on; grid on; box on;

    % ---------- [MOD] 2.1 可选：先画攻击背景（放在最底层，按区间画，避免逐点 fill 很慢） ----------
    hCyber = [];
    hInfo  = [];

    if DRAW_ATTACK_PATCH
        if any(cyber_any)
            intervals_cyber = flags_to_intervals(t, cyber_any);
            for k = 1:size(intervals_cyber,1)
                x1 = intervals_cyber(k,1);
                x2 = intervals_cyber(k,2);
                if isempty(hCyber)
                    hCyber = fill([x1 x2 x2 x1], [y_lb y_lb y_ub y_ub], [1 0.8 0.8], ...
                        'FaceAlpha', 0.3, 'EdgeColor','none', 'DisplayName','Cyber Attack');
                else
                    fill([x1 x2 x2 x1], [y_lb y_lb y_ub y_ub], [1 0.8 0.8], ...
                        'FaceAlpha', 0.3, 'EdgeColor','none', 'HandleVisibility','off');
                end
            end
        end

        if any(info_any)
            intervals_info = flags_to_intervals(t, info_any);
            for k = 1:size(intervals_info,1)
                x1 = intervals_info(k,1);
                x2 = intervals_info(k,2);
                if isempty(hInfo)
                    hInfo = fill([x1 x2 x2 x1], [y_lb y_lb y_ub y_ub], [0.8 0.8 1], ...
                        'FaceAlpha', 0.3, 'EdgeColor','none', 'DisplayName','Information Loss');
                else
                    fill([x1 x2 x2 x1], [y_lb y_lb y_ub y_ub], [0.8 0.8 1], ...
                        'FaceAlpha', 0.3, 'EdgeColor','none', 'HandleVisibility','off');
                end
            end
        end
    end

    % ---------- 2.2 画两个场景的 mean ± std 阴影 + 实线 ----------
    fill([t; flipud(t)], [upper_a; flipud(lower_a)], opt.ColorA, ...
        'FaceAlpha', 0.18, 'EdgeColor','none', 'HandleVisibility','off');

    fill([t; flipud(t)], [upper_b; flipud(lower_b)], opt.ColorB, ...
        'FaceAlpha', 0.18, 'EdgeColor','none', 'HandleVisibility','off');

    hA = plot(t, mu_a, 'LineWidth', 1.8, 'Color', opt.ColorA, 'DisplayName', labelA);
    hB = plot(t, mu_b, 'LineWidth', 1.8, 'Color', opt.ColorB, 'DisplayName', labelB);

    xlabel('Time (steps)');
    ylabel(column_name, 'Interpreter','none');
    if ~isempty(opt.Title)
        title(char(opt.Title), 'Interpreter','none');     % [MOD]
    end
    ylim([y_lb, y_ub]);

    % ---------- 2.3 legend ----------
    legend_handles = [hA, hB];
    legend_labels  = {labelA, labelB};

    if DRAW_ATTACK_PATCH
        if ~isempty(hCyber)
            legend_handles = [legend_handles, hCyber];
            legend_labels  = [legend_labels, {'Cyber Attack'}];
        end
        if ~isempty(hInfo)
            legend_handles = [legend_handles, hInfo];
            legend_labels  = [legend_labels, {'Information Loss'}];
        end
    end

    legend(legend_handles, legend_labels, 'Location','best', 'Interpreter','none'); % [MOD]
    set(gca, 'LooseInset',[0 0 0 0]);

    % ---------- 3. 可选保存 ----------
    if ~isempty(opt.SavePath)
        savePath = char(opt.SavePath);
        [outDir, ~, ~] = fileparts(savePath);
        if ~isempty(outDir) && ~exist(outDir,'dir')
            mkdir(outDir);
        end
        print(gcf, savePath, '-dpng', sprintf('-r%d', opt.DPI));
        fprintf('[OK] 已保存对比图：%s\n', savePath);
    end
end

% ====== [MOD] 从一个目录读 mean/std 和攻击标记（优先读 1.csv,2.csv,...） ======
function [t_ref, mu, sigma, cyber_any, info_any] = load_mean_std_and_flags(folder, column_name)
    files = dir(fullfile(folder, '*.csv'));
    if isempty(files)
        error('目录 %s 中没有找到任何 csv 文件。', folder);
    end

    % ---- [MOD] 优先筛选纯数字 csv：1.csv,2.csv,... 避免误读其它 csv ----
    names = {files.name};
    numMask = ~cellfun(@isempty, regexp(names, '^\d+\.csv$', 'once'));
    if any(numMask)
        files = files(numMask);
        nums = cellfun(@(s) sscanf(s,'%d'), {files.name});
        [~, idx] = sort(nums);
        files = files(idx);
    end

    t_ref      = [];
    dataMat    = [];
    cyberMat   = [];
    infoMat    = [];
    nRuns      = numel(files);

    for k = 1:nRuns
        filePath = fullfile(files(k).folder, files(k).name);
        T = readtable(filePath);

        if ~ismember('t', T.Properties.VariableNames)
            error('文件 %s 缺少时间列 t。', files(k).name);
        end
        if ~ismember(column_name, T.Properties.VariableNames)
            error('文件 %s 中不存在列 "%s"。', files(k).name, column_name);
        end
        if ~ismember('cyber_flag', T.Properties.VariableNames) || ...
           ~ismember('info_flag',   T.Properties.VariableNames)
            error('文件 %s 中缺少 cyber_flag 或 info_flag 列。', files(k).name);
        end

        t   = T.t;
        yk  = T.(column_name);
        cf  = logical(T.cyber_flag);
        inf = logical(T.info_flag);

        if isempty(t_ref)
            t_ref    = t;
            dataMat  = zeros(length(t_ref), nRuns);
            cyberMat = false(length(t_ref), nRuns);
            infoMat  = false(length(t_ref), nRuns);
        else
            if ~isequal(t_ref, t)
                error('目录 %s 中文件 %s 的时间轴与其他文件不一致。', folder, files(k).name);
            end
        end

        dataMat(:,k)  = yk;
        cyberMat(:,k) = cf;
        infoMat(:,k)  = inf;
    end

    mu        = mean(dataMat, 2);
    sigma     = std(dataMat, 0, 2);
    cyber_any = any(cyberMat, 2);
    info_any  = any(infoMat,  2);
end

% ====== 0/1 标记向量 -> 连续区间 ======
function intervals = flags_to_intervals(t, flag_vec)
    flag_vec = logical(flag_vec(:));
    t        = t(:);

    if isempty(flag_vec) || ~any(flag_vec)
        intervals = zeros(0,2);
        return;
    end

    dflag = diff([false; flag_vec; false]);
    idx_start = find(dflag == 1);
    idx_end   = find(dflag == -1) - 1;

    intervals = [t(idx_start), t(idx_end)];
end
