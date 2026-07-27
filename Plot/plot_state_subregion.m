function plot_state_subregion(x)
%plot_state_subregion
global neq1 neq2 neq3 neq4
global system_tran



figure('Name','Sub-region states','NumberTitle','off');
hold on;
grid on;
box on;


if system_tran == "Original" % transformed dynamics
    E=plot(x(1,:),'r-');
    F=plot(x(2,:),'b');
    G=plot(x(3,:),'g-');
    H=plot(x(4,:),'m-');
else
    E=plot(x(1,:)+neq1,'r-');
    F=plot(x(2,:)+neq2,'b');
    G=plot(x(3,:)+neq3,'g-');
    H=plot(x(4,:)+neq4,'m-');
end


xlabel('Time[sec]');ylabel('Number of vehicles[veh]');legend('n11','n12','n21','n22');
title('Four directions accumulations trajectory');
set(E,'LineWidth',1.5);set(F,'LineWidth',1.5);set(G,'LineWidth',1.5);set(H,'LineWidth',1.5);
end