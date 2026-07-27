clc;
clearvars -except ATTACK_LOW ATTACK_HIGH SENSOR_OBSERVER_MODE ...
    CONTROLLER_MODE CONTROL_LAW_MODE ATTACK_MODE_OVERRIDE ...
    BASELINE_CSV_OVERRIDE DEMAND_MODE SYSTEM_TRAN_MODE RUN_MODE ...
    ENABLE_PLOTS_OVERRIDE DBSTOP_ON_ERROR_OVERRIDE ...
    FIXED_INFO_STEPS_OVERRIDE FIXED_CYBER_T0_STEPS_OVERRIDE ...
    ATTACK_SIGN_OVERRIDE L_OVERRIDE ETC_THETA_OVERRIDE ...
    ADP_NOISY_OVERRIDE ADP_NOISE_LEVEL_OVERRIDE ADP_NOISY_SAVENAME_OVERRIDE ...
    ADP_ITERTIME_OVERRIDE ADP_SAMPLETIME_OVERRIDE ADP_CONVSELECT_OVERRIDE
% ===== 外部可控参数 =====
% global ATTACK_LOW ATTACK_HIGH SENSOR_OBSERVER_MODE
% 
% if isempty(ATTACK_LOW),  ATTACK_LOW  = 0.0; end
% if isempty(ATTACK_HIGH), ATTACK_HIGH = 0.1; end
% if isempty(SENSOR_OBSERVER_MODE), SENSOR_OBSERVER_MODE = "Close"; end  % 默认�?Open
% 
% % ===== 不要 clear all；用 clearvars 但保留外部参�?=====
% clearvars -except ATTACK_LOW ATTACK_HIGH SENSOR_OBSERVER_MODE

close all;
if exist('DBSTOP_ON_ERROR_OVERRIDE', 'var') && ~isempty(DBSTOP_ON_ERROR_OVERRIDE)
    if logical(DBSTOP_ON_ERROR_OVERRIDE)
        dbstop if error
    else
        dbclear if error
    end
else
    dbstop if error
end
addpath(genpath('.\ADP'));
addpath(genpath('.\\ETC'));
addpath(genpath('.\\TTC'));
addpath(genpath('.\MFD'));
addpath(genpath('.\Simulation'));
addpath(genpath('.\Plot'));
addpath(genpath('.\CyberAttack'));

%% Configuration
%----------------------------------------------------------------------------------------
% A script written for running MFD system with ADP & Event-trigger
% Controller
% Version: Set-point control (Regulation problem)
%
% by: Steven Su
% Department of Advanced Design and System Engineering (ADSE)
% City University of HongKong
% revised: Mar 2022
%
% Reference: (1) Neuro-dynamic programming for optimal control of macroscopic
%                fundamental diagram systems,
%                Transportation Research Part C: Emerging Technologies,


% This is the 'MAIN' program

% Update:
% --- 3.0: Asynchoronous control of event trigger (not finished)
% --- 4.0: Without system transformation
% --- 5.0：Asynchoronous control of event trigger
%% Global variables
% global Wo;
global A;
global Nequa_R1 Nequa_R2
global q
global neq1 neq2 neq3 neq4
global ueq1 ueq2 ueqArray
global dt
global controller system_tran
global C L
global Sensor_Observer
global Attack_mode
global alpha beta
global attack_times_Cyber_Attack
global attack_times_Information_Loss
global effective_attack_time
global x_lb y_lb x_ub y_ub

global CONTROL_LAW

%% Controller mode
if exist('CONTROLLER_MODE', 'var') && ~isempty(CONTROLLER_MODE)
    controller = string(CONTROLLER_MODE);
else
    controller = "TTC";  % "Static_ETC"; "ADP"; "TTC"
end
if exist('CONTROL_LAW_MODE', 'var') && ~isempty(CONTROL_LAW_MODE)
    CONTROL_LAW = string(CONTROL_LAW_MODE);
else
    CONTROL_LAW = "ADP";     % "PI" or "ADP"
end
if exist('RUN_MODE', 'var') && ~isempty(RUN_MODE)
    mode = string(RUN_MODE); % "Test", "Train"
else
    mode = "Test";
end
if exist('SYSTEM_TRAN_MODE', 'var') && ~isempty(SYSTEM_TRAN_MODE)
    system_tran = string(SYSTEM_TRAN_MODE); % "Trans", "Original"
