function [x, x_hat, x_tilde, x_control_input, u, cost_tot_all, cost_state_all, cost_control_all, delta_k_N_mat, ek_t_N_mat ] = Simulate_fix_step(Ntilde_initial,ueqArray, tf, Wo, Epis)
%Simulate_fix_step

global dt
global Sensor_Observer
global C L
global system_tran
global controller ETC TTC
global effective_attack_time

global CONTROL_LAW

if controller == "Static_ETC"
    controller_data = ETC;
elseif controller == "TTC"
    controller_data = TTC;  
else
    error('Unsupported controller type');
end


%% [MOD-1] 统一时间长度 & 修复 x(:,t+1) 越界
% WHY: 你后面写了 x(:,t+1)=...，原来只开到 tf/dt 会越界
T = round(tf/dt);
x  = zeros(length(Ntilde_initial), T+1);   % 物理世界状态（要写到 t+1）
x_hat = zeros(length(Ntilde_initial), T+1);
x_tilde = zeros(length(Ntilde_initial), T+1);

% 这些只在 1..T 写也行，但为了最小改动和安全，统一开到 T+1
y      = zeros(length(Ntilde_initial), T+1);
y_tilde= zeros(length(Ntilde_initial), T+1);
x_control_input = zeros(length(Ntilde_initial), T+1);

u = zeros(length(ueqArray), T+1);

% init
x(:,1) = Ntilde_initial(:);
x_hat(:,1) = Ntilde_initial(:);
x_tilde(:,1) = Ntilde_initial(:);
x_control_input(:,1) = Ntilde_initial(:);
y(:,1) = Ntilde_initial(:);
y_tilde(:,1) = Ntilde_initial(:);
delta_k_N_mat = zeros(1,2);
ek_t_N_mat    = zeros(1,2);

cost_tot=zeros(T,1);
cost_state=zeros(T,1);
cost_control=zeros(T,1);

%% [MOD-2] 明确采样步长、ZOH保持量测、U保持、区分攻击标志
% WHY:
% 1) 你原来每个 dt 都调用 Information_Loss，不是“采样点量测 + ZOH”
% 2) U 在未触发时可能未定义（第一次 trigger=0 会直接报错）
% 3) attack_bool 被 Information_Loss 和 Cyber_Attack 复用会覆盖
sample_step = max(1, round(controller_data.sampletime(1)/dt)); % 采样步长（整数步）
y_hold = y(:,1);          % ZOH：上一次“采样点”的 y_tilde（含丢包）
U = zeros(2,1);           % 控制律保持（显式）
loss_flag = 0;            % 信息丢失标志（不覆盖）
cyber_flag = 0;           % 网络攻击标志（不覆盖）

