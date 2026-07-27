function [U] = Calculate_ETC()
%Calculate event-triggered control
%
global ETC


if ETC.Mode == 'Sync'

    ek_ti_tilde_N = [ETC.ek_ti_tilde(1)+ETC.ek_ti_tilde(2), ETC.ek_ti_tilde(3)+ETC.ek_ti_tilde(4)]; % two states e_kti

    U = (ETC.xi .* ek_ti_tilde_N);
    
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

elseif ETC.Mode == 'Asyn'
    ek_ti_tilde_N = sum(ETC.ek_ti_tilde, 2);
    U = (ETC.xi .* ek_ti_tilde_N);

end


end