else
    system_tran = "Trans";
end
if exist('DEMAND_MODE', 'var') && ~isempty(DEMAND_MODE)
    Demand = string(DEMAND_MODE); % "Static" "Dynamic"
else
    Demand = "Static";
end
if exist('SENSOR_OBSERVER_MODE', 'var') && ~isempty(SENSOR_OBSERVER_MODE)
    Sensor_Observer = string(SENSOR_OBSERVER_MODE); % "Open" "Close"
else
    Sensor_Observer = "Close";
end
if exist('ATTACK_MODE_OVERRIDE', 'var') && ~isempty(ATTACK_MODE_OVERRIDE)
    Attack_mode = string(ATTACK_MODE_OVERRIDE); % "Cyber_Attack" "Information_Loss" "Both" "None"
else
    Attack_mode = "None";
end
if exist('ENABLE_PLOTS_OVERRIDE', 'var') && ~isempty(ENABLE_PLOTS_OVERRIDE)
    ENABLE_PLOTS = logical(ENABLE_PLOTS_OVERRIDE);
else
    ENABLE_PLOTS = true;
end

fprintf(" ### Current controller is %s for %s with %s system under %s demand### \n", ...
    controller,mode,system_tran, Demand)

% check dynamic demand, must for original dynamic
if Demand == "Dynamic"
    % check the dynamic system: MUST BE Trans
    assert(system_tran == "Original")
end

% for ADP, load the parameters
if CONTROL_LAW == "ADP"
    % check the dynamic system: MUST BE Trans
    assert(system_tran == "Trans")

    if  mode =="Test"
        load("W_best_ttc.mat")
        fprintf('Load NN parameters success \n')
    end
end

%% MFD settings
% Setting A: Equilibrium point for two regions.  Accumulation -(veh)
Nequa_R1=3000;  % Region 1
Nequa_R2=3000;  % Region 2

% Example A-1,2,3,5: Nequa_R1=Nequa_R2=3000;

% Setting B: Initial state for two regions.  Accumulation -(veh)
Nzero1=4000; % Initial accumulation for Region 1
Nzero2=4000; % Initial accumulation for Region 2

% Intial states: Example A-1 [3100,             1800]; Example A-2 [4000, 2000];
%                Exampl                                                                                        e A-3 [4000, 1800]; Example A-5 [4000, 1800];

% Setting C: Constant demand for four directions. Flow - (veh/s)
% q=[1.6; 1.6; 1.6; 1.6;]; %[q11,q12,q21,q22]
q=[1.6 1.6 1.6 1.6];


% Demand profiles:  Example A-1,2,3, q=[1.6 1.6 1.6 1.6];
%                   Example A-5      q=[1.58 1.56 1.54 1.52];

% Setting D: Control time span.  Time - (Sec)
ti=0;       % Time to start
tf=3*10^4 ;  %3600*8;   % Time to Finish
dt=1;
tspan=[ti tf];

