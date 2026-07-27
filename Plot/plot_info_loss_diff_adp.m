function plot_info_loss_diff_adp( ...
    file_base_ttc_pi, file_ttc_pi, ...
    file_base_etc_pi, file_etc_pi, file_etc_pi_luen, ...
    file_base_etc_adp, file_etc_adp, file_etc_adp_luen, ...
    region, varargin)
%PLOT_INFO_LOSS_DIFF
% Information Loss 场景：支持 5 条曲线（TTC+PI, ETC+PI, ETC+PI+L, ETC+ADP, ETC+ADP+L）
% 并支持两种模式：
%   - PlotMode='diff'（默认）：每条曲线减去“各自对应的无攻击 baseline”
%       * TTC+PI           -> file_base_ttc_pi
%       * ETC+PI / ETC+PI+L -> file_base_etc_pi
%       * ETC+ADP / ETC+ADP+L -> file_base_etc_adp
%   - PlotMode='raw'：直接画 5 条 n 曲线（无 baseline 差分）
%
% 高亮区间：取 5 个攻击 csv 中 info_flag 的并集。
%
% 依赖字段：t(可选), n1/n2, info_flag(可选)
%
% 可选参数（name-value）：
%   'PlotMode'       : 'diff' | 'raw'
%   'Names'          : 1x5 cell，legend 名称
%   'Title'          : 标题字符串（可空，默认自动）
%   'LegendLocation' : legend 位置（默认 'best'）
%   'PatchAlpha'     : info 区间透明度（默认 0.30）
%   'PatchColor'     : info 区间颜色（默认 [0.7 0.7 1]）
%   'LineWidth'      : 曲线线宽（默认 1.6）
%   'ShowZeroLine'   : diff 模式下是否画 0 线（默认 true）
%   'SavePath'       : 若提供则保存图片（png/pdf/fig 均可由扩展名决定）
%
% 示例：
%   plot_info_loss_diff(base_ttcPI, ttcPI, base_etcPI, etcPI, etcPI_L, base_etcADP, etcADP, etcADP_L, 1);
%   plot_info_loss_diff(..., 1, 'PlotMode','raw');
%   plot_info_loss_diff(..., 2, 'Names',{'TTC+PI','ETC+PI','ETC+PI+L','ETC+ADP','ETC+ADP+L'});

    region = str2double(string(region));   % 兼容 1 / '1' / "1"
    if ~(isscalar(region) && isfinite(region) && (region==1 || region==2))
        error('region 必须为 1 或 2（可传 1/2 或 ''1''/''2'' 或 "1"/"2"）。');
    end

    if nargin < 9
        error(['至少需要 9 个位置参数：', ...
               'base_ttcPI, ttcPI, base_etcPI, etcPI, etcPI_L, base_etcADP, etcADP, etcADP_L, region']);
    end
    if region ~= 1 && region ~= 2
        error('region 只能为 1 或 2。');
    end

    % ---------------- defaults ----------------
    defaults.Names = {'TTC+PI','ETC+PI','ETC+PI+Luenberger','ETC+ADP','ETC+ADP+Luenberger'};
    defaults.PlotMode = 'diff';          % 'diff' or 'raw'
    defaults.Title = '';
    defaults.LegendLocation = 'best';
    defaults.PatchAlpha = 0.30;
    defaults.PatchColor = [0.7 0.7 1];
    defaults.LineWidth = 1.6;
    defaults.ShowZeroLine = true;
    defaults.SavePath = '';

    % ---------------- parse varargin (name-value) ----------------
    p = inputParser;
    p.FunctionName = mfilename;

    addParameter(p,'Names',defaults.Names);
    addParameter(p,'PlotMode',defaults.PlotMode);
    addParameter(p,'Title',defaults.Title);
    addParameter(p,'LegendLocation',defaults.LegendLocation);
    addParameter(p,'PatchAlpha',defaults.PatchAlpha);
    addParameter(p,'PatchColor',defaults.PatchColor);
    addParameter(p,'LineWidth',defaults.LineWidth);
    addParameter(p,'ShowZeroLine',defaults.ShowZeroLine);
    addParameter(p,'SavePath',defaults.SavePath);

    parse(p, varargin{:});
    opt = p.Results;

    names = opt.Names;
    if isstring(names), names = cellstr(names); end
    if ~iscell(names) || numel(names) ~= 5
        error('参数 Names 必须是 1x5 的 cell/string 列表。');
    end

    plotMode = lower(string(opt.PlotMode));
    if plotMode ~= "diff" && plotMode ~= "raw"
        error("PlotMode 只能为 'diff' 或 'raw'。");
    end

    % ---------------- read csv ----------------
    T_base_ttc = readtable(file_base_ttc_pi);
    T_ttc      = readtable(file_ttc_pi);

    T_base_etcPI   = readtable(file_base_etc_pi);
    T_etcPI        = readtable(file_etc_pi);
    T_etcPI_luen   = readtable(file_etc_pi_luen);

    T_base_etcADP  = readtable(file_base_etc_adp);
    T_etcADP       = readtable(file_etc_adp);
    T_etcADP_luen  = readtable(file_etc_adp_luen);

    % ---------------- align length ----------------
    T_len = min([ ...
        height(T_base_ttc), height(T_ttc), ...
        height(T_base_etcPI), height(T_etcPI), height(T_etcPI_luen), ...
        height(T_base_etcADP), height(T_etcADP), height(T_etcADP_luen) ...
    ]);

    T_base_ttc   = T_base_ttc(1:T_len,:);
    T_ttc        = T_ttc(1:T_len,:);
    T_base_etcPI = T_base_etcPI(1:T_len,:);
    T_etcPI      = T_etcPI(1:T_len,:);
    T_etcPI_luen = T_etcPI_luen(1:T_len,:);
    T_base_etcADP= T_base_etcADP(1:T_len,:);
    T_etcADP     = T_etcADP(1:T_len,:);
    T_etcADP_luen= T_etcADP_luen(1:T_len,:);

    % ---------------- time axis ----------------
    tabs = {T_base_ttc,T_ttc,T_base_etcPI,T_etcPI,T_etcPI_luen,T_base_etcADP,T_etcADP,T_etcADP_luen};
    has_t = all(cellfun(@(T) ismember('t', T.Properties.VariableNames), tabs));

    use_t_col = false;
    if has_t
        t0 = T_base_ttc.t;
        use_t_col = true;
        for i = 2:numel(tabs)
            if ~isequal(t0, tabs{i}.t)
                use_t_col = false;
                break;
            end
        end
    end

    if use_t_col
        t = T_base_ttc.t;
    else
        warning('t 列不存在或不一致，改用行索引作为时间轴。');
        t = (1:T_len)';
    end

    % ---------------- pick n1/n2 ----------------
    ncol = sprintf('n%d', region);
    for i = 1:numel(tabs)
        if ~ismember(ncol, tabs{i}.Properties.VariableNames)
            error('CSV 缺少列 %s。', ncol);
        end
    end

    % scenario signals
    y_ttc        = T_ttc.(ncol);
    y_etcPI      = T_etcPI.(ncol);
    y_etcPI_luen = T_etcPI_luen.(ncol);
    y_etcADP     = T_etcADP.(ncol);
    y_etcADP_luen= T_etcADP_luen.(ncol);

    % baselines
    b_ttc      = T_base_ttc.(ncol);
    b_etcPI    = T_base_etcPI.(ncol);
    b_etcADP   = T_base_etcADP.(ncol);

    if plotMode == "diff"
        c1 = y_ttc        - b_ttc;
        c2 = y_etcPI      - b_etcPI;
        c3 = y_etcPI_luen - b_etcPI;
        c4 = y_etcADP     - b_etcADP;
        c5 = y_etcADP_luen- b_etcADP;
        yLabel = sprintf('\\Delta n_{%d} relative to baseline [veh]', region);
    else
        c1 = y_ttc;
        c2 = y_etcPI;
        c3 = y_etcPI_luen;
        c4 = y_etcADP;
        c5 = y_etcADP_luen;
        yLabel = sprintf('n_{%d} [veh]', region);
    end

    % ---------------- info_flag union (5 attack logs) ----------------
    info_any = false(T_len,1);
    scenTabs = {T_ttc, T_etcPI, T_etcPI_luen, T_etcADP, T_etcADP_luen};
    for i = 1:numel(scenTabs)
        if ismember('info_flag', scenTabs{i}.Properties.VariableNames)
            info_any = info_any | logical(scenTabs{i}.info_flag);
        end
    end

    % ---------------- y limits ----------------
    ys = [c1(:); c2(:); c3(:); c4(:); c5(:)];
    if plotMode == "diff" && opt.ShowZeroLine
        ys = [ys; 0];
    end
    y_min = min(ys); y_max = max(ys);
    if y_max == y_min, y_max = y_min + 1; end
    y_margin = 0.05*(y_max - y_min);
    y_lb = y_min - y_margin;
    y_ub = y_max + y_margin;

    % ---------------- plot ----------------
    if region == 1
        region_name = 'Region 1';
    else
        region_name = 'Region 2';
    end

    if strlength(opt.Title) > 0
        ttl = opt.Title;
    else
        if plotMode == "diff"
            ttl = sprintf('%s deviation under Information Loss (5 scenarios)', region_name);
        else
            ttl = sprintf('%s accumulation under Information Loss (5 scenarios)', region_name);
        end
    end

    figure('Name', char(ttl), 'NumberTitle', 'off');
    hold on; grid on; box on;
    set(gca,'looseInset',[0 0 0 0]);

    % ---- info patch (contiguous segments) ----
    info_patch = fill(nan,nan,opt.PatchColor,'FaceAlpha',opt.PatchAlpha,'EdgeColor','none','DisplayName','Information Loss');
    if any(info_any)
        starts = find(diff([false; info_any]) == 1);
        ends   = find(diff([info_any; false]) == -1);

        if T_len > 1
            dt_last = median(diff(double(t)));
            if ~isfinite(dt_last) || dt_last <= 0, dt_last = 1; end
        else
            dt_last = 1;
        end

        for s = 1:numel(starts)
            i0 = starts(s);
            i1 = ends(s);
            t0 = t(i0);
            if i1 < T_len
                t1 = t(i1+1);
            else
                t1 = t(i1) + dt_last;
            end
            x_patch = [t0 t1 t1 t0];
            y_patch = [y_lb y_lb y_ub y_ub];
            htmp = fill(x_patch, y_patch, opt.PatchColor, ...
                'FaceAlpha', opt.PatchAlpha, 'EdgeColor', 'none', ...
                'HandleVisibility', 'off');
            if s == 1
                set(htmp,'HandleVisibility','on','DisplayName','Information Loss');
                info_patch = htmp;
            end
        end
    end

    % ---- curves ----
    lw = opt.LineWidth;
    h = gobjects(1,5);

    h(1) = plot(t, c1, 'r-', 'LineWidth', lw, 'DisplayName', char(names{1}));
    h(2) = plot(t, c2, 'b-', 'LineWidth', lw, 'DisplayName', char(names{2}));
    h(3) = plot(t, c3, 'g-', 'LineWidth', lw, 'DisplayName', char(names{3}));
    h(4) = plot(t, c4, 'm-', 'LineWidth', lw, 'DisplayName', char(names{4}));
    h(5) = plot(t, c5, 'c-', 'LineWidth', lw, 'DisplayName', char(names{5}));

    % ---- zero line (diff mode) ----
    h0 = gobjects(1,1);
    if plotMode == "diff" && opt.ShowZeroLine
        h0 = plot(t, zeros(T_len,1), 'k-', 'LineWidth', 1.2, 'DisplayName', 'Baseline (=0)');
    end

    xlabel('Time step');
    ylabel(yLabel);
    title(char(ttl));
    xlim([t(1), t(end)]);
    ylim([y_lb, y_ub]);

    % ---- legend ----
    if plotMode == "diff" && opt.ShowZeroLine
        legend([h0, h, info_patch], 'Location', opt.LegendLocation);
    else
        legend([h, info_patch], 'Location', opt.LegendLocation);
    end

    hold off;

    % ---- save ----
    if strlength(string(opt.SavePath)) > 0
        sp = char(opt.SavePath);
        [~,~,ext] = fileparts(sp);
        if isempty(ext)
            sp = [sp, '.png'];
        end
        exportgraphics(gcf, sp);
    end
end