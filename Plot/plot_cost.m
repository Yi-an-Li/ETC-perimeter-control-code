function  plot_cost(cost_epis_all, cost_epis_state, cost_epis_control)
%plot_cost 
%   
figure('Name','cost_all','NumberTitle','off');
hold on;
grid on;
box on;
plot(cost_epis_all);
xlabel('Episode');        
ylabel('cost all');
title('Cost all');

figure('Name','cost_state','NumberTitle','off');
hold on;
grid on;
box on;
plot(cost_epis_state);
xlabel('Episode');        
ylabel('cost state');
title('Cost of state');

figure('Name','cost_control','NumberTitle','off');
hold on;
grid on;
box on;
plot(cost_epis_control);
xlabel('Episode');        
ylabel('cost control');
title('Cost of control');
end