% Setting E: Cyber-attack related
C=1;  % Observer related
L=0.03; % Observer related
if exist('L_OVERRIDE','var') && ~isempty(L_OVERRIDE)
    L = double(L_OVERRIDE);   % [SWEEP] 观测器增益扫描 (#4-C11/C23)
end
alpha=0.1; % Probability of Information-loss
beta=0.3; % Probability of Cyber-attack
attack_times_Cyber_Attack = [];
attack_times_Information_Loss = [];
effective_attack_time = [];
global FIXED_INFO_STEPS FIXED_CYBER_T0_STEPS
global ATTACK_INTENSITY ATTACK_FACTOR
% 你想要的幅度区间：|a| �?[low, high]
% low  = ATTACK_LOW;
% high = ATTACK_HIGH;

if exist('ATTACK_LOW', 'var') && ~isempty(ATTACK_LOW)
    low = double(ATTACK_LOW);
else
    low = 0;
end
if exist('ATTACK_HIGH', 'var') && ~isempty(ATTACK_HIGH)
    high = double(ATTACK_HIGH);
else
    high = 0.35;
end
ATTACK_INTENSITY = high;

global LOSS_INTENSITY
LOSS_INTENSITY = high;

if exist('ATTACK_SIGN_OVERRIDE', 'var') && ~isempty(ATTACK_SIGN_OVERRIDE)
    % [ADV, 2026-06-24] 对抗最坏：锁定攻击符号(+1=有害/-1=良性)，幅度仍在 bin 范围内随机。
    % 用于 #4-C17 最坏对抗 vs 随机均值对照。+1 = 欠报型(A1 致拥堵 / A2 推高真实积累)。
    s = sign(double(ATTACK_SIGN_OVERRIDE));
    if low <= 0
        r = rand;                              % 幅度 U[0,1]
    else
        r = low/high + (1 - low/high)*rand;    % 幅度 U[low/high,1]
    end
    ATTACK_FACTOR = s * r;
else
    % 默认随机符号（原逻辑，保持既有随机结果可复现，勿动）
    if low <= 0
        % 允许落到 0：a in [-high, high]
        ATTACK_FACTOR = 2*rand - 1;      % U[-1,1]
    else
        % 排除中间小幅：a in [-high,-low] U [low,high]
        r = low/high + (1 - low/high)*rand;   % U[low/high, 1]
        s = 2*(rand < 0.5) - 1;               % ±1
        ATTACK_FACTOR = s * r;
    end
end
% ATTACK_FACTOR = 1;

global FIXED_INFO_EXPAND_WINDOW FIXED_CYBER_EXPAND_WINDOW
FIXED_INFO_EXPAND_WINDOW  = 1;
FIXED_CYBER_EXPAND_WINDOW = 1;

% 攻击时序（步）。默认：每 60s 一个攻击窗口，覆盖 60..2100s（周期性）。
% [OVERRIDE, 2026-06-24] 若 base 工作区给了 *_OVERRIDE（步号向量），则用之，
% 用于 #1 间歇/突发攻击实验（把攻击集中到一个爆发窗）。不给则保持原默认。
if exist('FIXED_INFO_STEPS_OVERRIDE', 'var') && ~isempty(FIXED_INFO_STEPS_OVERRIDE)
    FIXED_INFO_STEPS = double(FIXED_INFO_STEPS_OVERRIDE(:))';
else
    t_sec = 60:60:2100;        % 这些"步"要丢失观测
    FIXED_INFO_STEPS = round(t_sec./dt) + 1;
end

% cyber 的窗口起点（秒）
if exist('FIXED_CYBER_T0_STEPS_OVERRIDE', 'var') && ~isempty(FIXED_CYBER_T0_STEPS_OVERRIDE)
    FIXED_CYBER_T0_STEPS = double(FIXED_CYBER_T0_STEPS_OVERRIDE(:))';
else
    t0_sec = 60:60:2100;                   % 每 60s 开一个攻击窗口
    FIXED_CYBER_T0_STEPS = round(t0_sec./dt) + 1;
end

%% Plot Settings
y_lb =2800;
y_ub=5500;
x_lb=0;
x_ub=tf;

%% 信息量设�?
global L_info d_info
L_info = 16.0;   % float
d_info = 4;      % 你系统观�?攻击对象�?�?x1..x4)，建�?4；若你只认为�?n1,n2)，再改成2

%% 韧性损失设�?
if exist('BASELINE_CSV_OVERRIDE', 'var') && ~isempty(BASELINE_CSV_OVERRIDE)
    baseline_csv_for_resilience = string(BASELINE_CSV_OVERRIDE);
else
    baseline_csv_for_resilience = "";
end
%% MFD System initialization

% (1): Calculate MFD G function for two equilibrium point;
g1 = Calculate_MFDGfun(Nequa_R1);
g2 = Calculate_MFDGfun(Nequa_R2);

% (2): Calculate Equilibrium accumulation for four directions; Equa(A.1)
neq1 = Nequa_R1*(q(1)+q(3))/g1;
neq2 = Nequa_R1-neq1;
neq4 = Nequa_R2*(q(2)+q(4))/g2;
neq3 = Nequa_R2-neq4;

neqArray= [neq1 neq2 neq3 neq4];

% (3): Calculate Equilibrium control control; Equa(A.2)
ueq1 = q(2)/(g1-q(1)-q(3));
ueq2 = q(3)/(g2-q(2)-q(4));

ueqArray= [ueq1 ueq2];

