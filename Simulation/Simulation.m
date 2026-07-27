function [x] = Simulation(x,U,t)
% tic;
%simulation with fixed steps
global Nequa_R1
global Nequa_R2
global neq1 neq2 neq3 neq4
global ueq1 ueq2
global dt
global system_tran
global q

x1=x(1);
x2=x(2);
x3=x(3);
x4=x(4);


%% transformed dynamic system

if system_tran == "Trans" % transformed dynamics
    % Step1: Set the array of neq and ueq;
    neq = [neq1 neq2 neq3 neq4];
    ueq = [ueq1 ueq2];

    % Step4: Calculate control affine system
    f1 = Calculate_Afun(x1+neq1,x4+neq4,x1+x2+Nequa_R1,x3+x4+Nequa_R2);
    f2 = Calculate_delta(neq,ueq,x'+neq);                        % Thesis Equa(2-29)
    g = Calculate_GBfun(x2+neq2,x3+neq3,x1+x2+Nequa_R1,x3+x4+Nequa_R2); % Thesis Equa(2-30)

    % calculate derivitve
    xp(1,1)= f1(1,:)+f2(1,:)+g(1,:)*U ;
    xp(2,1)= f1(2,:)+f2(2,:)+g(2,:)*U ;
    xp(3,1)= f1(3,:)+f2(3,:)+g(3,:)*U ;
    xp(4,1)= f1(4,:)+f2(4,:)+g(4,:)*U ;

    x(1) = x1+dt*xp(1,1);
    x(2) = x2+dt*xp(2,1);
    x(3) = x3+dt*xp(3,1);
    x(4) = x4+dt*xp(4,1);
    %% transformed dynamic system
else

    G1 = Calculate_MFDGfun(x1+x2);
    G2 = Calculate_MFDGfun(x3+x4);

    N1 = x1+x2;
    N2 = x3+x4;

    xp(1,1)= -(x1/N1)*G1 + (x3/N2)*G2*U(2) + q(1);
    xp(2,1)= -(x2/N1)*G1*U(1) + q(2);
    xp(3,1)= -(x3/N2)*G2*U(2) + q(3);
    xp(4,1)= -(x4/N2)*G2 + (x2/N1)*G1*U(1) + q(4);

    %% update with single step
    x(1) = x1+dt*xp(1,1);
    x(2) = x2+dt*xp(2,1);
    x(3) = x3+dt*xp(3,1);
    x(4) = x4+dt*xp(4,1);
end
% fprintf("1")
% toc; % 输出耗时
end