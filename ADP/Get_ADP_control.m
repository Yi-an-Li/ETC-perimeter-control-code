function [U] = Get_ADP_control(x,Wo)
%Get_ADP_control: obtain control law based on the ADP controlelr

global Nequa_R1
global Nequa_R2 
global neq1 neq2 neq3 neq4 
global ueq1 ueq2
global R Q
% global Wo



% Step1: Set the array of neq and ueq;
neq = [neq1 neq2 neq3 neq4];
ueq = [ueq1 ueq2];


% Step2: Set x1,x2,x3,x4 Seperately;
x1=x(1);
x2=x(2);
x3=x(3);
x4=x(4);

% Step3: Calculate dPhi;
[ dPHI ] = Calculate_dPHI( x1,x2,x3,x4);

% Step4: Calculate control affine system
% f1 = Calculate_Afun(x1+neq1,x4+neq4,x1+x2+Nequa_R1,x3+x4+Nequa_R2);
% f2 = Calculate_delta(neq,ueq,x'+neq);                        % Thesis Equa(2-29)
g = Calculate_GBfun(x2+neq2,x3+neq3,x1+x2+Nequa_R1,x3+x4+Nequa_R2); % Thesis Equa(2-30)

% Step5: Calculate control input;
U = -0.5*inv(R)*g'*dPHI'*Wo;
assert(isreal(U)==1, "Control is not real");

utilde = Calculate_SaturatedOperator( U(1), U(2) )  ;


% if sum(isreal(utilde))>0
%     fprintf("Control is not real")
%     pause
% end

U=[utilde(1);utilde(2)];

end