%(4): Calculate Control boundary;   0< utilde+ubar <1 ;
% Boundary for saturated controller
A=0.5;

% (5): Calculate initial state for four directions nij(0);  endogenous:exogenous=3:7
nzero1 = 0.3*Nzero1;  % n11
nzero2 = 0.7*Nzero1;  % n12
nzero3 = 0.7*Nzero2;  % n21
nzero4= 0.3*Nzero2;  % n22

N_initial = [nzero1 nzero2 nzero3 nzero4];

% (6): Calculate initial state for four directions nij_tilde(0);
Ntilde_initial = [nzero1-neqArray(1) nzero2-neqArray(2) nzero3-neqArray(3) nzero4-neqArray(4)];

% (7): generate dynamic demand
if Demand == "Dynamic"
    
    % time span for dynamic demand
    tm1=[3600*3 3600*3 3600*3 3600*3];  % begin of loading
    tm2=[3600*4 3600*4 3600*4 3600*4];  % end of loading/start of peak
    tm3=[3600*5 3600*5 3600*5 3600*5];  % end of peak/start of loading
    tm4=[3600*6 3600*6 3600*6 3600*6];  % end of peak/start of loading

    % upper bound for demand 
    q_ub = [1.8;1.9;1.9;1.8];

    Generate_demand( tm1, tm2, tm3, tm4,tf,q_ub)


end

