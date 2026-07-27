function [ W_List, W_best, time ] = Calculate_PolicyIteration_noisy( neqArray, ueqArray, IterTime, SimuTime, Wo_Initial, Ntilde_initial, tf, noise_level, save_name )
% 含噪/含攻击重训版（#3-C2 公平性）。**原 Calculate_PolicyIteration.m 不动。**
% 与原版唯一区别（两处，均有清晰理由、可在 Response 如实陈述）：
%  (1) 训练样本的【控制端状态】被同一类乘性腐蚀污染 x_obs = x .* (1 + noise_level*u)，u~U[-1,1]，
%      即 ADP 在训练时"看到"的是被篡改的 cyber-state（A2 同型），而真实动力学/代价仍用真 x。
%      => 学到的值函数不再是 attack-free 最优，而是对状态腐蚀鲁棒的策略（正面回应"训练加噪声"）。
%  (2) 选 W_best 的内层 Simulate_fix_step 在调用方设好的攻击全局下运行（attack-aware 选择）。
%  (3) save 文件名参数化（绝不写死覆盖珍贵的 W_best_*.mat）。
% noise_level: 训练态腐蚀强度（建议 0.3，落在 A2 强度区间中段）。save_name: 输出 .mat 路径。
if nargin < 8 || isempty(noise_level), noise_level = 0.3; end
if nargin < 9 || isempty(save_name),  save_name  = 'W_best_noisy.mat'; end

global R Q;
global Nequa_R1 Nequa_R2
global q
global neq1 neq2 neq3 neq4
global ueq1 ueq2

W_List = [];
Wo = Wo_Initial;
error   = zeros(IterTime,1);
error_1 = zeros(IterTime,1);
error_2 = zeros(IterTime,1);
cost_epis_all     = zeros(IterTime,1);
cost_epis_state   = zeros(IterTime,1);
cost_epis_control = zeros(IterTime,1);
best_cost = 10^15;

for n = 1:IterTime
    index = 0;
    tic
    for i = 1:SimuTime
        % Step 1. 随机训练样本（真实状态，用于动力学与代价）
        x = rand(1,4)*4000 - 2000;
        x1 = x(1); x2 = x(2); x3 = x(3); x4 = x(4);

        % [NOISY] 控制端观测到的腐蚀状态：同 A2 的乘性腐蚀（状态相关、零偏置时退化为干净）
        u_corrupt = 2*rand(1,4) - 1;                 % U[-1,1] 每分量独立
        x_obs = x .* (1 + noise_level .* u_corrupt); % 控制器"看到"的篡改 cyber-state
        xo1 = x_obs(1); xo2 = x_obs(2); xo3 = x_obs(3); xo4 = x_obs(4);

        % Step 2. dPHI（控制用腐蚀状态算梯度/控制）
        [ dPHI_obs ] = Calculate_dPHI( xo1, xo2, xo3, xo4 );

        % Step 3. 真实仿射动力学（用真 x）
        f1 = Calculate_Afun(  x(1)+neq1, x(4)+neq4, x(1)+x(2)+Nequa_R1, x(3)+x(4)+Nequa_R2 );
        g  = Calculate_GBfun( x(2)+neq2, x(3)+neq3, x(1)+x(2)+Nequa_R1, x(3)+x(4)+Nequa_R2 );
        f2 = Calculate_delta( neqArray, ueqArray, x+neqArray );

        % Step 4. 由腐蚀状态算控制（A2: 控制基于被篡改的 cyber-state）
        U = -0.5*inv(R)*g'*dPHI_obs'*Wo ;
        utilde = Calculate_SaturatedOperator( U(1), U(2) );

        % Step 5. HJB 回归量与代价：用真 dPHI(真x) 与真动力学/代价评估"腐蚀控制"在真系统上的表现
        [ dPHI ] = Calculate_dPHI( x1, x2, x3, x4 );
        index = index + 1;
        Z = dPHI*(f1+f2) + dPHI*g*utilde;
        X(index,:) = Z';
        [Cost,~,~] = Calculate_OnestepCost( x1, x2, x3, x4, utilde(1), utilde(2), 1 );
        y(index,1) = Cost;
    end
    % 权重最小二乘更新
    A = X'*X;  B = X'*y;
    AA = pinv(A);  W = -AA*B;
    assert(isreal(W)==1, "Weight is not real");
    W_List = [W_List W];

    error(n)   = mean(X*Wo + y);
    error_1(n) = mean(X*Wo);
    error_2(n) = mean(y);
    time(n) = toc;

    % 内层测试仿真选 W_best（调用方已设攻击全局 => attack-aware 选择）
    [x_, x_hat, x_tilde, x_ctrl, u, cost_tot_all, cost_state_all, cost_control_all, dkm, ekm] = ...
        Simulate_fix_step(Ntilde_initial, ueqArray, tf, W, n); %#ok<ASGLU>
    cost_epis_all(n)     = cost_tot_all;
    cost_epis_state(n)   = cost_state_all;
    cost_epis_control(n) = cost_control_all;

    if cost_tot_all < best_cost
        W_best = W;
        best_cost = cost_tot_all;
    end
    Wo = W;
end

if ~exist('W_best','var'), W_best = W; end
% 用 builtin 直接从本函数作用域存（绕过 batch_overrides/save.m 的 shim：
% 该 shim 转发时在自身作用域找不到 W_best 会报错）。参数化文件名，绝不覆盖原 W_best_*.mat
builtin('save', save_name, 'W_best');
end
