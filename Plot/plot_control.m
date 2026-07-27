function  plot_control(u,tf)
global ueq1 ueq2
global controller
global system_tran
global attack_times_Cyber_Attack attack_times_Information_Loss;
global dt
global ETC TTC

y_lb =0;
y_ub=1;
x_lb=0;
x_ub=tf;


fig = figure('Name','control law','NumberTitle','off');
setFigureSize(fig, "single");
hold on;
grid on;
box on;


if system_tran == "Original" % transformed dynamics
    u1 = plot(u(1,:),'r-','LineWidth',1);
    u2 = plot(u(2,:),'b:','LineWidth',1);
else
    u1 = plot(u(1,:)+ueq1,'r-','LineWidth',1);
    u2 = plot(u(2,:)+ueq2,'b:','LineWidth',1);
end

if controller == "Static_ETC"
    controller_data = ETC;
elseif controller == "TTC"
    controller_data = TTC;
else
    error('Unsupported controller type');
end


% **绘制攻击时间（网络攻击 - 红色 / 信息丢失 - 紫色）**
cyber_attack_plot = [];  % 存储 Cyber Attack 句柄
info_loss_plot = [];  % 存储 Information Loss 句柄

% **如果 Cyber Attack 非空，则绘制填充区域**
if ~isempty(attack_times_Cyber_Attack)
    for i = 1:length(attack_times_Cyber_Attack)
        % if attack_times_Information_Loss(i) >= tf/dt - controller_data.sampletime
        %     bias = dt;
        % else
        %     bias = controller_data.sampletime(1);
        % end
        bias = dt;

        x_patch = [attack_times_Cyber_Attack(i), attack_times_Cyber_Attack(i) + bias, ...
                   attack_times_Cyber_Attack(i) + bias, attack_times_Cyber_Attack(i)];
        y_patch = [y_lb, y_lb, y_ub, y_ub];

        if i == 1  % 仅第一个 `fill` 进入图例
            cyber_attack_plot = fill(x_patch, y_patch, [1, 0.6, 0.6], ...
                'FaceAlpha', 0.3, 'EdgeColor', 'none', 'DisplayName', 'Cyber Attack Times');
        else
            fill(x_patch, y_patch, [1, 0.6, 0.6], ...
                'FaceAlpha', 0.3, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        end
    end
else
    % **创建不可见的填充对象，仅用于 legend**
    cyber_attack_plot = fill(nan, nan, [1, 0.6, 0.6], 'FaceAlpha', 0.3, 'EdgeColor', 'none', 'DisplayName', 'Cyber Attack Times');
end

% **如果 Information Loss 非空，则绘制填充区域**
if ~isempty(attack_times_Information_Loss)
    for i = 1:length(attack_times_Information_Loss)
        % if attack_times_Information_Loss(i) >= tf/dt - controller_data.sampletime
        %     bias = dt;
        % else
        %     bias = controller_data.sampletime(1);
        % end
        bias = dt;
        x_patch = [attack_times_Information_Loss(i), attack_times_Information_Loss(i) + bias, ...
                   attack_times_Information_Loss(i) + bias, attack_times_Information_Loss(i)];
        y_patch = [y_lb, y_lb, y_ub, y_ub];
        if i == 1  % 仅第一个 `fill` 进入图例
            info_loss_plot = fill(x_patch, y_patch, [0.7, 0.7, 1], ...
                'FaceAlpha', 0.3, 'EdgeColor', 'none', 'DisplayName', 'Information Loss Times');
        else
            fill(x_patch, y_patch, [0.7, 0.7, 1], ...
                'FaceAlpha', 0.3, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        end
    end
else
    % **创建不可见的填充对象，仅用于 legend**
    info_loss_plot = fill(nan, nan, [0.7, 0.7, 1], 'FaceAlpha', 0.3, 'EdgeColor', 'none', 'DisplayName', 'Information Loss Times');
end


xlabel('Time[sec]');
ylabel('Control input u(t)');
% legend('u1','u2');
legend_nonzero( ...
    [u1, u2, cyber_attack_plot, info_loss_plot], ...
    {'u1', 'u2', 'Cyber Attack Times', 'Information Loss Times'}, ...
    {u(1,:), u(2,:), attack_times_Cyber_Attack, attack_times_Information_Loss}, ...
    'best');

xlim([x_lb x_ub])
ylim([y_lb y_ub])
% if controller == "ADP"
%     title('ADP control law of u(t) with input constraints');
% else
%     title('Event-triggered control law of u(t) with input constraints');
% 
% end