%% Settings of ADP controller
if CONTROL_LAW == "ADP"
    global R Q;
    % Setting E: Weighted matrix for Value function  Equa(24)
    R = 5*[1 0;0 1];  % Weighted matrix of uRu
    Q=10^-4*[1 0 0 0;0 1 0 0;0 0 1 0;0 0 0 1]; % Weighted matrix of xKx;

    global phi_dim
    phi_dim = 129;
    fprintf(" ### The number of kernels is %d ### \n", phi_dim )

    % Setting F: Monte-Carlo integration sampling time and Iteration Time
    SampleTime = 1*10^4;
    IterTime=100;
    if exist('ADP_SAMPLETIME_OVERRIDE','var') && ~isempty(ADP_SAMPLETIME_OVERRIDE)
        SampleTime = double(ADP_SAMPLETIME_OVERRIDE);  % [#3-C2 smoke/sweep] 默认不生效
    end
    if exist('ADP_ITERTIME_OVERRIDE','var') && ~isempty(ADP_ITERTIME_OVERRIDE)
        IterTime = double(ADP_ITERTIME_OVERRIDE);      % [#3-C2 smoke/sweep] 默认不生效
    end
end

%% Settings of Static ETC controller
if controller =="Static_ETC"
    % ETC parameters
    global ETC ETC_Sync

    ETC_Sync = 1; % 0='Async' 1='Sync'

    [ETC] = Init_ETC_Paras(neqArray,N_initial);

    if exist('ETC_THETA_OVERRIDE','var') && ~isempty(ETC_THETA_OVERRIDE)
        ETC.theta = double(ETC_THETA_OVERRIDE) * ones(1, numel(ETC.theta)); % [SWEEP] 触发阈值 (#4-C19/C23)
    end

    if CONTROL_LAW == "PI"
        W_best=0;
    end
end

%% Settings of Static TTC controller
if controller =="TTC"
    % TTC parameters
    global TTC TTC_Sync

    TTC_Sync = 1; % 0='Async' 1='Sync'

    [TTC] = Init_TTC_Paras(neqArray,N_initial);

    if CONTROL_LAW == "PI"
        W_best=0;
    end
end

%% ADP controller training
if CONTROL_LAW ==  "ADP" && mode =="Train"
    % Calculate initial stable control policy
    [ Wo_Initial ] = Calculate_InitialControl(neqArray,ueqArray, SampleTime);
    % Calculate Policy Iteration
    if exist('ADP_NOISY_OVERRIDE','var') && ~isempty(ADP_NOISY_OVERRIDE) && ADP_NOISY_OVERRIDE==1
        % [#3-C2] attack-aware 含噪重训分支（默认 OFF；仅 ADP_NOISY_OVERRIDE=1 启用）
        nl = 0.3; sn = 'W_best_noisy.mat';
        if exist('ADP_NOISE_LEVEL_OVERRIDE','var') && ~isempty(ADP_NOISE_LEVEL_OVERRIDE), nl = double(ADP_NOISE_LEVEL_OVERRIDE); end
        if exist('ADP_NOISY_SAVENAME_OVERRIDE','var') && ~isempty(ADP_NOISY_SAVENAME_OVERRIDE), sn = char(ADP_NOISY_SAVENAME_OVERRIDE); end
        use_convselect = exist('ADP_CONVSELECT_OVERRIDE','var') && ~isempty(ADP_CONVSELECT_OVERRIDE) && ADP_CONVSELECT_OVERRIDE==1;
        if use_convselect
            fprintf(' ### ADP disturbed retrain with convergence selection: noise=%.2f save=%s ### \n', nl, sn);
            [ W_List, W_best ,time] = Calculate_PolicyIteration_disturbed_convselect( neqArray,ueqArray,IterTime,SampleTime,Wo_Initial,Ntilde_initial, tf, nl, sn );
        else
            fprintf(' ### [#3-C2] ADP NOISY retrain: noise=%.2f save=%s ### \n', nl, sn);
            [ W_List, W_best ,time] = Calculate_PolicyIteration_noisy( neqArray,ueqArray,IterTime,SampleTime,Wo_Initial,Ntilde_initial, tf, nl, sn );
        end
    else
        [ W_List, W_best ,time] = Calculate_PolicyIteration( neqArray,ueqArray,IterTime,SampleTime,Wo_Initial,Ntilde_initial, tf );
    end
end

%% ODE simulation -- Sensitivity analysis
% tic
% sample_time_list = 600:30:1200;
% tau_list = 1200:-30:30;
% for k=1:1:length(sample_time_list)
%     result=cell(length(tau_list),6);
%     for i =1:1:length(tau_list)
%         [ETC] = Init_ETC_Paras(neqArray,N_initial);
%         ETC.sampletime = sample_time_list(k);
%         ETC.tau = tau_list(i);
%         [x,u,cost_tot_all, cost_state_all, cost_control_all] = Simulate_fix_step(Ntilde_initial,ueqArray, tf,W_best, -1);
%         result(i,:)= {x, u ,cost_tot_all, cost_state_all, cost_control_all, ETC.trigger_time};
%     end
%     save(['Sampletime_',num2str(ETC.sampletime),'.mat']);
% end
% toc
% save('workspace')
%% ODE simulation - Run one time
if system_tran == "Trans" % transformed dynamics
    [x, x_hat, x_tilde, x_control_input, u,cost_tot_all, cost_state_all, cost_control_all,delta_k_N_mat,ek_t_N_mat] = Simulate_fix_step(Ntilde_initial,ueqArray, tf,W_best, -1);
else
    [x, x_hat, x_tilde, x_control_input, u,cost_tot_all, cost_state_all, cost_control_all,delta_k_N_mat,ek_t_N_mat] = Simulate_fix_step(N_initial,ueqArray, tf,W_best, -1);
end
if ~(exist('SKIP_WORKSPACE_SAVE_OVERRIDE', 'var') && ~isempty(SKIP_WORKSPACE_SAVE_OVERRIDE) && logical(SKIP_WORKSPACE_SAVE_OVERRIDE))
    save('workspace')
end
%% Plot
if controller == "Static_ETC"
    controller_data = ETC;
elseif controller == "TTC"
    controller_data = TTC;
else
    error('Unsupported controller type');
end
fprintf('Trigger times of Static_ETC: %d\n', numel(controller_data.trigger_time))
fprintf('Effective Attack times of Static_ETC: %d\n', numel(effective_attack_time))
fprintf('effective_attack_intensity: %d\n', ATTACK_INTENSITY*ATTACK_FACTOR)

% fprintf('Valid attack times: %d\n', length(attack_times_Cyber_Attack) + length(attack_times_Information_Loss))

% 1) 明确长度：按“控制步”对�?
len_x   = size(x, 2);
len_xh  = size(x_hat, 2);
len_xci = size(x_control_input, 2);
len_u   = size(u, 2);

fprintf('len_x=%d, len_xhat=%d, len_xci=%d, len_u=%d\n', ...
    len_x, len_xh, len_xci, len_u);

T_len = len_u - 1;    % 只取 t=1..T 的真实控制步
t_idx = (1:T_len)';         % 列向�?

% 2) 区域累积 n1 / n2 （用物理状�?x�?
if system_tran == "Original"
    n1 = (x(1, 1:T_len) + x(2, 1:T_len))';          % Region 1
    n2 = (x(3, 1:T_len) + x(4, 1:T_len))';          % Region 2

    n1_hat = (x_hat(1, 1:T_len) + x_hat(2, 1:T_len))';
    n2_hat = (x_hat(3, 1:T_len) + x_hat(4, 1:T_len))';

    n1_tilde = (x_control_input(1, 1:T_len) + x_control_input(2, 1:T_len))';
    n2_tilde = (x_control_input(3, 1:T_len) + x_control_input(4, 1:T_len))';
else
    n1 = (x(1, 1:T_len) + x(2, 1:T_len) + neq1 + neq2)';
    n2 = (x(3, 1:T_len) + x(4, 1:T_len) + neq3 + neq4)';

    n1_hat = (x_hat(1, 1:T_len) + x_hat(2, 1:T_len) + neq1 + neq2)';
    n2_hat = (x_hat(3, 1:T_len) + x_hat(4, 1:T_len) + neq3 + neq4)';

    n1_tilde = (x_control_input(1, 1:T_len) + x_control_input(2, 1:T_len) + neq1 + neq2)';
    n2_tilde = (x_control_input(3, 1:T_len) + x_control_input(4, 1:T_len) + neq3 + neq4)';
end

% 3) 区域流量（先�?MFD G(n) 近似�?
flow_r1 = zeros(T_len, 1);
flow_r2 = zeros(T_len, 1);
for k = 1:T_len
    flow_r1(k) = Calculate_MFDGfun(n1(k));
    flow_r2(k) = Calculate_MFDGfun(n2(k));
end

%% ===== Trip Completion Rate (veh/h) =====
epsN = 1e-9;

if system_tran == "Original"
    n11 = x(1,1:T_len)';  n12 = x(2,1:T_len)';
    n21 = x(3,1:T_len)';  n22 = x(4,1:T_len)';
else
    n11 = (x(1,1:T_len) + neq1)';  n12 = (x(2,1:T_len) + neq2)';
    n21 = (x(3,1:T_len) + neq3)';  n22 = (x(4,1:T_len) + neq4)';
end

N1 = n11 + n12;
N2 = n21 + n22;

tcr_vehph = (flow_r1 .* (n11 ./ max(epsN, N1)) + ...
             flow_r2 .* (n22 ./ max(epsN, N2))) * 3600.0;   % veh/h


% 4) 触发 / 有效攻击时间集合（兼�?Sync / Async�?
if iscell(controller_data.trigger_time)
    all_trigger_times = unique([controller_data.trigger_time{:}]);