% simulate
for t = 1:T
    is_sample = (mod(t-1, sample_step) == 0);

    % 真实量测（物理世界）
    y(:,t) = x(:,t);

    %% [MOD-3] Information Loss：只在采样点更新 y_hold（ZOH语义）
    % WHY: 采样点才“产生新量测”；非采样点应保持上一采样值
    if is_sample
        [y_hold, info_flag] = Information_Loss(y(:,t), t);
    end
    y_tilde(:,t) = y_hold;   % 记录“观测侧可用量测”（ZOH保持）

    %% [MOD-4] Event Generator：建议只在采样点更新触发
    % WHY: 事件触发机制通常基于采样点的误差/量测更新；非采样点不应反复“重新判定”
    trigger = 0;
    ek_ti = zeros(4,1);
    if controller == "Static_ETC"
        [ek_ti, delta_k_N_mat, ek_t_N_mat, trigger] = Get_Static_ETC(t, y_hold, delta_k_N_mat, ek_t_N_mat);
    elseif controller == "TTC"
        [ek_ti, delta_k_N_mat, ek_t_N_mat, trigger] = Get_TTC_control(t, y_hold, delta_k_N_mat, ek_t_N_mat);
    end

    %% [MOD-5] 观测器：非采样点纯预测；采样点用 L 校正
    % WHY: 你原来每个 dt 都在 +L*(y_tilde - C*x_hat)，不符合“采样校正/ZOH”
    if Sensor_Observer == "Open"
        if t == 1
            x_hat(:,t) = x(:,t);
        else
            x_hat_pred = Simulation(x_hat(:,t-1), u(:,t-1), t-1);
            if is_sample && trigger == 1
                % [Option A, 2026-06-24] 量测仅在触发步(σ=1)进入观测器校正；
                % 模型预测每步跑。与 eq:luenberger_main_sigma(含 σ)、Thm 4.2、
                % Prop 4.1 的 (I-σL) 一致。新量测在数据链路上位于触发器下游。
                x_hat(:,t) = x_hat_pred + L*(y_hold - C*x_hat_pred);
            else
                % 非触发步仅预测（σ=0）
                x_hat(:,t) = x_hat_pred;
            end
        end
    else
        % [Option A, 2026-06-24] 直接量测基线：σ-保持，仅在触发步刷新可用量测，
        % 否则保持上一拍状态——避免 ETC+P(无观测器)在非触发步每步偷偷校正，
        % 使其与观测器分支共享同一更新时序(只有 σ=1 才进新量测)。
        if t == 1
            x_hat(:,t) = x(:,t);
        elseif is_sample && trigger == 1
            x_hat(:,t) = y_hold;
        else
            x_hat(:,t) = x_hat(:,t-1);
        end
    end

    %% [MOD-6] Cyber Attack：用独立 cyber_flag，不覆盖 loss_flag
    % WHY: 避免 attack_bool 被覆盖导致“有效攻击”统计错
    [x_tilde(:,t), cyber_flag] = Cyber_Attack(x_hat(:,t), t);

    % 仅把“控制更新时刻发生的攻击”记为 effective（你原逻辑更接近这个）
    if (cyber_flag == 1 || info_flag == 1) && trigger == 1 && is_sample
        effective_attack_time = [effective_attack_time, t];
    end

    %% [MOD-7] 控制律更新：仅在“采样点 && trigger==1”更新；否则显式保持 U
    % WHY:
    % 1) 事件触发控制的核心就是 hold
    % 2) 防止 U 未定义/隐式沿用导致不可控
    if is_sample && trigger == 1
        % 你原来用于PI的输入（保留用于log也行）
        ek_ti_tilde = x_tilde(:,t) - controller_data.yt_n(:);
        x_control_input(:,t) = ek_ti_tilde;
    
        if CONTROL_LAW == "PI"
            ek_ti_tilde_N = [ek_ti_tilde(1)+ek_ti_tilde(2), ek_ti_tilde(3)+ek_ti_tilde(4)];
            U = (controller_data.xi .* ek_ti_tilde_N).';      % 2x1
    
        elseif CONTROL_LAW == "ADP"
            % ===== 用 ADP 替换 PI：触发时才更新 =====
            % 建议用 x_tilde(:,t)：这是“控制中心用于计算的状态”（含攻击后）
            U = Get_ADP_control(x_tilde(:,t), Wo);            % 2x1
        end
    
    else
        if t > 1
            x_control_input(:,t) = x_control_input(:,t-1);
        end
        % U 保持（你在外面用 U_hold 或者 U 本身保持都行）
    end

    if CONTROL_LAW == "ADP"
        utilde = U;   % Get_ADP_control 已饱和
    else
        utilde = Calculate_SaturatedOperator(U(1), U(2));
    end

    if system_tran == "Trans"
        u(:,t) = utilde;
    else
        u(:,t) = utilde + ueqArray';
    end

    % 物理世界推进
    x_new = Simulation(x(:,t), u(:,t), t);
    x(:,t+1) = x_new;

    % cost
    [Cost_one_step, StateCost, ControlCost] = Calculate_OnestepCost(x(1,t),x(2,t),x(3,t),x(4,t),u(1,t),u(2,t),0);
    cost_tot(t)=Cost_one_step*dt;
    cost_state(t)=StateCost*dt;
    cost_control(t)=ControlCost*dt;
end

cost_tot_all = sum(cost_tot);
cost_state_all = sum(cost_state);
cost_control_all = sum(cost_control);

fprintf("Epis %d: Total cost = %f; State cost = %f; Control cost = %f;\n", Epis, cost_tot_all, cost_state_all, cost_control_all)
end
