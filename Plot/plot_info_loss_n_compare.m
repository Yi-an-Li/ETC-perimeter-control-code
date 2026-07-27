function plot_info_loss_n_compare(file_ttc_zoh, file_etc_zoh, file_etc_luen, region, name1, name2, name3)
%PLOT_INFO_LOSS_N_COMPARE
%   Information Loss 场景：把三个场景的“真实 n”画在同一张图里（n1 或 n2）。
%
%   输入：
%     file_ttc_zoh  : TTC+ZOH (InfoLoss) csv
%     file_etc_zoh  : ETC+ZOH (InfoLoss) csv
%     file_etc_luen : ETC+Luenberger (InfoLoss) csv
%     region        : 1 或 2（对应 n1/n2）
%     name1..3      : legend 名（可选）
%
%   csv 字段假定为：t, n1, n2, info_flag（若无 t 用行索引）

    if nargin < 4
        error('至少需要 file_ttc_zoh, file_etc_zoh, file_etc_luen, region 四个参数。');
    end
    if nargin < 5 || isempty(name1), name1 = 'TTC'; end
    if nargin < 6 || isempty(name2), name2 = 'ETC'; end
    if nargin < 7 || isempty(name3), name3 = 'ETC+Luenberger'; end

    if region ~= 1 && region ~= 2
        error('region 只能为 1 或 2。');
    end

    % -------- 1) 读取 --------
    T1 = readtable(file_ttc_zoh);
    T2 = readtable(file_etc_zoh);
    T3 = readtable(file_etc_luen);

    % -------- 2) 对齐长度 --------
    T_len = min([height(T1), height(T2), height(T3)]);
    T1 = T1(1:T_len, :);
    T2 = T2(1:T_len, :);
    T3 = T3(1:T_len, :);

    % -------- 3) 时间轴 --------
    has_t = ismember('t', T1.Properties.VariableNames) && ...
            ismember('t', T2.Properties.VariableNames) && ...
            ismember('t', T3.Properties.VariableNames);

    use_t_col = false;
    if has_t
        use_t_col = isequal(T1.t, T2.t) && isequal(T1.t, T3.t);
    end

    if use_t_col
        t = T1.t;
    else
        warning('三个 csv 的 t 列不一致或不存在，改用行索引作为时间轴。');
        t = (1:T_len)';
    end

    % -------- 4) 取真实 n --------
    if region == 1
        y1 = T1.n1; y2 = T2.n1; y3 = T3.n1;
        region_name = 'Region 1';
    else
        y1 = T1.n2; y2 = T2.n2; y3 = T3.n2;
        region_name = 'Region 2';
    end

    % -------- 5) info_flag 并集（用于高亮）--------
    info_any = false(T_len, 1);
    if ismember('info_flag', T1.Properties.VariableNames), info_any = info_any | logical(T1.info_flag); end
    if ismember('info_flag', T2.Properties.VariableNames), info_any = info_any | logical(T2.info_flag); end
    if ismember('info_flag', T3.Properties.VariableNames), info_any = info_any | logical(T3.info_flag); end

    % -------- 6) y 轴范围 --------
    y_min = min([y1; y2; y3]);
    y_max = max([y1; y2; y3]);
    if y_max == y_min, y_max = y_min + 1; end
    y_margin = 0.05 * (y_max - y_min);
    y_lb = y_min - y_margin;
    y_ub = y_max + y_margin;

    % -------- 7) 画图 --------
    figure('Name', sprintf('%s true n under Information Loss', region_name), 'NumberTitle', 'off');
    hold on; grid on; box on;
    set(gca,'looseInset',[0 0 0 0]);

    % 先画 info patch（背景）
    info_patch = [];
    idx_info = find(info_any);
    if ~isempty(idx_info)
        for i = 1:numel(idx_info)
            k  = idx_info(i);
            t0 = t(k);
            if k < T_len, t1 = t(k+1);
            else,         t1 = t(k) + 1;
            end
            x_patch = [t0, t1, t1, t0];
            y_patch = [y_lb, y_lb, y_ub, y_ub];

            if i == 1
                info_patch = fill(x_patch, y_patch, [0.7, 0.7, 1], ...
                    'FaceAlpha', 0.3, 'EdgeColor', 'none', 'DisplayName', 'Information Loss');
            else
                fill(x_patch, y_patch, [0.7, 0.7, 1], ...
                    'FaceAlpha', 0.3, 'EdgeColor', 'none', 'HandleVisibility', 'off');
            end
        end
    else
        info_patch = fill(nan, nan, [0.7, 0.7, 1], ...
            'FaceAlpha', 0.3, 'EdgeColor', 'none', 'DisplayName', 'Information Loss');
    end

    h1 = plot(t, y1, 'r-', 'LineWidth', 1.6, 'DisplayName', char(name1));
    h2 = plot(t, y2, 'b-', 'LineWidth', 1.6, 'DisplayName', char(name2));
    h3 = plot(t, y3, 'g-', 'LineWidth', 1.6, 'DisplayName', char(name3));

    xlabel('Time step');
    ylabel(sprintf('n_%d [veh]', region));
    title(sprintf('%s true accumulation under Information Loss', region_name));

    xlim([t(1), t(end)]);
    ylim([y_lb, y_ub]);

    legend([h1, h2, h3, info_patch], {char(name1), char(name2), char(name3), 'Information Loss'}, ...
        'Location', 'best');

    hold off;
end
