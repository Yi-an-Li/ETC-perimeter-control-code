function [R_step, Delta_step] = Calculate_OnestepResilienceLoss(D_base_t, D_atk_t, dt)
%% Calculate_OnestepResilienceLoss
% 每步韧性损失增量（面积积分离散化）
%
% D_base_t : baseline 功能性指标（可为标量或向量）
% D_atk_t  : 攻击场景功能性指标（同维度）
% dt       : 步长

if nargin < 3 || isempty(dt)
    dt = 1;
end

diff_val = double(D_base_t) - double(D_atk_t);
diff_val(isnan(diff_val)) = 0;

Delta_step = sum(max(diff_val, 0));  % 若是向量，按总功能损失
R_step = Delta_step * double(dt);

end