else
    all_trigger_times = controller_data.trigger_time(:)';   % 行向�?
end


if iscell(effective_attack_time)
    all_effective_times = unique([effective_attack_time{:}]);
else
    all_effective_times = effective_attack_time(:)';
end

% 5) 全局攻击时间（Cyber / Information Loss�?
cyber_times = attack_times_Cyber_Attack(:)';         
info_times  = attack_times_Information_Loss(:)';

% 6) 布尔标记（全部拉成列向量�?
trigger_flag   = ismember(t_idx, all_trigger_times);
cyber_flag     = ismember(t_idx, cyber_times);
info_flag      = ismember(t_idx, info_times);
effective_flag = ismember(t_idx, all_effective_times);

trigger_flag   = trigger_flag(:);
cyber_flag     = cyber_flag(:);
info_flag      = info_flag(:);
effective_flag = effective_flag(:);

%% =========================
% TOTAL METRICS (store in meta only) - 做法A：仿真结束统一统计
% =========================

% ---- 采样点向量（必须有，保证口径�?Simulate_fix_step 一致：is_sample && trigger 才更新控制）----
sample_step = max(1, round(controller_data.sampletime(1)/dt));
is_sample_vec = (mod(t_idx-1, sample_step) == 0);     % T_len×1 logical

% delta_flag：真正发生一次“控制更�?传输”的时刻
delta_flag = trigger_flag & is_sample_vec;

% attack_strength_col：记录实际攻击强�?
attack_strength_col = ATTACK_INTENSITY*ATTACK_FACTOR;

