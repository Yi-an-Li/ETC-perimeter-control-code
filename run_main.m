clc; clear; close all;
dbstop if error

addpath(genpath('.\ADP'));
addpath(genpath('.\ETC'));
addpath(genpath('.\MFD'));
addpath(genpath('.\Simulation'));
addpath(genpath('.\Plot'));
addpath(genpath('.\CyberAttack'));

n_runs   = 10;
baseSeed = 2025;

% 1) 批量跑（会返回 output/xxx 场景目录）
scenario_dir = run_main_to_output(n_runs, baseSeed);

% 2) 统一画 mean±std 并保存到同一目录 figure/
fig_dir = fullfile(scenario_dir, 'figure');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end

% n1 / n2（你函数里默认 y 轴是 2800~5500，正好适配）
plot_mean_variance(scenario_dir, 'n1', ...
    'Label', 'n1', ...
    'Title', 'Mean ± Std: n1', ...
    'SavePath', fullfile(fig_dir, 'MeanVar_n1.png'));

fprintf('[OK] Batch plots saved to: %s\n', fig_dir);