function adp_smoke_check()
% ADP 安全闸：在修复后仿真器下跑 2 个 ADP run，确认能加载权重、cost 有限、不报错。
% 打印 ADP_SMOKE_OK / ADP_SMOKE_BAD / ADP_SMOKE_ERR 供夜间调度判定。
root = setup_project_paths();
pre = {dir('log_*.csv').name}; prem = {dir('log_*_meta.json').name};
try
    oks = 0;
    for seed = 1:2
        assignin('base','CONTROLLER_MODE',"TTC");  assignin('base','CONTROL_LAW_MODE',"ADP");
        assignin('base','RUN_MODE',"Test"); assignin('base','SYSTEM_TRAN_MODE',"Trans");
        assignin('base','DEMAND_MODE',"Static"); assignin('base','SENSOR_OBSERVER_MODE',"Close");
        assignin('base','ATTACK_MODE_OVERRIDE',"Cyber_Attack");
        assignin('base','ATTACK_LOW',0.2); assignin('base','ATTACK_HIGH',0.3);
        assignin('base','BASELINE_CSV_OVERRIDE',""); assignin('base','ENABLE_PLOTS_OVERRIDE',0);
        assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0); assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
        assignin('base','FIXED_INFO_STEPS_OVERRIDE',[]); assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE',[]);
        assignin('base','ATTACK_SIGN_OVERRIDE',[]);
        evalc(sprintf("evalin('base','rng(%d); Main');", seed));
        c = evalin('base','cost_tot_all');
        if isfinite(c) && c > 0, oks = oks + 1; end
        fprintf('  ADP run seed=%d cost=%.1f\n', seed, c);
    end
    nc = setdiff({dir('log_*.csv').name}, pre);  for j=1:numel(nc), delete(nc{j}); end
    nm = setdiff({dir('log_*_meta.json').name}, prem); for j=1:numel(nm), delete(nm{j}); end
    if oks == 2, fprintf('ADP_SMOKE_OK\n'); else, fprintf('ADP_SMOKE_BAD\n'); end
catch ME
    fprintf('ADP_SMOKE_ERR %s\n', ME.message);
end
end
