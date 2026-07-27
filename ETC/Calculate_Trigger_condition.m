    function [trigger,delta_k_N,ek_t_N] = Calculate_Trigger_condition(i)
% Calculate triggered condition

global ETC

%% Synchronous trigger condition
if ETC.Mode == 'Sync'

    % calculate delta_k for four states:
    % measurement error: difference of current state and last triggered state
    delta_k = ETC.ek_ti - ETC.ek_t;

    % calculate two rigional states
    delta_k_N = [delta_k(1)+delta_k(2), delta_k(3)+delta_k(4)]; % two states delta_k: Measurement error
    ek_t_N = [ETC.ek_t(1)+ETC.ek_t(2), ETC.ek_t(3)+ETC.ek_t(4)];% two states e_kt: state error

    R = ETC.delta* (sum(delta_k_N.^2)-ETC.theta(1)*(sum(ek_t_N.^2))); % origin in paper
    
%     R = ETC.delta* ((sum(ek_t_N.^2)-sum(delta_k_N.^2))); % new condition: tracking error

    tolerance = 0;
    if R>=tolerance
        trigger = 1;
        % fprintf('delta_k_N: %d\n', delta_k_N)
        % fprintf('ek_t_N: %d\n', ek_t_N)
    else
        trigger = 0;
    end



    %% Asynchronous trigger condition
elseif ETC.Mode == 'Asyn'
    % calculate delta_k for four states:
    % measurement error: difference of current state and last triggered state
    delta_k = ETC.ek_ti(i,:) - ETC.ek_t(i,:);

    % calculate two rigional states
    delta_k_N = sum(delta_k); % two states delta_k: Measurement error
    ek_t_N = sum(ETC.ek_t(i,:));% two states e_kt: state error

    R = ETC.delta* (sum(delta_k_N.^2)-ETC.theta(i)*(sum(ek_t_N.^2)));

    if R>0
        trigger = 1;
    else
        trigger = 0;
    end


end