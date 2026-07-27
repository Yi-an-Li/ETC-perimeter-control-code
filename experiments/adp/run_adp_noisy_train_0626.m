function run_adp_noisy_train_0626(noise_level)
% [#3-C2] ADP attack-aware 含噪重训 — 全量训练（smoke 通过后再跑）。
% 跑两个 controller 上下文，产两个 noisy 权重，**绝不覆盖** W_best_ttc.mat / W_best_etc.mat：
%   CONTROLLER_MODE=TTC        -> W_best_ttc_noisy.mat
%   CONTROLLER_MODE=Static_ETC -> W_best_etc_noisy.mat
% 训练态：x_obs = x.*(1+noise_level*u) 腐蚀控制端；真动力学/代价用真 x；
% 内层 Simulate_fix_step 在 Cyber_Attack(0.2~0.3) 全局下跑 => attack-aware 选 W_best。
% 全量 IterTime=100 / SampleTime=1e4（用 Main.m 默认；不设 ADP_ITERTIME/SAMPLETIME override）。
if nargin < 1 || isempty(noise_level), noise_level = 0.3; end
root = setup_project_paths();
out_root = fullfile(root,'output'); logf = fullfile(out_root,'adp_noisy_train_0626_progress.log');
plog(logf, sprintf('======== ADP NOISY TRAIN START noise=%.2f ========', noise_level));

jobs = { "TTC",        'W_best_ttc_noisy.mat';
         "Static_ETC", 'W_best_etc_noisy.mat' };
pre = {dir('log_*.csv').name}; prem = {dir('log_*_meta.json').name};
for j = 1:size(jobs,1)
    ctrl = jobs{j,1}; sn = jobs{j,2};
    try
        assignin('base','CONTROLLER_MODE',ctrl);    assignin('base','CONTROL_LAW_MODE',"ADP");
        assignin('base','RUN_MODE',"Train");        assignin('base','SYSTEM_TRAN_MODE',"Trans");
        assignin('base','DEMAND_MODE',"Static");    assignin('base','SENSOR_OBSERVER_MODE',"Close");
        assignin('base','ATTACK_MODE_OVERRIDE',"Cyber_Attack");
        assignin('base','ATTACK_LOW',0.2);          assignin('base','ATTACK_HIGH',0.3);
        assignin('base','ENABLE_PLOTS_OVERRIDE',0); assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0);
        assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1); assignin('base','BASELINE_CSV_OVERRIDE',"");
        assignin('base','FIXED_INFO_STEPS_OVERRIDE',[]); assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE',[]);
        assignin('base','ATTACK_SIGN_OVERRIDE',[]); assignin('base','L_OVERRIDE',[]); assignin('base','ETC_THETA_OVERRIDE',[]);
        assignin('base','ADP_NOISY_OVERRIDE',1);
        assignin('base','ADP_NOISE_LEVEL_OVERRIDE',noise_level);
        assignin('base','ADP_NOISY_SAVENAME_OVERRIDE',sn);
        assignin('base','ADP_ITERTIME_OVERRIDE',[]); assignin('base','ADP_SAMPLETIME_OVERRIDE',[]); % 全量默认
        plog(logf, sprintf('  -> training ctrl=%s  -> %s', ctrl, sn));
        tic; evalin('base','rng(7); Main'); wall = toc;
        if exist(fullfile(root,sn),'file'), st = 'SAVED'; else, st = '!!NO-FILE'; end
        plog(logf, sprintf('  [OK] ctrl=%s  %.1f min  %s=%s', ctrl, wall/60, sn, st));
    catch ME
        plog(logf, sprintf('  [FAIL] ctrl=%s : %s @%s L%d', ctrl, ME.message, ME.stack(1).name, ME.stack(1).line));
    end
end
% 清理训练期可能产生的 log（训练 Test-sim 一般不写，稳妥起见仍清）
nc = setdiff({dir('log_*.csv').name}, pre);        for j=1:numel(nc), delete(nc{j}); end
nm = setdiff({dir('log_*_meta.json').name}, prem); for j=1:numel(nm), delete(nm{j}); end
% 关闭 noisy 钩子
assignin('base','ADP_NOISY_OVERRIDE',[]);
plog(logf, '======== ADP NOISY TRAIN DONE ========');
fid=fopen(fullfile(out_root,'adp_noisy_train_0626_DONE.flag'),'w'); fprintf(fid,'done'); fclose(fid);
end

function plog(logf, msg)
    fid = fopen(logf,'a'); if fid>0, fprintf(fid,'%s\n',msg); fclose(fid); end
    fprintf('%s\n', msg);
end
