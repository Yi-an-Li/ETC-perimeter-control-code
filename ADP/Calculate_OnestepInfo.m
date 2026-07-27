function [Ieff_step, Iwaste_step, b, gamma_k, q] = Calculate_OnestepInfo(delta_k, info_flag, cyber_flag, L_info, d)
%% Calculate_OnestepInfo
% 每步信息量增量：有效 Ieff_step / 浪费 Iwaste_step
%
% delta_k   : 本步是否“触发并更新控制”（0/1）
% info_flag : 信息丢失标记（0/1），1=丢失
% cyber_flag: 网络攻击标记（0/1），1=被攻击/篡改
% L_info    : 离散等级数（可为 float，你让它当 float）
% d         : 每个 packet 的维度数
%
% gamma_k   : 本步 packet 是否成功可用（1=可用；0=丢失或被攻击）
% q         : 每维需要的 bits（ceil(log2(L_info))）

delta_k   = double(delta_k ~= 0);
info_flag = double(info_flag ~= 0);
cyber_flag= double(cyber_flag ~= 0);

L_info = double(L_info);
d      = double(d);

if L_info <= 1
    q = 0;
else
    q = ceil(log2(L_info));
end

b = d * q;

% 成功可用：既没丢失也没被攻击
gamma_k = double((info_flag == 0) && (cyber_flag == 0));

Ieff_step   = delta_k * gamma_k       * b;
Iwaste_step = delta_k * (1 - gamma_k) * b;

end