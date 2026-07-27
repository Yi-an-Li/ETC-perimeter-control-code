function validate_sweep_overrides()
% 验证 L_OVERRIDE 改变 A1 下 cost、ETC_THETA_OVERRIDE 改变触发数。
root = setup_project_paths();
pre = {dir('log_*.csv').name}; prem = {dir('log_*_meta.json').name};

    function [c,nt] = run1(atk, lo, hi, Lov, thetaov)
        assignin('base','CONTROLLER_MODE',"Static_ETC"); assignin('base','CONTROL_LAW_MODE',"PI");
        assignin('base','RUN_MODE',"Test"); assignin('base','SYSTEM_TRAN_MODE',"Trans");
        assignin('base','DEMAND_MODE',"Static"); assignin('base','SENSOR_OBSERVER_MODE',"Open");
        assignin('base','ATTACK_MODE_OVERRIDE',atk);
        assignin('base','ATTACK_LOW',lo); assignin('base','ATTACK_HIGH',hi);
        assignin('base','BASELINE_CSV_OVERRIDE',""); assignin('base','ENABLE_PLOTS_OVERRIDE',0);
        assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0); assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
        assignin('base','FIXED_INFO_STEPS_OVERRIDE',[]); assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE',[]);
        assignin('base','ATTACK_SIGN_OVERRIDE',[]);
        if isempty(Lov), assignin('base','L_OVERRIDE',[]); else, assignin('base','L_OVERRIDE',Lov); end
        if isempty(thetaov), assignin('base','ETC_THETA_OVERRIDE',[]); else, assignin('base','ETC_THETA_OVERRIDE',thetaov); end
        evalc("evalin('base','rng(1); Main');");
        c = evalin('base','cost_tot_all'); nt = evalin('base','N_trig');
    end

[c1,~]  = run1("Information_Loss",0.5,0.6, 0.01, []);
[c2,~]  = run1("Information_Loss",0.5,0.6, 0.60, []);
fprintf('L sweep (A1 0.5-0.6): L=0.01 cost=%.0f | L=0.60 cost=%.0f  (应不同)\n', c1, c2);

[~,n1] = run1("None",0,0, [], 0.01);
[~,n2] = run1("None",0,0, [], 0.60);
fprintf('theta sweep (attack-free): theta=0.01 Ntrig=%d | theta=0.60 Ntrig=%d  (应: 小theta多触发)\n', n1, n2);

nc = setdiff({dir('log_*.csv').name}, pre);  for j=1:numel(nc), delete(nc{j}); end
nm = setdiff({dir('log_*_meta.json').name}, prem); for j=1:numel(nm), delete(nm{j}); end
fprintf('VALIDATE DONE\n');
end
