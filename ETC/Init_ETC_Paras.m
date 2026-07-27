function [ETC] = Init_ETC_Paras(neqArray,N_initial)
% Init_ETC_Paras Initialize parameters of ETC control
% Update :
% Extend to asynchronous control

global  ETC_Sync system_tran


ETC.tau = [60, 180];      % control time
ETC.sampletime = ETC.tau ;
% ETC.sampletime = [90, 90]; % sample time
ETC.trigger=0;        % not triggered bool flag
ETC.delta =1;
ETC.theta = [0.05, 0.05];  % govern the convergence speed
% ETC.theta = [0.5, 0.5];  % govern the convergence speed
% ETC.xi = [2*10^-4, 2*10^-4];
ETC.xi = [2.5*10^-4, 2.5*10^-4];
% ETC.xi = [3*10^-4, 3*10^-4];
% ETC.attack_bool = 0; % 表示是否被攻击，1为攻击，0为未被攻击

ETC.ek_ti =N_initial'- neqArray';    % state error of the last hitting point

if ETC_Sync == 1
    ETC.Mode = 'Sync';
    ETC.trigger_time = [];
    ETC.last_sample_time = 0;
    ETC.ek_t = zeros(4,1);     % state error of the current hitting point

%     ETC.ek_ti =N_initial'- neqArray';    % state error of the last hitting point
else
    ETC.Mode = 'Asyn';
    ETC.trigger_time = cell(length(ETC.tau), 1);
    ETC.last_sample_time = zeros(length(ETC.tau), 1);
    ETC.ek_t  = zeros(length(ETC.tau), 2);    % state error of the current hitting point

    ETC.ek_ti =reshape(ETC.ek_ti,[2,2]);    % state error of the last hitting point
end

if system_tran == 'Trans'
    ETC.system = 'Trans';
    ETC.yt_n = zeros(4,1);
    ETC.yt_N = zeros(2,1)';

else
    ETC.system = 'Original';
    ETC.yt_n = neqArray';
    ETC.yt_N = [neqArray(1)+neqArray(2)  neqArray(3)+neqArray(4)]';


end
end