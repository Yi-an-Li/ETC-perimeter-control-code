function legend_nonzero(handles, labels, data_list, location)
% legend_nonzero 仅为非零数据对应的对象创建图例
%
% 用法：
% legend_nonzero(handles, labels, data_list)
% legend_nonzero(handles, labels, data_list, 'best')
%
% 输入：
% handles   : 图形句柄数组，例如 [u1, u2, cyber_attack_plot, info_loss_plot]
% labels    : 图例名称 cell，例如 {'u1','u2','Cyber Attack Times','Information Loss Times'}
% data_list : 与 handles 一一对应的数据 cell，
%             如果对应数据全为0或为空，则不加入图例
% location  : 图例位置，可省略，默认 'best'

    if nargin < 4 || isempty(location)
        location = 'northeast';
    end

    keep = false(1, numel(handles));

    for i = 1:numel(handles)
        if i <= numel(data_list) && ~isempty(data_list{i})
            keep(i) = any(abs(data_list{i}(:)) > eps);
        else
            keep(i) = false;
        end
    end

    if any(keep)
        h_leg = legend(handles(keep), labels(keep), 'Location', location);
        set(h_leg, 'FontSize', 10, 'Box', 'on');
    end
end