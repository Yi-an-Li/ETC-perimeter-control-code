function [TTC] = Init_TTC_Paras(neqArray,N_initial)
% Init_TTC_Paras Initialize parameters of TTC control
% Update :
% Extend to asynchronous control

global  TTC_Sync system_tran


TTC.tau = [60, 60];      % control time
%TTC.tau = [180, 180];      % control time
TTC.sampletime = TTC.tau ;
TTC.trigger_instant = TTC.sampletime; % the instant of time-triggered
% TTC.sampletime = [90, 90]; % sample time
TTC.trigger=[0, 0];        % not triggered bool flag
TTC.delta =1;
TTC.theta = [0.05, 0.05];  % govern the convergence speed
% TTC.theta = [0.5, 0.5];  % govern the convergence speed
% TTC.xi = [2*10^-4, 2*10^-4];
TTC.xi = [2.5*10^-4, 2.5*10^-4];
% TTC.xi = [3*10^-4, 3*10^-4];

TTC.ek_ti =N_initial'- neqArray';    % state error of the last hitting point

if TTC_Sync == 1
    TTC.Mode = 'Sync';
    TTC.trigger_time = [];
    TTC.last_sample_time = 0;
    TTC.ek_t = zeros(4,1);     % state error of the current hitting point

%     TTC.ek_ti =N_initial'- neqArray';    % state error of the last hitting point
else
    TTC.Mode = 'Asyn';
    TTC.trigger_time = cell(length(TTC.tau), 1);
    TTC.last_sample_time = zeros(length(TTC.tau), 1);
    TTC.ek_t  = zeros(length(TTC.tau), 2);    % state error of the current hitting point

    TTC.ek_ti =reshape(TTC.ek_ti,[2,2]);    % state error of the last hitting point
end

if system_tran == 'Trans'
    TTC.system = 'Trans';
    TTC.yt_n = zeros(4,1);
    TTC.yt_N = zeros(2,1)';

else
    TTC.system = 'Original';
    TTC.yt_n = neqArray';
    TTC.yt_N = [neqArray(1)+neqArray(2)  neqArray(3)+neqArray(4)]';


end
end