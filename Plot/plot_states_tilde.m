function  plot_states_tilde(x,x_hat,x_tilde,controller,tf)
tic
global neq1 neq2 neq3 neq4
global system_tran
global ETC TTC dt;
global attack_times_Cyber_Attack attack_times_Information_Loss;

y_lb =2800;
y_ub=5500;
x_lb=0;
x_ub=tf;

%% state dynamics with hitting


fig = figure('Name','State dynamics with hitting','NumberTitle','off');
setFigureSize(fig, "single");
hold on;
grid on;
box on;
set(gca,'looseInset',[0 0 0 0]);

if controller == 'ADP'
    return
end

if controller == "Static_ETC"
    controller_data = ETC;
elseif controller == "TTC"
    controller_data = TTC;
else
    error('Unsupported controller type');
end

if controller_data.Mode == 'Sync' 
    
    if system_tran == "Original"  % transformed dynamics
        I_tilde=plot(x_tilde(1,:)+x_tilde(2,:),'c-');
        J_tilde=plot(x_tilde(3,:)+x_tilde(4,:),'m-');   
        I_hat=plot(x_hat(1,:)+x_hat(2,:),'k-');
        J_hat=plot(x_hat(3,:)+x_hat(4,:),'g-');
        I = plot(x(1, :) + x(2, :), 'r-');
        J = plot(x(3, :) + x(4, :), 'b-'); 

    else
        I_tilde = plot(x_tilde(1,:)+x_tilde(2,:)+neq1+neq2,'c-');
        J_tilde = plot(x_tilde(3,:)+x_tilde(4,:)+neq3+neq4,'m-');
        I_hat = plot(x_hat(1,:)+x_hat(2,:)+neq1+neq2,'k-');
        J_hat = plot(x_hat(3,:)+x_hat(4,:)+neq3+neq4,'g-');
        I = plot(x(1, :) + x(2, :) + neq1 + neq2, 'r-');
        J = plot(x(3, :) + x(4, :) + neq3 + neq4, 'b-');

    end

elseif controller_data.Mode == 'Asyn'
    if system_tran == "Original"  % transformed dynamics
        I_tilde=plot(x_tilde(1,:)+x_tilde(2,:),'c-');
        J_tilde=plot(x_tilde(3,:)+x_tilde(4,:),'m-');   
        I_hat=plot(x_hat(1,:)+x_hat(2,:),'k-');
        J_hat=plot(x_hat(3,:)+x_hat(4,:),'g-');
        I = plot(x(1, :) + x(2, :), 'r-');
        J = plot(x(3, :) + x(4, :), 'b-'); 

    else
        I_tilde = plot(x_tilde(1,:)+x_tilde(2,:)+neq1+neq2,'c-');
        J_tilde = plot(x_tilde(3,:)+x_tilde(4,:)+neq3+neq4,'m-');
        I_hat = plot(x_hat(1,:)+x_hat(2,:)+neq1+neq2,'k-');
        J_hat = plot(x_hat(3,:)+x_hat(4,:)+neq3+neq4,'g-');
        I = plot(x(1, :) + x(2, :) + neq1 + neq2, 'r-');
        J = plot(x(3, :) + x(4, :) + neq3 + neq4, 'b-');


    end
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

% **确保所有图例项正确加入**
legend([I, J, I_hat, J_hat, I_tilde, J_tilde, cyber_attack_plot, info_loss_plot], ...
    {'n1', 'n2', 'n1 hat', 'n2 hat', 'n1 tilde', 'n2 tilde', 'Cyber Attack Times', 'Information Loss Times'}, 'Location', 'best');

% legend([I_tilde, J_tilde, cyber_attack_plot, info_loss_plot], ...
%     {'n1 hat', 'n2 hat', 'Cyber Attack Times', 'Information Loss Times'}, 'Location', 'best');
% **防止 `legend` 自动更新**
h_leg = legend;
set(h_leg, 'AutoUpdate', 'off');

% title('Accumulation in observer side of two regions');
xlabel('Time[sec]');ylabel('Number of vehicles[veh]');
set(I,'LineWidth',1.5);set(J,'LineWidth',1.5);
set(I_hat,'LineWidth',1.5);set(J_hat,'LineWidth',1.5);
set(I_tilde,'LineWidth',1.5);set(J_tilde,'LineWidth',1.5);
xlim([x_lb x_ub])
ylim([y_lb y_ub])
toc
end
