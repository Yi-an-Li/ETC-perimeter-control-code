function plot_info_loss_diff(file_base_ttc, file_ttc_zoh, file_base_etc, file_etc_zoh, file_etc_luen, region, name1, name2, name3)
%PLOT_INFO_LOSS_DIFF
%   Information Loss 场景专用：三种场景分别减去各自 baseline，画在同一张图里，并高亮 info_flag 区间。
%
%   场景对齐规则：
%     - TTC+ZOH 用 file_base_ttc 作为 baseline
%     - ETC+ZOH 和 ETC+Luenberger 共用 file_base_etc 作为 baseline
%
%   用法示例：
%     plot_info_loss_diff( ...
%         base_ttc, ttc_zoh, ...
%         base_etc, etc_zoh, etc_luen, ...
%         1, 'TTC+ZOH', 'ETC+ZOH', 'ETC+Luenberger');
%
%   输入：
%     file_base_ttc : TTC baseline csv
%     file_ttc_zoh  : TTC+ZOH (InfoLoss) csv
%     file_base_etc : ETC baseline csv（供两个 ETC 场景共用）
%     file_etc_zoh  : ETC+ZOH (InfoLoss) csv
%     file_etc_luen : ETC+Luenberger (InfoLoss) csv
%     region        : 1 或 2（对应 n1/n2）
%     name1,name2,name3 : (可选) 三条曲线 legend 名
%
%   依赖 csv 字段：
%     t, n1, n2, info_flag （若无 t 则用行索引）

    if nargin < 6
        error('至少需要 file_base_ttc, file_ttc_zoh, file_base_etc, file_etc_zoh, file_etc_luen, region 六个参数。');
    end
    if nargin < 7 || isempty(name1), name1 = 'TTC'; end
    if nargin < 8 || isempty(name2), name2 = 'ETC'; end
    if nargin < 9 || isempty(name3), name3 = 'ETC+Luenberger'; end

    % if region ~= 1 && region ~= 2
    %     error('region 只能为 1 或 2。');
    % end

    % -------- 1) 读取 csv --------
    T_base_ttc = readtable(file_base_ttc);
    T_ttc      = readtable(file_ttc_zoh);

    T_base_etc = readtable(file_base_etc);
    T_etc_zoh  = readtable(file_etc_zoh);
    T_etc_luen = readtable(file_etc_luen);

    % -------- 2) 对齐长度（取五者最短）--------
    T_len = min([height(T_base_ttc), height(T_ttc), height(T_base_etc), height(T_etc_zoh), height(T_etc_luen)]);
    T_base_ttc = T_base_ttc(1:T_len, :);
    T_ttc      = T_ttc(1:T_len, :);
    T_base_etc = T_base_etc(1:T_len, :);
    T_etc_zoh  = T_etc_zoh(1:T_len, :);
    T_etc_luen = T_etc_luen(1:T_len, :);

    % -------- 3) 时间轴：t 列一致则用 t，否则用索引 --------
    has_t = ismember('t', T_base_ttc.Properties.VariableNames) && ...
            ismember('t', T_ttc.Properties.VariableNames)      && ...
            ismember('t', T_base_etc.Properties.VariableNames)  && ...
            ismember('t', T_etc_zoh.Properties.VariableNames)   && ...
            ismember('t', T_etc_luen.Properties.VariableNames);

    use_t_col = false;
    if has_t
        use_t_col = isequal(T_base_ttc.t, T_ttc.t) && ...
                    isequal(T_base_ttc.t, T_base_etc.t) && ...
                    isequal(T_base_ttc.t, T_etc_zoh.t) && ...
                    isequal(T_base_ttc.t, T_etc_luen.t);
    end

    if use_t_col
        t = T_base_ttc.t;
    else
        warning('五个 csv 的 t 列不完全一致或不存在，改用行索引作为时间轴。');
        t = (1:T_len)';
    end

    % -------- 4) 取 n1/n2 并做差（各自 baseline）--------
    switch region
        case 1
            b_ttc = T_base_ttc.n1;  y_ttc = T_ttc.n1;
            b_etc = T_base_etc.n1;  y_etc_zoh = T_etc_zoh.n1;  y_etc_luen = T_etc_luen.n1;
            region_name = 'Region 1';
        case 2
            b_ttc = T_base_ttc.n2;  y_ttc = T_ttc.n2;
            b_etc = T_base_etc.n2;  y_etc_zoh = T_etc_zoh.n2;  y_etc_luen = T_etc_luen.n2;
            region_name = 'Region 2';
    end

    diff_ttc      = y_ttc      - b_ttc;
    diff_etc_zoh  = y_etc_zoh  - b_etc;
    diff_etc_luen = y_etc_luen - b_etc;

    zero_line = zeros(T_len,1);

    % -------- 5) y 轴范围 --------
    y_min = min([diff_ttc; diff_etc_zoh; diff_etc_luen; zero_line]);
    y_max = max([diff_ttc; diff_etc_zoh; diff_etc_luen; zero_line]);
    if y_max == y_min, y_max = y_min + 1; end
    y_margin = 0.05 * (y_max - y_min);
    y_lb = y_min - y_margin;
    y_ub = y_max + y_margin;

    % -------- 6) info_flag 区间（并集）--------
    info_any = false(T_len,1);
    if ismember('info_flag', T_ttc.Properties.VariableNames)
        info_any = info_any | logical(T_ttc.info_flag);
    end
    if ismember('info_flag', T_etc_zoh.Properties.VariableNames)
        info_any = info_any | logical(T_etc_zoh.info_flag);
    end
    if ismember('info_flag', T_etc_luen.Properties.VariableNames)
        info_any = info_any | logical(T_etc_luen.info_flag);
    end
    % baseline 里通常没有 info_flag；即使有也可加上
    if ismember('info_flag', T_base_ttc.Properties.VariableNames)
        info_any = info_any | logical(T_base_ttc.info_flag);
    end
    if ismember('info_flag', T_base_etc.Properties.VariableNames)
        info_any = info_any | logical(T_base_etc.info_flag);
    end

    % -------- 7) 画图 --------
    figure('Name', sprintf('%s deviation under Information Loss', region_name), 'NumberTitle', 'off');
    hold on; grid on; box on;
    set(gca,'looseInset',[0 0 0 0]);

    % 先画 info patch（让曲线在上层更清晰）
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

    % baseline=0
    h0 = plot(t, zero_line, 'k-', 'LineWidth', 1.5, 'DisplayName', 'Baseline (=0)');

    % 三条差分曲线
    h1 = plot(t, diff_ttc,      'r-', 'LineWidth', 1.5, 'DisplayName', sprintf('%s - baseline', char(name1)));
    h2 = plot(t, diff_etc_zoh,  'b-', 'LineWidth', 1.5, 'DisplayName', sprintf('%s - baseline', char(name2)));
    h3 = plot(t, diff_etc_luen, 'g-', 'LineWidth', 1.5, 'DisplayName', sprintf('%s - baseline', char(name3)));

    xlabel('Time step');
    ylabel(sprintf('\\Delta n_{%d} relative to baseline [veh]', region));
    title(sprintf('%s accumulation deviation under Information Loss', region_name));

    xlim([t(1), t(end)]);
    ylim([y_lb, y_ub]);

    legend([h0, h1, h2, h3, info_patch], ...
        {'Baseline (=0)', ...
         sprintf('%s - baseline', char(name1)), ...
         sprintf('%s - baseline', char(name2)), ...
         sprintf('%s - baseline', char(name3)), ...
         'Information Loss'}, ...
        'Location', 'best');

    hold off;
end
