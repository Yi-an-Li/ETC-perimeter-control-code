function [ W_List,W_best,time ] = Calculate_PolicyIteration( neqArray,ueqArray,IterTime,SimuTime,Wo_Initial,Ntilde_initial, tf )

%%  Configuration

% This is to conduct the policy iteration to train the NN approximator

% By: Steven SU


%%

global R Q;

global Nequa_R1 Nequa_R2

global q

global neq1 neq2 neq3 neq4
global ueq1 ueq2

W_List=[];      % To record Wo for each iteration.

Wo=Wo_Initial;  % Initial weighted parameter from initial controller

% init arr
error = zeros(IterTime,1);
error_1 = zeros(IterTime,1);
error_2 = zeros(IterTime,1);
cost_epis_all = zeros(IterTime,1);
cost_epis_state = zeros(IterTime,1);
cost_epis_control = zeros(IterTime,1);

best_cost = 10^15;
h=waitbar(0,'please wait');%waiting bar

for n=1:IterTime
    str=['iteration epoch=',num2str(n)];
    waitbar(n/IterTime,h,str)

    index=0;
    tic
    for i=1:SimuTime

        %%% Step 1. Generating random sample with Monte-Carlo for trainning data;

        x=rand(1,4)*4000-2000;
        x1=x(1);x2=x(2);x3=x(3);x4=x(4);

        Ntilde1=x1+x2;
        Ntilde2=x3+x4;

        %%% Step 2.  Calculate dPhi matrix;

        [ dPHI ] = Calculate_dPHI( x1,x2,x3,x4);


        %%% Step 3.  Calculate control nonlinear dynamical affine system of ntilde
        f1 = Calculate_Afun(x(1)+neq1,x(4)+neq4,x(1)+x(2)+Nequa_R1,x(3)+x(4)+Nequa_R2);
        g =Calculate_GBfun(x(2)+neq2,x(3)+neq3,x(1)+x(2)+Nequa_R1,x(3)+x(4)+Nequa_R2);
        f2 = Calculate_delta(neqArray,ueqArray,x+neqArray);

        %%% Step4. Calculate constrainted control

        % (1) Calculate optimal control
        U = -0.5*inv(R)*g'*dPHI'*Wo ;    % Thesis Equa (3-9)

        % (2) Calculate saturated operator;
        utilde = Calculate_SaturatedOperator( U(1), U(2) )  ;


        %%% Step 5: Calculate integration
        index=index+1 ;

        %(1): Calculate dPHI*(f+gu)
        Z= dPHI*(f1+f2)+dPHI*g*utilde;

        X(index,:)=Z';

        % (2): Calculate Cost function
        [Cost,~,~] = Calculate_OnestepCost( x1,x2,x3,x4,utilde(1),utilde(2),1);
        y(index,1)  =Cost;

    end
    % update weight
    A=X'*X;
    B=X'*y;

    AA=pinv(A); % Invert first part
    W=-AA*B;  % Calculate weight
    assert(isreal(W)==1, "Weight is not real");
    W_List=[W_List W];


    % update error
    error(n) = mean(X*Wo+y);
    error_1(n) = mean(X*Wo);
    error_2(n) = mean(y);

    time(n)=toc;

    % simulation for test
    [x, x_hat, x_tilde, x_control_input, u,cost_tot_all, cost_state_all, cost_control_all,delta_k_N_mat,ek_t_N_mat] = Simulate_fix_step(Ntilde_initial,ueqArray, tf, W, n);
    cost_epis_all(n)=cost_tot_all;
    cost_epis_state(n)=cost_state_all;
    cost_epis_control(n)=cost_control_all;

    % plot
    close all
    % plot_states(x,neqArray,controller,tf)
    % plot_control(u)

    % check update
    if cost_tot_all<best_cost
        W_best=W;
        best_cost = cost_tot_all;
    end
    Wo=W;


    %     fprintf("Iteration %d finished\n",n)
    %     fprintf("loss = %f \n",error(n))


end
% Wo   % The final weighted parameter
close all
plot_nn_error(error,error_1,error_2)
plot_cost(cost_epis_all, cost_epis_state, cost_epis_control)
save('W_best_ttc_1.mat','W_best')
close(h); % Close the waitbar



end

