function [ek_ti, delta_k_N_mat, ek_t_N_mat, trigger] = Get_Static_ETC(t, y,delta_k_N_mat,ek_t_N_mat)
%Get_Static_ETC  Obtain static event-triggered control law

global ETC C
global dt system_tran ueqArray
global Attack_mode
global alpha_k


% Variables:
% ---ek_t:   ''current'' state error vector for four state
% ---ek_t_N: ''current'' state error vector for two state
% ---ek_ti:  ''LastTriggerTime'' state error vector for four state

% ---delta_k:   measurement error for four state: difference of current state and last triggered state
% ---delta_k_N: measurement error for two state


%% sample state error

%% Synchronous control
if ETC.Mode == 'Sync'

    % All the ETC parameters are the first value

    if ETC.trigger==0 % not in a triggered control
        if mod(t-1,ETC.sampletime(1)/dt)==0 % check sample time
            
            % update counter
            ETC.last_sample_time = t;
            % sample state
            ETC.ek_t = y - ETC.yt_n;

            % exam trigger condition
            [trigger, delta_k_N,ek_t_N] = Calculate_Trigger_condition(0);
            
            delta_k_N_mat = [delta_k_N_mat; delta_k_N];
            ek_t_N_mat = [ek_t_N_mat; ek_t_N];

            if trigger ==1 || t==1% control is triggered
%                 fprintf("%d \n",t)
                % update counters
                ETC.trigger = 1;
                ETC.start_time = t;
                ETC.trigger_time=[ETC.trigger_time,t];

                % update ek_ti
                ETC.ek_ti = ETC.ek_t;
   
            end
        end
    end

    % check the control is end
    if ETC.trigger==1
        if t-ETC.start_time(1) >= ETC.tau(1)/dt
            ETC.trigger = 0;
        end
    end


%% Asynchronous control
elseif ETC.Mode == 'Asyn'
    trigger=zeros(length(ETC.tau),1);
    for i=1:length(ETC.tau) % for each control agent
        if ETC.trigger(i)==0 % not in a triggered control
            if mod(t-1,ETC.sampletime(i)/dt)==0 % check sample time

                % update counter
                ETC.last_sample_tim8e(i) = t;
                % sample state
                ETC.ek_t(i,:) = x_hat(2*i-1:2*i)-ETC.yt_n(2*i-1:2*i);
                % exam trigger condition
                trigger(i) = Calculate_Trigger_condition(i);

                if trigger(i) ==1 || t==1% control is triggered
%                     fprintf("%d \n",t)

                    % update counters
                    ETC.trigger(i) = 1;
                    ETC.start_time(i) = t;
                    ETC.trigger_time{i}=[ETC.trigger_time{i},t];

                    % update ek_ti
                    ETC.ek_ti(i,:) = ETC.ek_t(i,:);
                end
            end
        end
    
    % check the control is end
    if ETC.trigger==1
        if t-ETC.start_time(1) >= ETC.tau(1)/dt
            ETC.trigger = 0;
        end
    end
    
    end
end

ek_ti = ETC.ek_ti;
trigger =  ETC.trigger;

% %% calculate control
% U = Calculate_ETC();
% utilde = Calculate_SaturatedOperator( U(1), U(2) );
% 
% % if exist("trigger",'var') && trigger ==1
% %     fprintf("%f \n", utilde)
% % end
% 
% if system_tran == "Trans" % transformed dynamics
%     u_output = utilde;
% else 
%     u_output = utilde+ueqArray';
% end


end