function plot_attack_diff(file_base1, file_A, file_B, region, nameA, nameB, file_base2)
%PLOT_ATTACK_DIFF_CSV
%   基于 MFD-Matlab 仿真日志 csv，绘制“相对于基线的偏差曲线”并高亮攻击区间。
%
%   用法：
%     % 情况 1：一个基线，A/B 都与它做差
%     plot_attack_diff_csv(base, A, B, 1, 'TTC', 'ETC');
%
%     % 情况 2：两个基线，A 对基线1，B 对基线2
%     plot_attack_diff_csv(base_TTC, A_TTC_attack, B_ETC_attack, 1, ...
%                          'TTC attack', 'ETC attack', base_ETC);
%
%   输入：
%     file_base1 : 基线1 csv 路径（用于场景 A）
%     file_A     : 场景 A   csv 路径
%     file_B     : 场景 B   csv 路径
%     region     : 1 或 2，对应 n1 / n2
%     nameA      : (可选) 场景 A 名称（legend）
%     nameB      : (可选) 场景 B 名称（legend）
%     file_base2 : (可选) 基线2 csv 路径（用于场景 B）
%
%   csv 字段假定为：
%       t, n1, n2, flow_r1, flow_r2,
%       n1_hat, n2_hat, n1_tilde, n2_tilde,
%       trigger_flag, cyber_flag, info_flag, effective_flag,
%       u12, u21

    if nargin < 4
        error('至少需要 file_base1, file_A, file_B, region 四个参数。');
    end
    if nargin < 5 || isempty(nameA)
        nameA = 'Scenario A';
    end
    if nargin < 6 || isempty(nameB)
        nameB = 'Scenario B';
    end
    if nargin < 7
        file_base2 = [];   % 默认没有第二基线
    end

    if region ~= 1 && region ~= 2
        error('region 只能为 1 或 2。');
    end

    % -------- 1. 读取 csv --------
    T_base1 = readtable(file_base1);
    T_A     = readtable(file_A);
    T_B     = readtable(file_B);

    % 如果有第二个基线，用它；否则 B 也用基线 1
    if ~isempty(file_base2)
        T_base2 = readtable(file_base2);
    else
        T_base2 = T_base1;
    end

    % 对齐长度（取四者最短）
    T_len = min([height(T_base1), height(T_base2), height(T_A), height(T_B)]);
    T_base1 = T_base1(1:T_len, :);
    T_base2 = T_base2(1:T_len, :);
    T_A     = T_A(1:T_len, :);
    T_B     = T_B(1:T_len, :);

    % 时间轴：若四个 t 列完全一致，则用 t，否则用索引
    use_t_col = ismember('t', T_base1.Properties.VariableNames) && ...
                ismember('t', T_base2.Properties.VariableNames) && ...
                ismember('t', T_A.Properties.VariableNames)     && ...
                ismember('t', T_B.Properties.VariableNames)     && ...
                isequal(T_base1.t, T_base2.t) && ...
                isequal(T_base1.t, T_A.t)     && ...
                isequal(T_base1.t, T_B.t);

    if use_t_col
        t = T_base1.t;
    else
        warning('四个 csv 的 t 列不完全一致，改用行索引作为时间轴。');
        t = (1:T_len)';   % 1,2,...,T_len
    end

    % -------- 2. 取区域累积并计算差分 --------
    switch region
        case 1
            base1_n = T_base1.n1;
            base2_n = T_base2.n1;
            A_n     = T_A.n1;
            B_n     = T_B.n1;
            region_name = 'Region 1';
        case 2
            base1_n = T_base1.n2;
            base2_n = T_base2.n2;
            A_n     = T_A.n2;
            B_n     = T_B.n2;
            region_name = 'Region 2';
    end

    % 差分：
    %   场景 A：A_n - base1_n
    %   场景 B：B_n - base2_n （如果没有第二基线，则 = B_n - base1_n）
    diff_A = A_n - base1_n;
    diff_B = B_n - base2_n;
    zero_line = zeros(T_len, 1);

    % -------- 3. y 轴范围 --------
    y_min = min([diff_A; diff_B; zero_line]);
    y_max = max([diff_A; diff_B; zero_line]);
    if y_max == y_min
        y_max = y_min + 1;
    end
    y_margin = 0.05 * (y_max - y_min);
    y_lb = y_min - y_margin;
    y_ub = y_max + y_margin;

    % -------- 4. 攻击标记（四个日志的并集） --------
    cyber_any = false(T_len, 1);
    info_any  = false(T_len, 1);

    if ismember('cyber_flag', T_base1.Properties.VariableNames)
        cyber_any = cyber_any | logical(T_base1.cyber_flag);
    end
    if ismember('cyber_flag', T_base2.Properties.VariableNames)
        cyber_any = cyber_any | logical(T_base2.cyber_flag);
    end
    if ismember('cyber_flag', T_A.Properties.VariableNames)
        cyber_any = cyber_any | logical(T_A.cyber_flag);
    end
    if ismember('cyber_flag', T_B.Properties.VariableNames)
        cyber_any = cyber_any | logical(T_B.cyber_flag);
    end

    if ismember('info_flag', T_base1.Properties.VariableNames)
        info_any = info_any | logical(T_base1.info_flag);
    end
    if ismember('info_flag', T_base2.Properties.VariableNames)
        info_any = info_any | logical(T_base2.info_flag);
    end
    if ismember('info_flag', T_A.Properties.VariableNames)
        info_any = info_any | logical(T_A.info_flag);
    end
    if ismember('info_flag', T_B.Properties.VariableNames)
        info_any = info_any | logical(T_B.info_flag);
    end

    % -------- 5. 画图 --------
    figure('Name', sprintf('%s deviation under attacks', region_name), ...
           'NumberTitle', 'off');
    hold on;
    grid on;
    box on;
    set(gca,'looseInset',[0 0 0 0]);

    % 基线 = 0
    h0 = plot(t, zero_line, 'k-', 'LineWidth', 1.5);
    % 场景 A / B 相对各自基线的差分
    hA = plot(t, diff_A, 'r-', 'LineWidth', 1.5);
    hB = plot(t, diff_B, 'b-', 'LineWidth', 1.5);

    % -------- 6. 高亮攻击区间 --------
    cyber_patch = [];
    info_patch  = [];

    % Cyber Attack 区间（浅红）
    idx_cyber = find(cyber_any);
    if ~isempty(idx_cyber)
        for i = 1:numel(idx_cyber)
            k  = idx_cyber(i);
            t0 = t(k);
            if k < T_len
                t1 = t(k+1);
            else
                t1 = t(k) + 1;  % 最后一格
            end
            x_patch = [t0, t1, t1, t0];
            y_patch = [y_lb, y_lb, y_ub, y_ub];

            if i == 1
                cyber_patch = fill(x_patch, y_patch, [1, 0.6, 0.6], ...
                    'FaceAlpha', 0.3, 'EdgeColor', 'none', ...
                    'DisplayName', 'Cyber Attack');
            else
                fill(x_patch, y_patch, [1, 0.6, 0.6], ...
                    'FaceAlpha', 0.3, 'EdgeColor', 'none', ...
                    'HandleVisibility', 'off');
            end
        end
    else
        cyber_patch = fill(nan, nan, [1, 0.6, 0.6], ...
            'FaceAlpha', 0.3, 'EdgeColor', 'none', ...
            'DisplayName', 'Cyber Attack');
    end

    % Information Loss 区间（浅蓝）
    idx_info = find(info_any);
    if ~isempty(idx_info)
        for i = 1:numel(idx_info)
            k  = idx_info(i);
            t0 = t(k);
            if k < T_len
                t1 = t(k+1);
            else
                t1 = t(k) + 1;
            end
            x_patch = [t0, t1, t1, t0];
            y_patch = [y_lb, y_lb, y_ub, y_ub];

            if i == 1
                info_patch = fill(x_patch, y_patch, [0.7, 0.7, 1], ...
                    'FaceAlpha', 0.3, 'EdgeColor', 'none', ...
                    'DisplayName', 'Information Loss');
            else
                fill(x_patch, y_patch, [0.7, 0.7, 1], ...
                    'FaceAlpha', 0.3, 'EdgeColor', 'none', ...
                    'HandleVisibility', 'off');
            end
        end
    else
        info_patch = fill(nan, nan, [0.7, 0.7, 1], ...
            'FaceAlpha', 0.3, 'EdgeColor', 'none', ...
            'DisplayName', 'Information Loss');
    end

    % -------- 7. 图例 / 坐标轴 --------
    labels = { ...
        'Baseline (=0)', ...
        sprintf('%s - baseline', char(nameA)), ...
        sprintf('%s - baseline', char(nameB)), ...
        'Cyber Attack', ...
        'Information Loss'};
    
    legend([h0, hA, hB, cyber_patch, info_patch], labels, 'Location', 'best');


    h_leg = legend;
    set(h_leg, 'AutoUpdate', 'off');

    xlabel('Time step');
    ylabel(sprintf('\\Delta n_{%d} relative to baseline [veh]', region));
    title(sprintf('%s accumulation deviation under different controllers', region_name));

    xlim([t(1), t(end)]);
    ylim([y_lb, y_ub]);

    hold off;
end
