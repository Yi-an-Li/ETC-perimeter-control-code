function plot_mean_variance_multi(folders, column_name, varargin)
%PLOT_MEAN_VARIANCE_MULTI
%   多场景对比：每个场景一个目录（内含 1.csv..n.csv + meta.json）
%   在同一张图里画每个场景的 mean ± std，并标出攻击背景（全场景并集）。
%
% 用法：
%   folders = {
%     'output/log_..._TTC_Cyber_Attack_int0p20', ...
%     'output/log_..._TTC_Cyber_Attack_int0p30', ...
%     'output/log_..._TTC_Cyber_Attack_int0p40', ...
%     'output/log_..._TTC_Cyber_Attack_int0p50'
%   };
%   plot_mean_variance_multi(folders, 'n1', ...
%       'Title','Region 1: mean \pm std under different intensities', ...
%       'SavePath', fullfile('output','figure','multi_intensity_n1.png'));
%
% 可选参数：
%   'Labels'   : cellstr，和 folders 等长；不给则自动从 meta 生成
%   'Colors'   : Kx3 颜色矩阵；不给则用 lines(K)
%   'Title'    : 标题
%   'SavePath' : 保存路径
%   'DPI'      : 分辨率
%   'XLim'/'YLim': 轴范围

    % -------- 参数解析 --------
    p = inputParser;
    addRequired(p, 'folders', @(x) iscell(x) || isstring(x));
    addRequired(p, 'column_name', @(s)ischar(s) || isstring(s));

    addParameter(p, 'Labels', {}, @(x) iscell(x) || isstring(x));
    addParameter(p, 'Colors', [], @(v) isnumeric(v) && (isempty(v) || size(v,2)==3));
    addParameter(p, 'Title',  '', @(s)ischar(s) || isstring(s));
    addParameter(p, 'SavePath','', @(s)ischar(s) || isstring(s));
    addParameter(p, 'DPI',    150, @(x)isnumeric(x) && isscalar(x));
    addParameter(p, 'XLim', [], @(v)isnumeric(v) && (isempty(v) || numel(v)==2));
    addParameter(p, 'YLim', [], @(v)isnumeric(v) && (isempty(v) || numel(v)==2));
    addParameter(p, 'LabelMode', 'intensity', @(s)ischar(s) || isstring(s));  % [MOD]

    parse(p, folders, column_name, varargin{:});
    opt = p.Results;

    column_name = char(opt.column_name);

    if isstring(opt.folders)
        folders = cellstr(opt.folders);
    else
        folders = opt.folders;
    end
    K = numel(folders);
    if K < 1
        error('folders 不能为空。');
    end

    % Labels
    if isempty(opt.Labels)
        labels = cell(K,1);
        for i = 1:K
            meta = read_meta_from_folder(folders{i});
            labels{i} = meta_to_label(meta, folders{i}, char(opt.LabelMode));   % [MOD]
        end
    else
        if isstring(opt.Labels)
            labels = cellstr(opt.Labels);
        else
            labels = opt.Labels;
        end
        if numel(labels) ~= K
            error('Labels 数量必须与 folders 相同。');
        end
    end

    % Colors
    if isempty(opt.Colors)
        colors = lines(K);
    else
        colors = opt.Colors;
        if size(colors,1) < K
            error('Colors 行数不足，至少需要 Kx3。');
        end
        colors = colors(1:K,:);
    end

    % -------- 读入每个场景 mean/std/flags --------
    t_ref = [];
    MU = [];
    SIG = [];
    cyberMat = [];
    infoMat  = [];

    for i = 1:K
        folder = folders{i};
        [t_i, mu_i, sig_i, cyber_i, info_i] = load_mean_std_and_flags(folder, column_name);

        if isempty(t_ref)
            t_ref = t_i;
            N = numel(t_ref);
            MU = zeros(N, K);
            SIG = zeros(N, K);
            cyberMat = false(N, K);
            infoMat  = false(N, K);
        else
            if ~isequal(t_ref, t_i)
                error('时间轴不一致：%s 与前面场景不同。', folder);
            end
        end

        MU(:,i) = mu_i;
        SIG(:,i)= sig_i;
        cyberMat(:,i) = cyber_i;
        infoMat(:,i)  = info_i;
    end

    t = t_ref;

    % 全局 y 轴（覆盖所有场景）
    upperAll = MU + SIG;
    lowerAll = MU - SIG;
    y_min = min(lowerAll, [], 'all');
    y_max = max(upperAll, [], 'all');
    if y_max == y_min, y_max = y_min + 1; end
    margin = 0.05*(y_max - y_min);
    y_lb = y_min - margin;
    y_ub = y_max + margin;

    cyber_any = any(cyberMat, 2);
    info_any  = any(infoMat,  2);

    % -------- 画图 --------
    figure('Name', ['Multi mean\pmstd: ', column_name], 'NumberTitle', 'off');
    hold on; grid on; box on;

    % 背景攻击（用区间，避免逐点 fill 很慢）
    hCyber = [];
    hInfo  = [];

    DRAW_ATTACK_PATCH = false;   % 改成 true 才画

    if DRAW_ATTACK_PATCH
        if any(cyber_any)
            intervals = flags_to_intervals(t, cyber_any);
            for k = 1:size(intervals,1)
                x1 = intervals(k,1); x2 = intervals(k,2);
                if isempty(hCyber)
                    hCyber = fill([x1 x2 x2 x1], [y_lb y_lb y_ub y_ub], [1 0.8 0.8], ...
                        'FaceAlpha', 0.25, 'EdgeColor','none', 'DisplayName','Cyber Attack');
                else
                    fill([x1 x2 x2 x1], [y_lb y_lb y_ub y_ub], [1 0.8 0.8], ...
                        'FaceAlpha', 0.25, 'EdgeColor','none', 'HandleVisibility','off');
                end
            end
        end
    
        if any(info_any)
            intervals = flags_to_intervals(t, info_any);
            for k = 1:size(intervals,1)
                x1 = intervals(k,1); x2 = intervals(k,2);
                if isempty(hInfo)
                    hInfo = fill([x1 x2 x2 x1], [y_lb y_lb y_ub y_ub], [0.8 0.8 1], ...
                        'FaceAlpha', 0.25, 'EdgeColor','none', 'DisplayName','Information Loss');
                else
                    fill([x1 x2 x2 x1], [y_lb y_lb y_ub y_ub], [0.8 0.8 1], ...
                        'FaceAlpha', 0.25, 'EdgeColor','none', 'HandleVisibility','off');
                end
            end
        end
    end


    % 每个场景：阴影 + 均值线
    hLines = gobjects(K,1);
    for i = 1:K
        mu = MU(:,i);
        sig= SIG(:,i);
        upper = mu + sig;
        lower = mu - sig;

        fill([t; flipud(t)], [upper; flipud(lower)], colors(i,:), ...
            'FaceAlpha', 0.12, 'EdgeColor','none', 'HandleVisibility','off');

        hLines(i) = plot(t, mu, 'LineWidth', 1.8, 'Color', colors(i,:), ...
            'DisplayName', labels{i});
    end

    xlabel('Time (steps)');
    ylabel(column_name);

    if ~isempty(opt.Title)
        title(char(opt.Title), 'Interpreter','none');
    end

    % 坐标范围
    if ~isempty(opt.YLim)
        ylim(opt.YLim);
    else
        ylim([y_lb, y_ub]);
    end
    if ~isempty(opt.XLim)
        xlim(opt.XLim);
    end

    % legend：线 + 攻击
    legend_handles = hLines(:).';
    legend_labels  = labels(:).';
    if ~isempty(hCyber)
        legend_handles = [legend_handles, hCyber];
        legend_labels  = [legend_labels, {'Cyber Attack'}];
    end
    if ~isempty(hInfo)
        legend_handles = [legend_handles, hInfo];
        legend_labels  = [legend_labels, {'Information Loss'}];
    end

    legend(legend_handles, legend_labels, 'Location','best', 'Interpreter','none');
    set(gca, 'LooseInset',[0 0 0 0]);

    % 保存
    if ~isempty(opt.SavePath)
        savePath = char(opt.SavePath);
    
        % --- 取控制器名（用于占位符替换）---
        meta0 = read_meta_from_folder(folders{1});
        ctrl0 = '';
        if isfield(meta0,'controller'), ctrl0 = char(string(meta0.controller)); end
        if isempty(ctrl0), ctrl0 = 'UNKNOWN_CTRL'; end
    
        % --- 时间戳 ---
        ts = datestr(now, 'yyyymmdd_HHMMSS');
    
        % --- [ADD] 支持占位符 ---
        savePath = strrep(savePath, '{controller}', ctrl0);
        savePath = strrep(savePath, '{ts}', ts);
        savePath = strrep(savePath, '{col}', column_name);
    
        % --- [ADD] 兼容旧写法：如果你误写了 %s，就把它替换成 ctrl0 ---
        savePath = strrep(savePath, '%s', ctrl0);
    
        % --- [ADD] 如果 SavePath 传的是文件夹，就自动生成文件名 ---
        if isfolder(savePath)
            savePath = fullfile(savePath, sprintf('%s_%s_multi_intensity_%s.png', ts, ctrl0, column_name));
        else
            % 如果像 output/figure/ 这样以分隔符结尾，也当作文件夹
            if endsWith(savePath, filesep)
                savePath = fullfile(savePath, sprintf('%s_%s_multi_intensity_%s.png', ts, ctrl0, column_name));
            end
        end
    
        [outDir, ~, ~] = fileparts(savePath);
        if ~isempty(outDir) && ~exist(outDir,'dir')
            mkdir(outDir);
        end
        print(gcf, savePath, '-dpng', sprintf('-r%d', opt.DPI));
        fprintf('[OK] 已保存多场景对比图：%s\n', savePath);
    end

