function  plot_states(x,neqArray,controller,tf)
global neq1 neq2 neq3 neq4
global system_tran
global ETC TTC dt;
global attack_times_Cyber_Attack attack_times_Information_Loss;
global effective_attack_time

tic

y_lb =2800;
y_ub=5500;
x_lb=0;
x_ub=tf;

marker_color=['g','y'];

%% state dynamics
fig = figure('Name','State dynamics','NumberTitle','off');
setFigureSize(fig, "single");
hold on;
grid on;
box on;
set(gca,'looseInset',[0 0 0 0]);

if system_tran == "Original" % transformed dynamics
    I=plot(x(1,:)+x(2,:),'r-');J=plot(x(3,:)+x(4,:),'b-');
else
    I=plot(x(1,:)+x(2,:)+neq1+neq2,'r-');J=plot(x(3,:)+x(4,:)+neq3+neq4,'b-');
end

% title('Accumulation trajectory of two regions');
xlabel('Time[sec]');ylabel('Number of vehicles[veh]');
legend_nonzero( ...
    [I, J], ...
    {'n1', 'n2'}, ...
    {x(1,:) + x(2,:), x(3,:) + x(4,:)}, ...
    'best');
set(I,'LineWidth',1.5);set(J,'LineWidth',1.5);
xlim([x_lb x_ub])
ylim([y_lb y_ub])

if controller == 'ADP'
    return
end

%% state dynamics with hitting

fig2 = figure('Name','State dynamics with hitting','NumberTitle','off');
setFigureSize(fig2, "single");
hold on;
grid on;
box on;
set(gca,'looseInset',[0 0 0 0]);

if controller == "Static_ETC"
    controller_data = ETC;
elseif controller == "TTC"
    controller_data = TTC;
else
    error('Unsupported controller type');
end

if controller_data.Mode == 'Sync' 
    trigger_state = zeros(2, 1);
    effective_attack_state = zeros(2, 1);
    
    if system_tran == "Original"  % transformed dynamics
        I = plot(x(1, :) + x(2, :), 'r-');
        J = plot(x(3, :) + x(4, :), 'b-');  % state trajectory

        for i = 1:length(controller_data.trigger_time)  % hitting time
            trigger_state(1, i) = controller_data.trigger_time(i);
            trigger_state(2, i) = x(1, controller_data.trigger_time(i)) + x(2, controller_data.trigger_time(i));
        end

        for i = 1:length(effective_attack_time)  % effective attack time
            effective_attack_state(1, i) = effective_attack_time(i);
            effective_attack_state(2, i) = x(1, effective_attack_time(i)) + x(2, effective_attack_time(i));
        end

    else
        I = plot(x(1, :) + x(2, :) + neq1 + neq2, 'r-');
        J = plot(x(3, :) + x(4, :) + neq3 + neq4, 'b-');  % state trajectory

        for i = 1:length(controller_data.trigger_time)  % hitting time
            trigger_state(1, i) = controller_data.trigger_time(i);
            trigger_state(2, i) = x(1, controller_data.trigger_time(i)) + x(2, controller_data.trigger_time(i)) + neq1 + neq2;
        end
        for i = 1:length(effective_attack_time)  % effective attack time
            effective_attack_state(1, i) = effective_attack_time(i);
            effective_attack_state(2, i) = x(1, effective_attack_time(i)) + x(2, effective_attack_time(i))+ neq1 + neq2;
        end
    end
    trigger_plot = plot(trigger_state(1, :), trigger_state(2, :), 'o', 'MarkerSize', 5, 'MarkerFaceColor', 'g');
    effective_attack_plot = plot(effective_attack_state(1, :), effective_attack_state(2, :), 'o', 'MarkerSize', 5, 'MarkerFaceColor', 'r');

elseif controller_data.Mode == 'Asyn'

    if system_tran == "Original"  % transformed dynamics
        I = plot(x(1, :) + x(2, :), 'r-');
        J = plot(x(3, :) + x(4, :), 'b-');  % state trajectory

        for j = 1:length(controller_data.tau)
            trigger_state = zeros(2, 1);
            effective_attack_state = zeros(2, 1);

            for i = 1:length(controller_data.trigger_time{j})  % hitting time
                trigger_state(1, i) = controller_data.trigger_time{j}(i);
                trigger_state(2, i) = x(2 * j - 1, controller_data.trigger_time{j}(i)) + x(2 * j, controller_data.trigger_time{j}(i));
            end

            for i = 1:length(effective_attack_time{j})  % effective attack time
                effective_attack_state(1, i) = effective_attack_time{j}(i);
                effective_attack_state(2, i) = x(1, effective_attack_time{j}(i)) + x(2, effective_attack_time{j}(i));
            end

            trigger_plot = plot(trigger_state(1, :), trigger_state(2, :), 'o', 'MarkerSize', 5, 'MarkerFaceColor', marker_color(j));
            effective_attack_plot = plot(effective_attack_state(1, :), effective_attack_state(2, :), 'o', 'MarkerSize', 5, 'MarkerFaceColor', 'r');
        end

    else
        I = plot(x(1, :) + x(2, :) + neq1 + neq2, 'r-');
        J = plot(x(3, :) + x(4, :) + neq3 + neq4, 'b-');  % state trajectory

        for j = 1:length(controller_data.tau)
            trigger_state = zeros(2, 1);
            effective_attack_state = zeros(2, 1);
            for i = 1:length(controller_data.trigger_time{j})  % hitting time
                trigger_state(1, i) = controller_data.trigger_time{j}(i);
                trigger_state(2, i) = x(2 * j - 1, controller_data.trigger_time{j}(i)) + x(2 * j, controller_data.trigger_time{j}(i)) + neqArray(2 * j - 1) + neqArray(2 * j);
            end

            for i = 1:length(effective_attack_time{j})  % effective attack time
                effective_attack_state(1, i) = effective_attack_state{j}(i);
                effective_attack_state(2, i) = x(2 * j - 1, effective_attack_state{j}(i)) + x(2 * j, controller_data.effective_attack_state{j}(i)) + neqArray(2 * j - 1) + neqArray(2 * j);
            end

            trigger_plot = plot(trigger_state(1, :), trigger_state(2, :), 'o', 'MarkerSize', 5, 'MarkerFaceColor', marker_color(j));
            effective_attack_plot = plot(effective_attack_state(1, :), effective_attack_state(2, :), 'o', 'MarkerSize', 5, 'MarkerFaceColor', 'r');
        end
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
legend_nonzero( ...
    [I, J, trigger_plot, effective_attack_plot, cyber_attack_plot, info_loss_plot], ...
    {'n1', 'n2', 'Trigger Times', 'Effective Attack Times', 'Cyber Attack Times', 'Information Loss Times'}, ...
    {x(1,:) + x(2,:), ...
     x(3,:) + x(4,:), ...
     controller_data.trigger_time, ...
     effective_attack_time, ...
     attack_times_Cyber_Attack, ...
     attack_times_Information_Loss}, ...
    'best');



% **防止 `legend` 自动更新**
h_leg = legend;
if ~isempty(h_leg)
    set(h_leg, 'AutoUpdate', 'off');
end



% title('Accumulation trajectory of two regions');
xlabel('Time[sec]');ylabel('Number of vehicles[veh]');
% legend('n1','n2','trigger times','cyber attack times','information loss times');
% legend('n1','n2','trigger times','attack_time');
set(I,'LineWidth',1.5);set(J,'LineWidth',1.5);
xlim([x_lb x_ub])
ylim([y_lb y_ub])
toc
end