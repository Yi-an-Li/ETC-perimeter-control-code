function [x_tilde, attack_bool_out] = Cyber_Attack(x, t)
global Attack_mode
global beta ATTACK_INTENSITY ATTACK_FACTOR
global attack_times_Cyber_Attack
global dt
global attack_bool
global FIXED_CYBER_T0_STEPS
global system_tran neq1 neq2 neq3 neq4
global controller ETC TTC
global FIXED_CYBER_EXPAND_WINDOW   % [MOD] 新增：固定时刻是否扩展整窗（0/1）

% 选择控制器
if controller == "Static_ETC"
    controller_data = ETC;
elseif controller == "TTC"
    controller_data = TTC;
else
    error('Unsupported controller type');
end

%% [MOD-1] 采样步长稳健化 + 统一窗口起点
% WHY: 避免 round=0，且每次调用都有一致的窗口定义
si_steps = max(1, round(controller_data.sampletime(1)/dt));
t0 = floor((t-1)/si_steps)*si_steps + 1;  % 窗口起点(步)

%% [MOD-2] 默认：本次调用无攻击（避免依赖历史全局值）
% WHY: 每次调用都应明确输出 attack_bool
attack_bool_out = 0;

% 不在攻击模式下，直接透传
if ~(Attack_mode == "Cyber_Attack" || Attack_mode == "Both")
    x_tilde = x;
    attack_bool = attack_bool_out; % 同步全局（若其他地方还依赖）
    return;
end

%% [MOD-3] 判断“当前窗口是否攻击”：固定窗口起点 or 随机
% WHY: 你用 FIXED_CYBER_T0_STEPS 设计的是“按窗口起点触发”，保留这个语义
has_fixed = ~isempty(FIXED_CYBER_T0_STEPS);
if has_fixed
    on = ismember(t0, FIXED_CYBER_T0_STEPS);
else
    on = (rand(1) < beta);
end

if ~on
    x_tilde = x;
    attack_bool = attack_bool_out;
    return;
end

%% ===== 计算攻击结果（保留你原数学形式） =====
scale = 1 - ATTACK_INTENSITY * ATTACK_FACTOR;

x_col = x(:);

if system_tran == "Trans"
    neq_vec = [neq1; neq2; neq3; neq4];
    n_true   = x_col + neq_vec;
    n_attack = n_true * scale;
    x_tilde_col = n_attack - neq_vec;
else
    n_true      = x_col;
    n_attack    = n_true * scale;
    x_tilde_col = n_attack;
end

x_tilde = reshape(x_tilde_col, size(x));
attack_bool_out = 1;

%% [MOD-4] 记录攻击时间：固定触发默认只记窗口起点或整窗可控；随机触发保持原“整窗记录”
% WHY:
% - 固定触发你可能希望“精确控制哪一窗被攻击”，记录最好也精确；
% - 你原逻辑只在窗口起点记录整窗，这在随机模式很合理，保留；
if has_fixed
    if exist('FIXED_CYBER_EXPAND_WINDOW','var') && ~isempty(FIXED_CYBER_EXPAND_WINDOW) && FIXED_CYBER_EXPAND_WINDOW == 1
        if mod(t-1, si_steps) == 0   % ★ 关键：只在窗口起点记录一次
            attack_times_Cyber_Attack = [attack_times_Cyber_Attack, t0:(t0+si_steps-1)];
        end
    else
        if mod(t-1, si_steps) == 0   % ★ 同样建议加，避免重复写 t0
            attack_times_Cyber_Attack = [attack_times_Cyber_Attack, t0];
        end
    end
else
    if mod(t-1, si_steps) == 0
        attack_times_Cyber_Attack = [attack_times_Cyber_Attack, t0:(t0+si_steps-1)];
    end
end


%% [MOD-5] 输出同步到 global attack_bool（若你其他地方还依赖这个全局）
attack_bool = attack_bool_out;

end