% ---- 基本计数 ----
N_total = length(t_idx);
N_trig  = sum(delta_flag);          % �?delta_flag，不�?trigger_flag
N_cyber = sum(cyber_flag);
N_info  = sum(info_flag);
N_eff   = sum(effective_flag);

% ---- 信息量（总量�?---
q_bits   = ceil(log2(double(L_info)));
b_packet = double(d_info) * double(q_bits);

gamma_ok = (info_flag==0) & (cyber_flag==0);     % 可用：未丢失且未被攻�?
N_good_on_trig = sum(delta_flag & gamma_ok);
N_bad_on_trig  = sum(delta_flag & ~gamma_ok);

Ieff_all   = N_good_on_trig * b_packet;
Iwaste_all = N_bad_on_trig  * b_packet;

% ---- 攻击/安全统计（与控制更新对齐�?---
attack_on_trig = delta_flag & (cyber_flag | info_flag);
N_attack_on_trig = sum(attack_on_trig);

cyber_coverage = N_cyber / max(1, N_total);
info_coverage  = N_info  / max(1, N_total);

% 二选一即可；你现在两个都存也行（meta里留一个即可）
eff_rate_given_attack_on_trig = N_eff / max(1, N_attack_on_trig);
eff_rate_given_trigger        = N_eff / max(1, N_trig);

% ---- 韧性损失（总量）：基于 trip completion rate（veh/h�?---
Rloss_all = NaN;
if baseline_csv_for_resilience ~= "" && isfile(baseline_csv_for_resilience)
    base_tab = readtable(baseline_csv_for_resilience);

    Tb = min(height(base_tab), length(tcr_vehph));
    D_base = base_tab.tcr_vehph(1:Tb);   % veh/h
    D_atk  = tcr_vehph(1:Tb);            % veh/h

    % D �?veh/h，所�?dt 要换成小时：dt/3600
    Rloss_all = sum(max(D_base - D_atk, 0) * (dt/3600.0));  % 单位：veh
end

%% ===== Convergence flag =====
conv_window_sec = 300;                 % 看最�?10min（你也可以改�?300�?
W = max(1, round(conv_window_sec/dt));
W = min(W, length(n1));

tol_veh = 100;                         % 收敛容差（veh），你按需求改

n1_tail_mean = mean(n1(end-W+1:end));
n2_tail_mean = mean(n2(end-W+1:end));

converged_flag = double( abs(n1_tail_mean - Nequa_R1) <= tol_veh && ...
                         abs(n2_tail_mean - Nequa_R2) <= tol_veh );


%% ---- 打印汇�?----
fprintf('\n========== TOTAL METRICS ==========\n');
fprintf('Cost: total=%g, state=%g, control=%g\n', cost_tot_all, cost_state_all, cost_control_all);
fprintf('Info(bits): Ieff=%g, Iwaste=%g | N_trig=%d, good=%d, bad=%d | b=%g (d=%g,q=%g,L_info=%g)\n', ...
    Ieff_all, Iwaste_all, N_trig, N_good_on_trig, N_bad_on_trig, b_packet, d_info, q_bits, L_info);
fprintf('Attack: N_cyber=%d (cov=%.4f), N_info=%d (cov=%.4f), N_eff=%d\n', ...
    N_cyber, cyber_coverage, N_info, info_coverage, N_eff);
fprintf('Attack-on-trigger=%d, eff/attack_on_trig=%.4f, eff/trigger=%.4f\n', ...
    N_attack_on_trig, eff_rate_given_attack_on_trig, eff_rate_given_trigger);
if ~isnan(Rloss_all)
    fprintf('Resilience loss (area): Rloss=%g\n', Rloss_all);
else
    fprintf('Resilience loss (area): not computed (need baseline csv)\n');
end
fprintf('Converged_flag=%d (window=%ds, tol=%g veh)\n', converged_flag, conv_window_sec, tol_veh);
fprintf('===================================\n\n');


% 7) 控制输入：u12 / u21，对�?T_len
if system_tran == "Trans"
    u12 = (u(1,1:T_len) + ueq1)';
    u21 = (u(2,1:T_len) + ueq2)';
else
    u12 = (u(1,1:T_len))';
    u21 = (u(2,1:T_len))';
end

