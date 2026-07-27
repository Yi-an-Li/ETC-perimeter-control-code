function [U] = Calculate_TTC()
%Calculate TIME-triggered control
%
global TTC


if TTC.Mode == 'Sync'

    ek_ti_tilde_N = [TTC.ek_ti_tilde(1)+TTC.ek_ti_tilde(2), TTC.ek_ti_tilde(3)+TTC.ek_ti_tilde(4)]; % two states e_kti

    U = (TTC.xi .* ek_ti_tilde_N);
    
%     % new condition with tracking error: when the u_tilde within a small
%     % range, push to the equilibrium
%     if -0.025<=U(1) && U(1)<=0.025
%         U(1)=0;
%     end
% 
%     if -0.025<=U(2) && U(2)<=0.025
%         U(2)=0;
%     end
%     

elseif TTC.Mode == 'Asyn'
    ek_ti_tilde_N = sum(TTC.ek_ti_tilde, 2);
    U = (TTC.xi .* ek_ti_tilde_N);

end


end

