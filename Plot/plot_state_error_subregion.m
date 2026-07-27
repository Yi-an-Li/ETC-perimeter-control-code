function [] = plot_state_error_subregion(x)
%plot_state_error_subregion

global system_tran
global neq1 neq2 neq3 neq4

if system_tran == "Original" % transformed dynamics
    x(1,:)= x(1,:)-neq1;
    x(2,:)= x(2,:)-neq2;
    x(3,:)= x(3,:)-neq3;
    x(4,:)= x(4,:)-neq4;
end


figure('Name','Sub-region state errors','NumberTitle','off');
hold on;
grid on;
box on;


AA=plot(x(1,:),'r-');
B=plot(x(2,:),'b-');
C=plot(x(3,:),'g-');
D=plot(x(4,:),'m-');
xlabel('Time[sec]');        
ylabel('System states');
legend('ntu11','ntu12','ntu21','ntu22');
title('State errors of the sub-region dynamics');
set(AA,'LineWidth',1.5);
set(B,'LineWidth',1.5);
set(C,'LineWidth',1.5);
set(D,'LineWidth',1.5);
end