end

% ====== 从一个目录读 mean/std 和攻击标记（并集：某时刻任一 run 被攻击则为 true） ======
function [t_ref, mu, sigma, cyber_any, info_any] = load_mean_std_and_flags(folder, column_name)
    files = dir(fullfile(folder, '*.csv'));
    if isempty(files)
        error('目录 %s 中没有找到任何 csv 文件。', folder);
    end

    % 优先读取 1.csv,2.csv,...（纯数字名），避免误读别的 csv
    names = {files.name};
    numMask = ~cellfun(@isempty, regexp(names, '^\d+\.csv$', 'once'));
    if any(numMask)
        files = files(numMask);
        % 按数字排序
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
        if ~ismember('cyber_flag', T.Properties.VariableNames) || ~ismember('info_flag', T.Properties.VariableNames)
            error('文件 %s 中缺少 cyber_flag 或 info_flag 列。', files(k).name);
        end

        t  = T.t;
        yk = T.(column_name);
        cf = logical(T.cyber_flag);
        inf= logical(T.info_flag);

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

% ====== 0/1 标记 -> 连续区间 ======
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

% ====== 从 folder 读取 meta.json（找不到就返回 struct()） ======
function meta = read_meta_from_folder(folder)
    meta = struct();

    if ~isfolder(folder)
        return;
    end

    cand = {
        fullfile(folder, '1_meta.json')
    };

    % 如果没有 meta.json，尝试 *_meta.json
    if ~exist(cand{1}, 'file')
        d = dir(fullfile(folder, 'meta.json'));
        if ~isempty(d)
            cand = {fullfile(d(1).folder, d(1).name)};
        else
            return;
        end
    end

    try
        txt = fileread(cand{1});
        meta = jsondecode(txt);
    catch
        meta = struct();
    end
