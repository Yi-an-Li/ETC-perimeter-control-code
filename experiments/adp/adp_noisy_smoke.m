function adp_noisy_smoke()
% [#3-C2] ADP 含噪重训 — SMOKE 闸（先验后上全量）。
% 用极小 IterTime=2 / SampleTime=200 跑一次 noisy 训练，确认：
%   能调用 Calculate_PolicyIteration_noisy、cost 有限、产出可加载的 W_best、且报每迭代耗时
%   以便外推全量(IterTime=100/SampleTime=1e4)总时长。**不覆盖任何珍贵 W_best_*.mat**。
% 判定打印：ADP_NOISY_SMOKE_OK / ADP_NOISY_SMOKE_BAD / ADP_NOISY_SMOKE_ERR
root = setup_project_paths();
smoke_mat = fullfile(root,'W_best_smoke_noisy.mat');
pre = {dir('log_*.csv').name}; prem = {dir('log_*_meta.json').name};
try
    % ---- 训练态 + attack-aware 选择的全部 override（含噪重训分支 ON）----
    assignin('base','CONTROLLER_MODE',"TTC");      assignin('base','CONTROL_LAW_MODE',"ADP");
    assignin('base','RUN_MODE',"Train");           assignin('base','SYSTEM_TRAN_MODE',"Trans");
    assignin('base','DEMAND_MODE',"Static");       assignin('base','SENSOR_OBSERVER_MODE',"Close");
    assignin('base','ATTACK_MODE_OVERRIDE',"Cyber_Attack");
    assignin('base','ATTACK_LOW',0.2);             assignin('base','ATTACK_HIGH',0.3);
    assignin('base','ENABLE_PLOTS_OVERRIDE',0);    assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0);
    assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
    assignin('base','BASELINE_CSV_OVERRIDE',"");
    assignin('base','FIXED_INFO_STEPS_OVERRIDE',[]); assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE',[]);
    assignin('base','ATTACK_SIGN_OVERRIDE',[]);    assignin('base','L_OVERRIDE',[]); assignin('base','ETC_THETA_OVERRIDE',[]);
    % noisy 重训钩子（仅 smoke 这里 ON）
    assignin('base','ADP_NOISY_OVERRIDE',1);
    assignin('base','ADP_NOISE_LEVEL_OVERRIDE',0.3);
    assignin('base','ADP_NOISY_SAVENAME_OVERRIDE','W_best_smoke_noisy.mat');
    assignin('base','ADP_ITERTIME_OVERRIDE',2);    assignin('base','ADP_SAMPLETIME_OVERRIDE',200);

    tic; evalin('base','rng(1); Main'); wall = toc;

    ok = false;
    if exist(smoke_mat,'file')
        S = load(smoke_mat);
        if isfield(S,'W_best') && all(isfinite(S.W_best(:))) && isreal(S.W_best)
            ok = true;
        end
    end
    % 每迭代耗时（noisy 函数返回 time 向量到 base）-> 外推全量
    try, t = evalin('base','time'); per = mean(t); catch, per = wall/2; end
    full_est_min = per * 100 / 60;   % 全量 IterTime=100 估时（单 controller）
    fprintf('  [smoke] wall=%.1fs  per-iter=%.1fs  =>  全量(100迭代)约 %.1f min/controller\n', wall, per, full_est_min);

    % 清理：smoke 产物 + 本轮新增 log
    if exist(smoke_mat,'file'), delete(smoke_mat); end
    nc = setdiff({dir('log_*.csv').name}, pre);     for j=1:numel(nc), delete(nc{j}); end
    nm = setdiff({dir('log_*_meta.json').name}, prem); for j=1:numel(nm), delete(nm{j}); end

    if ok, fprintf('ADP_NOISY_SMOKE_OK\n'); else, fprintf('ADP_NOISY_SMOKE_BAD\n'); end
catch ME
    fprintf('ADP_NOISY_SMOKE_ERR %s\n', ME.message);
    fprintf('  @ %s line %d\n', ME.stack(1).name, ME.stack(1).line);
end
% 关闭 noisy 钩子，避免污染后续 base 工作区调用
assignin('base','ADP_NOISY_OVERRIDE',[]);
assignin('base','ADP_ITERTIME_OVERRIDE',[]); assignin('base','ADP_SAMPLETIME_OVERRIDE',[]);
end
