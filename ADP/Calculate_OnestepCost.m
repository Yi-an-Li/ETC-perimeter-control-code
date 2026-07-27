function [Cost, StateCost,ControlCost ] = Calculate_OnestepCost( x1,x2,x3,x4,utilede1,utilede2,train_bool)
%% Configuration

% This is to calculate the onestep cost of each simulation interval (Equa 24)

% By: Steven SU


%% Check original dynamic system
global A;
global ueq1 ueq2;
global system_tran
global neq1 neq2 neq3 neq4

if system_tran == "Original" % transformed dynamics
    utilede1 = utilede1-ueq1;
    utilede2 = utilede2-ueq2;

    x1 = x1-neq1;
    x2 = x2-neq2;
    x3 = x3-neq3;
    x4 = x4-neq4;
    

end
%% Cost of control variables
u1=utilede1+ueq1-0.5;
u2=utilede2+ueq2-0.5;

if u1>=A*(1-1e-14)
    u1=A*(1-1e-14);
elseif u1<=-A*(1-1e-14)
    u1=-A*(1-1e-14);
end

if u2>=A*(1-1e-14)
    u2=A*(1-1e-14);
elseif u2<=-A*(1-1e-14)
    u2=-A*(1-1e-14);
end

% u1=utilede1;
% u2=utilede2;

%% For train
if train_bool ==1
    global Q R;
    % Equa (19)
    ControlCost =-(-2*A*R(1,1)*(u1*atanh(u1/A)+0.5*A*log(1.0-(u1/A)^2))-2*A*R(2,2)*(u2*atanh(u2/A)+0.5*A*log(1.0-(u2/A)^2)));
    % ControlCost = 0;
    
    % State cost  Equa (20)
    StateCost =[x1 x2 x3 x4]*Q*[x1;x2;x3;x4];
end

%% For test
if train_bool ==0
    R_ = eye(2);
    Q_ = eye(4);
    % Equa (19)
%     ControlCost =-(-2*A*R_(1,1)*(u1*atanh(u1/A)+0.5*A*log(1.0-(u1/A)^2))-2*A*R_(2,2)*(u2*atanh(u2/A)+0.5*A*log(1.0-(u2/A)^2)));
    % ControlCost = 0;
    ControlCost = [utilede1 utilede2 ]*R_*[utilede1;utilede2 ];
    
    % State cost  Equa (20)
    x1 = x1/1300;
    x2 = x2/1300;
    x3 = x3/1300;
    x4 = x4/1300;

    StateCost =[x1 x2 x3 x4]*Q_*[x1;x2;x3;x4];
    if StateCost <0
        fprintf("Error! state cost<0")
        pause
    end
end


%% Summation
Cost =StateCost+ControlCost;


end

