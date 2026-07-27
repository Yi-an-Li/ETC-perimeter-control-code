function [W_List, W_best, time] = Calculate_PolicyIteration_disturbed_convselect( ...
    neqArray, ueqArray, IterTime, SimuTime, Wo_Initial, Ntilde_initial, tf, noise_level, save_name)
% Disturbance-trained ADP with convergence-prioritized W_best selection.
%
% Each training sample perturbs only the controller-side observation
% x_obs = x .* (1 + noise_level * u), u ~ U[-1, 1]. The physical dynamics
% and stage cost are still evaluated on the true sampled state x.
%
% Candidate policies are validated in the caller's nominal closed loop. W_best
% is selected from converged candidates first, then by cost. If no candidate
% passes the convergence test, the lowest-cost candidate is saved as fallback.

if nargin < 8 || isempty(noise_level), noise_level = 0.3; end
if nargin < 9 || isempty(save_name), save_name = 'W_best_adp_disturbed.mat'; end

global R Q; %#ok<NUSED>
global Nequa_R1 Nequa_R2
global neq1 neq2 neq3 neq4

W_List = [];
Wo = Wo_Initial;
time = zeros(IterTime, 1);
error = zeros(IterTime, 1);
error_1 = zeros(IterTime, 1);
error_2 = zeros(IterTime, 1);
cost_epis_all = zeros(IterTime, 1);
cost_epis_state = zeros(IterTime, 1);
cost_epis_control = zeros(IterTime, 1);
converged_epis = zeros(IterTime, 1);

best_cost = Inf;
best_conv_cost = Inf;
W_best_fallback = Wo_Initial;
W_best = Wo_Initial;
best_episode = 0;
best_conv_episode = 0;
selected_mode = "fallback_initial";

for n = 1:IterTime
    tic
    X = zeros(SimuTime, numel(Wo));
    y = zeros(SimuTime, 1);

    for i = 1:SimuTime
        x = rand(1, 4) * 4000 - 2000;
        x1 = x(1); x2 = x(2); x3 = x(3); x4 = x(4);

        u_corrupt = 2 * rand(1, 4) - 1;
        x_obs = x .* (1 + noise_level .* u_corrupt);
        xo1 = x_obs(1); xo2 = x_obs(2); xo3 = x_obs(3); xo4 = x_obs(4);

        dPHI_obs = Calculate_dPHI(xo1, xo2, xo3, xo4);

        f1 = Calculate_Afun(x(1)+neq1, x(4)+neq4, x(1)+x(2)+Nequa_R1, x(3)+x(4)+Nequa_R2);
        g = Calculate_GBfun(x(2)+neq2, x(3)+neq3, x(1)+x(2)+Nequa_R1, x(3)+x(4)+Nequa_R2);
        f2 = Calculate_delta(neqArray, ueqArray, x + neqArray);

        U = -0.5 * inv(R) * g' * dPHI_obs' * Wo; %#ok<MINV>
        utilde = Calculate_SaturatedOperator(U(1), U(2));

        dPHI = Calculate_dPHI(x1, x2, x3, x4);
        Z = dPHI * (f1 + f2) + dPHI * g * utilde;
        X(i, :) = Z';
        y(i, 1) = Calculate_OnestepCost(x1, x2, x3, x4, utilde(1), utilde(2), 1);
    end

    A = X' * X;
    B = X' * y;
    W = -pinv(A) * B;
    assert(isreal(W) == 1, "Weight is not real");
    W_List = [W_List W]; %#ok<AGROW>

    error(n) = mean(X * Wo + y);
    error_1(n) = mean(X * Wo);
    error_2(n) = mean(y);
    time(n) = toc;

    [x_, x_hat, x_tilde, x_ctrl, u, cost_tot_all, cost_state_all, cost_control_all, dkm, ekm] = ...
        Simulate_fix_step(Ntilde_initial, ueqArray, tf, W, n); %#ok<ASGLU>

    cost_epis_all(n) = cost_tot_all;
    cost_epis_state(n) = cost_state_all;
    cost_epis_control(n) = cost_control_all;
    converged_epis(n) = local_converged_flag(x_, u);

    if cost_tot_all < best_cost
        W_best_fallback = W;
        best_cost = cost_tot_all;
        best_episode = n;
    end

    if converged_epis(n) == 1 && cost_tot_all < best_conv_cost
        W_best = W;
        best_conv_cost = cost_tot_all;
        best_conv_episode = n;
        selected_mode = "converged_min_cost";
    end

    fprintf("ConvSelect Epis %d: converged=%d, best_conv_episode=%d, best_episode=%d\n", ...
        n, converged_epis(n), best_conv_episode, best_episode);

    Wo = W;
end

if best_conv_episode == 0
    W_best = W_best_fallback;
    selected_mode = "fallback_min_cost";
end

builtin('save', save_name, ...
    'W_best', 'W_List', 'cost_epis_all', 'cost_epis_state', 'cost_epis_control', ...
    'converged_epis', 'error', 'error_1', 'error_2', 'time', ...
    'selected_mode', 'best_cost', 'best_episode', 'best_conv_cost', 'best_conv_episode');
end

function flag = local_converged_flag(x, u)
global system_tran
global neq1 neq2 neq3 neq4
global Nequa_R1 Nequa_R2
global dt

T_len = size(u, 2) - 1;
if strcmp(string(system_tran), "Original")
    n1 = (x(1, 1:T_len) + x(2, 1:T_len))';
    n2 = (x(3, 1:T_len) + x(4, 1:T_len))';
else
    n1 = (x(1, 1:T_len) + x(2, 1:T_len) + neq1 + neq2)';
    n2 = (x(3, 1:T_len) + x(4, 1:T_len) + neq3 + neq4)';
end

conv_window_sec = 300;
W = max(1, round(conv_window_sec / dt));
W = min(W, length(n1));
tol_veh = 100;

n1_tail_mean = mean(n1(end-W+1:end));
n2_tail_mean = mean(n2(end-W+1:end));
flag = double(abs(n1_tail_mean - Nequa_R1) <= tol_veh && ...
              abs(n2_tail_mean - Nequa_R2) <= tol_veh);
end
