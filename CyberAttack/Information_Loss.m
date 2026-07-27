function [y_tilde, attack_bool_out] = Information_Loss(y, t)
global Attack_mode
global alpha alpha_k
global attack_times_Information_Loss
global controller ETC TTC
global attack_bool
global dt
global FIXED_INFO_STEPS
global FIXED_INFO_EXPAND_WINDOW   % 固定时刻是否扩展整窗（0/1）

% [NEW] 仅用一个强度参数：0=不丢；1=全丢（等价原先全0）
global LOSS_INTENSITY ATTACK_FACTOR

% [NEW] 缓存“上一条有效信息”（用于攻击时按倍数输出）
persistent y_prev
if isempty(y_prev)
    y_prev = y;  % 第一次调用用当前值初始化（也可改为 zeros(size(y))）
end

% 选择控制器
if controller == "Static_ETC"
    controller_data = ETC;
elseif controller == "TTC"
    controller_data = TTC;
else
    error('Unsupported controller type');
end

%% [ALIGN-1] 采样步长稳健化 + 统一窗口起点
si_steps = max(1, round(controller_data.sampletime(1)/dt));
t0 = floor((t-1)/si_steps)*si_steps + 1;  % 窗口起点(步)

%% [ALIGN-2] 默认：本次调用无攻击
attack_bool_out = 0;

% 不在攻击模式下，直接透传
if ~(Attack_mode == "Information_Loss" || Attack_mode == "Both")
    y_tilde = y;
    y_prev = y_tilde;                % 非攻击时更新缓存
    attack_bool = attack_bool_out;   % 同步全局
    return;
end

%% [ALIGN-3] 判断“当前是否攻击”：固定 or 随机
has_fixed = ~isempty(FIXED_INFO_STEPS);

if has_fixed
    % 保留你原语义：FIXED_INFO_STEPS 是“逐步精确触发”
    loss = ismember(t, FIXED_INFO_STEPS);

    % ——如果你希望像 Cyber_Attack 那样“按窗口起点触发”，改成这一行即可——
    % loss = ismember(t0, FIXED_INFO_STEPS);  % 此时 FIXED_INFO_STEPS 应存窗口起点
else
    % 随机：alpha 为“丢失概率”（与你原逻辑一致）
    alpha_k = rand(1) > alpha;
    loss = (alpha_k == 0);
end

if ~loss
    y_tilde = y;
    attack_bool = attack_bool_out;
    alpha_k = 1;
    y_prev = y_tilde;   % 非攻击时更新缓存
    return;
end

%% ===== 攻击发生：按“上一条信息的倍数”输出 =====
% [ALIGN] 强度容错与增益（倍数）
if ~exist('LOSS_INTENSITY','var') || isempty(LOSS_INTENSITY)
    LOSS_INTENSITY = 1.0; % 默认保持原行为：全丢
end
LOSS_INTENSITY = min(max(LOSS_INTENSITY, 0.0), 1.0);  % clamp [0,1]
gain = 1.0 - LOSS_INTENSITY * ATTACK_FACTOR;

y_tilde = gain .* y_prev;
attack_bool_out = 1;
alpha_k = 0;

%% [ALIGN-4] 记录攻击时间：固定模式可控精确/整窗；随机模式保持整窗记录
if has_fixed
    if exist('FIXED_INFO_EXPAND_WINDOW','var') && ~isempty(FIXED_INFO_EXPAND_WINDOW) && FIXED_INFO_EXPAND_WINDOW == 1
        if mod(t-1, si_steps) == 0   % 只在窗口起点记录一次
            attack_times_Information_Loss = [attack_times_Information_Loss, t0:(t0+si_steps-1)];
        end
    else
        % 固定精确触发：默认只记录该步（避免重复记同一窗口内多次触发也可以保留）
        attack_times_Information_Loss = [attack_times_Information_Loss, t];
        % 如果你也想“只在窗口起点记录一次”，用下面两行替代上面这一行：
        % if mod(t-1, si_steps) == 0
        %     attack_times_Information_Loss = [attack_times_Information_Loss, t0];
        % end
    end
else
    % 随机：沿用“整窗记录”，并只在窗口起点写一次
    if mod(t-1, si_steps) == 0
        attack_times_Information_Loss = [attack_times_Information_Loss, t0:(t0+si_steps-1)];
    end
end

%% [ALIGN-5] 输出同步到 global attack_bool
attack_bool = attack_bool_out;

% 注意：攻击时不更新 y_prev（保持“上一条有效信息”）

end


% function [y_tilde, attack_bool_out] = Information_Loss(y, t)
% global Attack_mode
% global alpha alpha_k
% global attack_times_Information_Loss
% global controller ETC TTC
% global attack_bool
% global dt
% global FIXED_INFO_STEPS
% global FIXED_INFO_EXPAND_WINDOW   % [MOD] 新增：固定时刻是否扩展整窗（0/1）
% 
% % 选择控制器
% if controller == "Static_ETC"
%     controller_data = ETC;
% elseif controller == "TTC"
%     controller_data = TTC;
% else
%     error('Unsupported controller type');
% end
% 
% % [MOD] 统一采样步长，避免重复 round
% si_steps = max(1, round(controller_data.sampletime(1)/dt));
% 
% % 默认：本次调用没有攻击
% attack_bool_out = 0;
% 
% if Attack_mode == "Information_Loss" || Attack_mode == "Both"
% 
%     has_fixed = ~isempty(FIXED_INFO_STEPS);
% 
%     if has_fixed
%         % 固定时刻：逐步精确触发
%         loss = ismember(t, FIXED_INFO_STEPS);
%     else
%         % 随机：保持你原逻辑（alpha 为“丢失概率”）
%         alpha_k = rand(1) > alpha;
%         loss = (alpha_k == 0);
%     end
% 
%     if loss
%         y_tilde = 0 .* y;
%         attack_bool_out = 1;
%         alpha_k = 0;
% 
%         % [MOD] 记录 attack_times：固定时刻默认只记该步；随机模式沿用“扩展整窗”
%         if has_fixed
%             if exist('FIXED_INFO_EXPAND_WINDOW','var') && ~isempty(FIXED_INFO_EXPAND_WINDOW) && FIXED_INFO_EXPAND_WINDOW == 1
%                 t0 = floor((t-1)/si_steps)*si_steps + 1;
%                 attack_times_Information_Loss = [attack_times_Information_Loss, t0:(t0+si_steps-1)];
%             else
%                 attack_times_Information_Loss = [attack_times_Information_Loss, t];
%             end
%         else
%             % 随机模式：沿用你原“按窗口扩展”的习惯
%             t0 = floor((t-1)/si_steps)*si_steps + 1;
%             attack_times_Information_Loss = [attack_times_Information_Loss, t0:(t0+si_steps-1)];
%         end
% 
%     else
%         y_tilde = y;
%         attack_bool_out = 0;
%         alpha_k = 1;
%     end
% 
% else
%     y_tilde = y;
%     attack_bool_out = 0;
% end
% 
% % [MOD] 将输出同步给 global attack_bool（如果你其他地方还依赖这个全局）
% attack_bool = attack_bool_out;
% 
% end