% 8) 组装�?table 并写�?CSV
log_table = table( ...
    t_idx, ...
    n1, n2, ...
    flow_r1, flow_r2, ...
    tcr_vehph, ...                     
    n1_hat, n2_hat, ...
    n1_tilde, n2_tilde, ...
    trigger_flag, cyber_flag, info_flag, effective_flag, ...
    u12, u21, ...
    'VariableNames', { ...
        't', ...
        'n1', 'n2', ...
        'flow_r1', 'flow_r2', ...
        'tcr_vehph', ...                
        'n1_hat', 'n2_hat', ...
        'n1_tilde', 'n2_tilde', ...
        'trigger_flag', 'cyber_flag', 'info_flag', 'effective_flag', ...
        'u12', 'u21' ...
    } ...
);


% 时间�?
time_str = datestr(now, 'yyyymmdd_HHMMSS');

csv_name = sprintf('log_%s_%s_%s_%.2f_%s_%s_%s_%s.csv', ...
    time_str, char(controller), char(CONTROL_LAW), ATTACK_INTENSITY, char(Attack_mode), char(Sensor_Observer), char(system_tran), char(Demand));

writetable(log_table, csv_name);
fprintf('>>> MATLAB 仿真日志已保存为: %s\n', csv_name);

% ===== [ADD] 额外写一个同�?meta.json，不影响任何现有画图函数 =====
meta = struct();
meta.csv_name        = csv_name;
meta.time_str        = time_str;
meta.controller      = char(controller);
meta.Attack_mode     = char(Attack_mode);
meta.Sensor_Observer = char(Sensor_Observer);
meta.system_tran     = char(system_tran);
meta.Demand          = char(Demand);
meta.attack_low  = low;
meta.attack_high = high;

% 可选：记录参数（便于复现实验）
meta.dt              = dt;
meta.sampletime      = controller_data.sampletime(1);
meta.tau             = controller_data.tau(1);

% ===== [MOD-2] 核心：记录攻击强度等关键参数 =====
meta.ATTACK_INTENSITY = ATTACK_INTENSITY;                 % 数值型，画图时�?sprintf('%.2f')
meta.beta             = beta;                             % Cyber_Attack 触发概率
meta.alpha            = alpha;                            % Info_Loss 参数（如用到�?
meta.attack_strength_col = attack_strength_col;

meta.cost_tot_all      = cost_tot_all;
meta.cost_state_all    = cost_state_all;
meta.cost_control_all  = cost_control_all;

meta.L_info   = L_info;
meta.d_info   = d_info;
meta.q_bits   = q_bits;
meta.b_packet = b_packet;
meta.Ieff_all   = Ieff_all;
meta.Iwaste_all = Iwaste_all;

meta.N_total = N_total;
meta.N_trig  = N_trig;
meta.N_cyber = N_cyber;
meta.N_info  = N_info;
meta.N_eff   = N_eff;

meta.N_attack_on_trig = N_attack_on_trig;
meta.cyber_coverage   = cyber_coverage;
meta.info_coverage    = info_coverage;

meta.eff_rate_given_attack_on_trig = eff_rate_given_attack_on_trig;
meta.eff_rate_given_trigger        = eff_rate_given_trigger;

meta.resilience_metric = "trip completion rate";
meta.tcr_unit = "veh/h";
meta.baseline_csv_for_resilience = baseline_csv_for_resilience;
meta.Rloss_all = Rloss_all;

meta.converged_flag = converged_flag;    % 1=收敛, 0=未收�?
meta.converged_tol_veh = tol_veh;
meta.converged_window_sec = conv_window_sec;

meta_name = [csv_name(1:end-4), '_meta.json'];   % e.g. log_...csv -> log_..._meta.json
fid = fopen(meta_name, 'w');
fprintf(fid, '%s', jsonencode(meta));
fclose(fid);

fprintf('>>> meta 已保存为: %s\n', meta_name);

if ENABLE_PLOTS
    plot_state_error_subregion(x);
    plot_state_subregion(x)
    plot_states(x,neqArray,controller,tf)
    plot_control(u,tf)
    plot_Inter_event_intervals(controller)
    plot_trigger_condition(controller,delta_k_N_mat,ek_t_N_mat)
    plot_states_tilde(x,x_hat,x_control_input,controller,tf)
end
% save('NoAttack_TTC.mat', 'x', 'u');
% plot_tau_analysis








