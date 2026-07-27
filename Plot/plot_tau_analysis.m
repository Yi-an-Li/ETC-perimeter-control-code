clear all;
close all;
clc;
dbstop if error

%% Configuration
%----------------------------------------------------------------------------------------
% A script for sensitivity analysis of "data resolution" \tau
% by: Steven Su
% revised: Jun 2023
% This is the 'MAIN' program

s=pwd;
filePath='..\..\Results\ETC\5_Sampletime_tau'
% filepath=[current_path,"\Results\ETC\5_Sampletime_tau"];
% addpath("..\Results\ETC\5_Sampletime_tau")
addpath(filePath)
cd(s)

tau=30:30:1200;
%%
%% set file name and lables
for i=1:1:length(tau)
    file_name(i) = ["Sampletime_"+num2str(tau(i))];

    legend_label(i)= ["\tau="+num2str(tau(i)/60)+"mins"];
end

%% load results
result_all=cell(length(file_name),1);
system_cost = zeros(length(file_name),1);
state_cost = zeros(length(file_name),1);
control_cost = zeros(length(file_name),1);
trigger_time = zeros(length(file_name),1);
for i=1:1:length(file_name)
    load(file_name(i), 'result')
    caseindex = 40-(i-1); % control interval = data resolution
    result_all{i}=result(caseindex,:);

    system_cost(i) = result{caseindex,3};
    state_cost(i)  = result{caseindex,4};
    control_cost(i) = result{caseindex,5};
    trigger_time(i) = size(result{caseindex,6},2);
end

%% set xticks

index=1;
xlable_interval = 6;
xtick_interval = [1:xlable_interval:size(result,1)]; % set the xticks
% set the xtick labels
for i=1:xlable_interval:length(tau)
    xtick_list(index) = [num2str(tau(i+1)/60)+"mins"];
    index = index+1;
end

%% Overall cost

figure('Name','Overall cost','NumberTitle','off');
hold on;
grid on;
box on;

plot(system_cost,'*-')

title('System cost under different data resolution \tau');
xlabel('data resolution \tau');
ylabel('System cost');
% set(gca,'xlim',[0,length(xtick_list)],'xtick',xtick_list)
set(gca,'xtick',xtick_interval,'xticklabels',xtick_list)
% legend(legend_label);


%% state cost

figure('Name','State cost','NumberTitle','off');
hold on;
grid on;
box on;

plot(state_cost,'*-')

title('State cost under different data resolution \tau');
xlabel('data resolution \tau');
ylabel('state cost');
% set(gca,'xlim',[0,length(xtick_list)],'xtick',xtick_list)
set(gca,'xtick',xtick_interval,'xticklabels',xtick_list)
% legend(legend_label);

%% control cost

figure('Name','control cost','NumberTitle','off');
hold on;
grid on;
box on;

plot(control_cost,'*-')

title('Control cost under different data resolution \tau');
xlabel('data resolution \tau');
ylabel('control cost');
% set(gca,'xlim',[0,length(xtick_list)],'xtick',xtick_list)
set(gca,'xtick',xtick_interval,'xticklabels',xtick_list)
% legend(legend_label);

%% 2-D pareto frontier
figure('Name','2-D pareto','NumberTitle','off');
hold on;
grid on;    
box on;

plot(trigger_time, system_cost,'*-')

title('Pareto frontier under different data resolution ');
ylabel('System cost');
xlabel('Trigger times');
% set(gca,'xlim',[0,length(xtick_list)],'xtick',xtick_list)
% set(gca,'xtick',xtick_interval,'xticklabels',xtick_list)
