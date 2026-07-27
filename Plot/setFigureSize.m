function setFigureSize(fig, mode)
% setFigureSize 统一设置论文图片尺寸

    if nargin < 1 || isempty(fig)
        fig = gcf;
    end
    if nargin < 2 || isempty(mode)
        mode = "single";
    end

    switch lower(string(mode))
        case "single"
            w = 17;
            h = 12;
        case "double"
            w = 17;
            h = 6;
        otherwise
            error('mode must be "single" or "double"');
    end

    % figure 外框大小
    set(fig, 'Units', 'centimeters');
    set(fig, 'Position', [5, 5, w, h]);

    set(fig, 'PaperUnits', 'centimeters');
    set(fig, 'PaperSize', [w, h]);
    set(fig, 'PaperPosition', [0, 0, w, h]);

    % ===== 关键新增：统一 axes 内框位置 =====
    ax_pos = [0.16, 0.14, 0.78, 0.78];   % [left bottom width height]

    % 后续新建 axes 默认按这个位置
    set(fig, 'DefaultAxesUnits', 'normalized');
    set(fig, 'DefaultAxesPosition', ax_pos);

    drawnow;  % 确保当前 axes/legend 都已经生成

    ax = findall(fig, 'Type', 'axes');
    for k = 1:numel(ax)
        % 跳过 legend / colorbar
        if isa(ax(k), 'matlab.graphics.illustration.Legend') || ...
           isa(ax(k), 'matlab.graphics.illustration.ColorBar')
            continue;
        end

        set(ax(k), 'Units', 'normalized');

        % 不同 MATLAB 版本兼容
        if isprop(ax(k), 'PositionConstraint')
            set(ax(k), 'PositionConstraint', 'innerposition');
        elseif isprop(ax(k), 'ActivePositionProperty')
            set(ax(k), 'ActivePositionProperty', 'position');
        end

        set(ax(k), 'Position', ax_pos);
    end
end