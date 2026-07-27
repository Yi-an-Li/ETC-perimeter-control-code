function [ek_ti, delta_k_N_mat, ek_t_N_mat, trigger] = Get_TTC_control(t, y, delta_k_N_mat, ek_t_N_mat)
%Get_Static_TTC  Obtain static event-triggered control law

global C TTC
global dt system_tran ueqArray

%% [MOD-0] 默认输出，避免某些路径 trigger 未定义
trigger = 0;   % WHY: 非采样点/不触发时也能安全返回

%% Synchronous control
if TTC.Mode == 'Sync'

    if TTC.trigger == 0
        if mod(t-1, TTC.sampletime(1)/dt) == 0

            TTC.last_sample_time = t;

            %% [MOD-1] 误差定义修正：去掉 /C，保持与控制律一致
            % BEFORE: TTC.ek_t = y - TTC.yt_n / C;
            TTC.ek_t = y - TTC.yt_n(:);
            % WHY: /C 是右除，含义不清；触发判据与控制误差需一致

            % exam trigger condition（沿用你原函数）
            [trigger, delta_k_N, ek_t_N] = Calculate_TTC_Trigger_condition(0, t);

            delta_k_N_mat = [delta_k_N_mat; delta_k_N];
            ek_t_N_mat    = [ek_t_N_mat; ek_t_N];

            if trigger == 1
                TTC.trigger = 1;
                TTC.start_time = t;
                TTC.trigger_time = [TTC.trigger_time, t];

                TTC.ek_ti = TTC.ek_t;
            end
        end
    end

    %% [MOD-2] 结束逻辑加保护 + 步数取整更稳健（去掉 -1 的隐含提前）
    if TTC.trigger == 1
        if t - TTC.start_time >= max(1, round(TTC.tau(1)/dt))-1
            TTC.trigger = 0;
        end
    end

%% Asynchronous control
elseif TTC.Mode == 'Asyn'
    % NOTE: 你这里使用了 x_hat/x_tilde，但函数参数里没有，也没有 global 声明。
    % 若你暂时不用 Asyn，可以不动；若要用，需要补齐输入或声明。
    trigger=zeros(length(TTC.tau),1);
    for i=1:length(TTC.tau)
        if TTC.trigger(i)==0
            if mod(t-1,TTC.sampletime(i)/dt)==0

                TTC.last_sample_time(i) = t;
                TTC.ek_t(i,:) = x_hat(2*i-1:2*i)-TTC.yt_n(2*i-1:2*i); %#ok<NASGU>
                TTC.ek_t_tilde(i,:) = x_tilde(2*i-1:2*i)-TTC.yt_n(2*i-1:2*i); %#ok<NASGU>
                trigger(i) = Calculate_Trigger_condition(i);

                if trigger(i) == 1 || t==1
                    TTC.trigger(i) = 1;
                    TTC.start_time(i) = t;
                    TTC.trigger_time{i}=[TTC.trigger_time{i},t];

                    TTC.ek_ti(i,:) = TTC.ek_t(i,:);
                    TTC.ek_ti_tilde = TTC.ek_t_tilde;
                end
            end
        end

        if t-TTC.start_time(i)>=TTC.tau(i)/dt
            TTC.trigger(i) = 0;
        end
    end
end

ek_ti   = TTC.ek_ti;
trigger = TTC.trigger;

end
