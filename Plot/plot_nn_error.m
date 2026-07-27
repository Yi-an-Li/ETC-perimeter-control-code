function plot_nn_error(error,x,y)
%plot_nn_error 
%   
figure('Name','error','NumberTitle','off');
hold on;
grid on;
box on;
plot(error);
plot(x);
plot(y);
legend('error','partA','partB');
xlabel('Episode');        
ylabel('mean error');
title('NN error');

figure('Name','error_tot','NumberTitle','off');
hold on;
grid on;
box on;
plot(error);
xlabel('Episode');        
ylabel('mean error');
title('NN error');
end