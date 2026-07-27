clear all;
close all;
clc;
dbstop if error

%% Configuration
%----------------------------------------------------------------------------------------
% A script for sensitivity analysis of "data resolution" &"control interval"
% by: Steven Su
% revised: Mar 2023
% This is the 'MAIN' program

s=pwd;
filePath='..\..\Results\ETC\5_Sampletime_tau';
% filepath=[current_path,"\Results\ETC\5_Sampletime_tau"];
% addpath("..\Results\ETC\5_Sampletime_tau")
addpath(filePath)
cd(s)

sample_time = [60, 180, 360, 480, 720];

%% set file name and lables
for i=1:1:length(sample_time)
    file_name(i) = ["Sampletime_"+num2str(sample_time(i))];
    legend_label(i)= ["\tau="+num2str(sample_time(i)/60)+"mins"];
end


%% load results
result_all=cell(length(file_name),1);

for i=1:1:length(file_name)
    load(file_name(i), 'result')
    result_all{i}=load(file_name(i), 'result');
end

%% set xticks
tau = [30:30:1200]/60;
index=1;
xlable_interval = 6;
xtick_interval = [1:xlable_interval:size(result,1)]; % set the xticks
% set the xtick labels
for i=1:xlable_interval:length(tau)
    xtick_list(index) = [num2str(tau(i+1))+"mins"];
    index = index+1;
end
%% set color
cstring='rgbcmyk';

%% State cost
figure('Name','State cost','NumberTitle','off');
hold on;
grid on;
box on;
for i=1:1:length(sample_time)
    plot(flip(cell2mat(result_all{i,1}.result(:,4))),'*-','color',cstring(i));
end

title('State cost under different data resolution');
xlabel('Control interval');
ylabel('Cost');
% set(gca,'xlim',[0,length(xtick_list)],'xtick',xtick_list)
set(gca,'xtick',xtick_interval,'xticklabels',xtick_list)
legend(legend_label);
% set(A,'LineWidth',1.5);set(B,'LineWidth',1.5);

%% Overall cost

figure('Name','Overall cost','NumberTitle','off');
hold on;
grid on;
box on;
for i=1:1:length(sample_time)
    plot(flip(cell2mat(result_all{i,1}.result(:,3))),'*-','color',cstring(i));
end

title('System cost under different control intervals');
xlabel('Control interval');
ylabel('Cost');
% set(gca,'xlim',[0,length(xtick_list)],'xtick',xtick_list)
set(gca,'xtick',xtick_interval,'xticklabels',xtick_list)
legend(legend_label);

%% Control cost
figure('Name','Control cost','NumberTitle','off');
hold on;
grid on;
box on;

for i=1:1:length(sample_time)
    plot(flip(cell2mat(result_all{i,1}.result(:,5))),'*-','color',cstring(i));
end

title('Control cost under different control intervals');
xlabel('Control interval');
ylabel('Cost');
% set(gca,'xlim',[0,length(xtick_list)],'xtick',xtick_list)
set(gca,'xtick',xtick_interval,'xticklabels',xtick_list)
legend(legend_label);

%% trigger times
figure('Name','trigger times','NumberTitle','off');
hold on;
grid on;
box on;

for i=1:1:length(sample_time)
    for k=1:1:size(result,1)
        result_all{i,1}.result{k,7} = size(result_all{i,1}.result{k,6},2);
    end
    plot(flip(cell2mat(result_all{i,1}.result(:,7))),'*-','color',cstring(i));
end

title('Trigger times under different control intervals');
xlabel('Control interval');
ylabel('Trigger times');
% set(gca,'xlim',[0,length(xtick_list)],'xtick',xtick_list)
set(gca,'xtick',xtick_interval,'xticklabels',xtick_list)
legend(legend_label);

%% 2-D pareto frontier
figure('Name','2-D pareto','NumberTitle','off');
hold on;
grid on;
box on;

for i=1:1:length(sample_time)

    plot(cell2mat(result_all{i,1}.result(:,7)),cell2mat(result_all{i,1}.result(:,3)),'*-','color',cstring(i));
end

title('Pareto frontier under different control intervals');
ylabel('System cost');
xlabel('Trigger times');
% set(gca,'xlim',[0,length(xtick_list)],'xtick',xtick_list)
% set(gca,'xtick',xtick_interval,'xticklabels',xtick_list)
legend(legend_label);

%% 3-D pareto frontier
% close all
% figure('Name','3-D pareto','NumberTitle','off');
% hold on;
% % grid on;
% box on;
% 
% for i=1:1:length(sample_time)
%     view(3)
%     z_vector=zeros(size(result,1),1)+sample_time(i)/60
% 
%      plot3(cell2mat(result_all{i,1}.result(:,7)),z_vector,cell2mat(result_all{i,1}.result(:,3)));
% %     surf(cell2mat(result_all{i,1}.result(:,7)),cell2mat(result_all{i,1}.result(:,3)),z_vector);
% 
% end
% 
% 
% title('Pareto frontier under different sample time');
% xlabel('System cost');
% ylabel('Trigger times');
% axis square;
% set(gca,'xlim',[0,length(xtick_list)],'xtick',xtick_list)
% set(gca,'xtick',xtick_interval,'xticklabels',xtick_list)
% legend(legend_label);