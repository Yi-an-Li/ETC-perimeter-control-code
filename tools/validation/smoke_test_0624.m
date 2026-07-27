function smoke_test_0624()
% 验证 #0 观测器时序修复后各配置可正常跑通，并给单次运行计时。
% 只跑单次/配置，用于批量耗时估算。不写 output/，CSV 留在 root 由调用方清理。
clc;
addpath(genpath('.\ADP'));  addpath(genpath('.\ETC'));  addpath(genpath('.\TTC'));
addpath(genpath('.\MFD'));  addpath(genpath('.\Simulation')); addpath(genpath('.\Plot'));
addpath(genpath('.\CyberAttack')); addpath(genpath('.\batch_overrides'));

% [VERIFY] 确认用的是 ETC7.4 工作仓库里的（已改）源文件，不是任何备份副本
fprintf('cwd  = %s\n', pwd);
fprintf('Main = %s\n', which('Main'));
fprintf('Sim  = %s\n', which('Simulate_fix_step'));

cfgs = {
  % name,            CONTROLLER,   CONTROL_LAW, SENSOR,  ATTACK
  'ETCP_Close_None',  "Static_ETC", "PI", "Close", "None";
  'ETCP_Close_A1',    "Static_ETC", "PI", "Close", "Information_Loss";
  'ETCP_Open_A1',     "Static_ETC", "PI", "Open",  "Information_Loss";
  'ETCP_Open_A2',     "Static_ETC", "PI", "Open",  "Cyber_Attack";
  'TTCP_Close_None',  "TTC",        "PI", "Close", "None";
};

fprintf('\n===== SMOKE TEST (Option A observer-timing fix) =====\n');
% 记录已存在的 log，结尾只删新增的（保护默认 baseline CSV）
pre_csv  = {dir('log_*.csv').name};
pre_meta = {dir('log_*_meta.json').name};
for i = 1:size(cfgs,1)
    assignin('base','CONTROLLER_MODE',      cfgs{i,2});
    assignin('base','CONTROL_LAW_MODE',     cfgs{i,3});
    assignin('base','RUN_MODE',             "Test");
    assignin('base','SYSTEM_TRAN_MODE',     "Trans");
    assignin('base','DEMAND_MODE',          "Static");
    assignin('base','SENSOR_OBSERVER_MODE', cfgs{i,4});
    assignin('base','ATTACK_MODE_OVERRIDE', cfgs{i,5});
    assignin('base','ATTACK_LOW',           0.2);
    assignin('base','ATTACK_HIGH',          0.3);
    assignin('base','BASELINE_CSV_OVERRIDE',"");
    assignin('base','ENABLE_PLOTS_OVERRIDE',0);
    assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0);
    assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);

    t0 = tic;
    try
        evalc("evalin('base','rng(1); Main');");
        el = toc(t0);
        cost  = evalin('base','cost_tot_all');
        conv  = evalin('base','converged_flag');
        ntrig = evalin('base','N_trig');
        neff  = evalin('base','N_eff');
        fprintf('[OK]   %-16s | %6.2fs | cost=%.5g conv=%d Ntrig=%d Neff=%d\n', ...
            cfgs{i,1}, el, cost, conv, ntrig, neff);
    catch ME
        fprintf('[FAIL] %-16s | error: %s\n', cfgs{i,1}, ME.message);
    end
end

% 清理 smoke 本次新增的 root log/meta（不动已存在的默认 baseline 等）
new_csv  = setdiff({dir('log_*.csv').name}, pre_csv);
new_meta = setdiff({dir('log_*_meta.json').name}, pre_meta);
for j = 1:numel(new_csv),  delete(new_csv{j});  end
for j = 1:numel(new_meta), delete(new_meta{j}); end
fprintf('===== SMOKE TEST DONE =====\n\n');
end
