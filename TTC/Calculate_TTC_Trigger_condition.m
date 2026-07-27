function [trigger,delta_k_N,ek_t_N] = Calculate_TTC_Trigger_condition(i, t)
% Calculate triggered condition

global TTC

%% Synchronous trigger condition
if TTC.Mode == 'Sync'

    % calculate delta_k for four states:
    % measurement error: difference of current state and last triggered state
    delta_k = TTC.ek_ti - TTC.ek_t;

    % calculate two rigional states
    delta_k_N = [delta_k(1)+delta_k(2), delta_k(3)+delta_k(4)]; % two states delta_k: Measurement error
    ek_t_N = [TTC.ek_t(1)+TTC.ek_t(2), TTC.ek_t(3)+TTC.ek_t(4)];% two states e_kt: state error

    if t == 1
        trigger = 1;
    elseif t - TTC.trigger_time(end) == TTC.trigger_instant
        trigger = 1;
    else
        trigger = 0;
    end

    %% Asynchronous trigger condition
elseif TTC.Mode == 'Asyn'
    % calculate delta_k for four states:
    % measurement error: difference of current state and last triggered state
    delta_k = TTC.ek_ti(i,:) - TTC.ek_t(i,:);

    % calculate two rigional states
    delta_k_N = sum(delta_k); % two states delta_k: Measurement error
    ek_t_N = sum(TTC.ek_t(i,:));% two states e_kt: state error

    if t == 1
        trigger = 1;
    elseif t - TTC.trigger_time(end) == TTC.trigger_instant
        trigger = 1;
    else
        trigger = 0;
    end


end