end

% ====== meta -> label（你可按自己的 meta 字段名微调） ======
function s = meta_to_label(meta, folder, mode)
    if nargin < 3, mode = 'intensity'; end
    folder = char(folder);

    % 1) 尝试从 meta 里拿强度
    val = [];
    if isfield(meta, 'ATTACK_INTENSITY'), val = meta.ATTACK_INTENSITY; end
    if isempty(val) && isfield(meta, 'attack_intensity'), val = meta.attack_intensity; end
    if isempty(val) && isfield(meta, 'intensity'), val = meta.intensity; end

    % 2) meta 没有的话，从 folder 名字里猜（支持 0p20 / 0.20 / int0p20 / intensity0.20）
    if isempty(val)
        m = regexp(folder, '(intensity|int)[=_-]?(\d+p\d+|\d+\.\d+|\d+)', 'tokens', 'once');
        if ~isempty(m)
            raw = m{2};
            raw = strrep(raw, 'p', '.');     % 0p20 -> 0.20
            val = str2double(raw);
        end
    end

    if strcmpi(mode, 'intensity')
        if ~isempty(val) && ~isnan(val)
            bin_w = 0.1;
    
            x = abs(double(val));     % 你要的是绝对值分箱
    
            % 右闭区间：0.3 -> 0.2-0.3；0 -> 0-0.1
            if x <= 0
                upper = bin_w;
            else
                upper = ceil(x/bin_w) * bin_w;
            end
            lower = max(0, upper - bin_w);
    
            % 让 0.0 显示成 0（美观）
            fmt = @(z) regexprep(sprintf('%.1f', z), '\.0$', '');
    
            s = sprintf('|ATTACK_INTENSITY| in [%s,%s]', fmt(lower), fmt(upper));
        else
            s = 'ATTACK_INTENSITY=?';
        end
        return;
    end


    % 其它模式（保留扩展空间）
    parts = {};
    if isfield(meta, 'controller'), parts{end+1} = string(meta.controller); end
    if isfield(meta, 'Attack_mode'), parts{end+1} = string(meta.Attack_mode); end
    if ~isempty(val) && ~isnan(val), parts{end+1} = "int=" + sprintf('%.2f', double(val)); end
    if isempty(parts)
        [~, name] = fileparts(folder);
        s = name;
    else
        s = char(strjoin(string(parts), " | "));
    end
end


function folderName = meta_safe_foldername(meta)
    % 若 meta 里没有 folder，返回空；这里只是防止报错
    folderName = '';
    if isfield(meta,'folder')
        folderName = char(meta.folder);
    end
end
