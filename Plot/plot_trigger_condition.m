function [] = plot_trigger_condition(controller,delta_k_N_mat,ek_t_N_mat)
%Plot_trigger_condition 
%   此处提供详细说明

global ETC TTC

if controller == "Static_ETC"
    controller_data = ETC;
elseif controller == "TTC"
    controller_data = TTC;
else
    return;
end


%% state dynamics 
figure('Name','Trigger condition','NumberTitle','off');
hold on;
grid on;
box on;
set(gca,'looseInset',[0 0 0 0]);


J=plot(controller_data.theta(1)*sum(ek_t_N_mat.*ek_t_N_mat,2),'b-');
I=plot(sum(delta_k_N_mat.*delta_k_N_mat,2),'r-');


title('Accumulation trajectory of two regions');
xlabel('Time[sec]');ylabel('Number of vehicles[veh]');legend('state error','measure error');
set(I,'LineWidth',1.5);set(J,'LineWidth',1.5);


end