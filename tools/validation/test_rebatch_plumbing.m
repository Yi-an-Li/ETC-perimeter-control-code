function test_rebatch_plumbing()
% 小规模验证：1 个 attack-free 基线(1 run) + 1 个 A2 ETC+Open bin(2 runs)。
% 确认配置传递 / run_main_to_output 集成 / metrics_summary 正常。约 ~1 分钟。
root = setup_project_paths();

setcfg("Static_ETC","Open","None",0,0);
db = run_main_to_output(1, 2025, 0, true);
bcsv = string(fullfile(db,"1.csv"));
fprintf('[TEST] baseline dir = %s | exists=%d\n', db, isfile(bcsv));

setcfg("Static_ETC","Open","Cyber_Attack",0.2,0.3);
assignin('base','BASELINE_CSV_OVERRIDE', bcsv);
d = run_main_to_output(2, 2025, 0, true);
msum = fullfile(d,'summary','metrics_summary.csv');
fprintf('[TEST] bin dir = %s\n', d);
fprintf('[TEST] metrics_summary exists = %d\n', isfile(msum));
if isfile(msum)
    T = readtable(msum);
    disp(T(:,{'run','converged','N_trig','N_eff','cost_tot_all','Rloss_all'}));
end
fprintf('[TEST] PLUMBING OK\n');
end

function setcfg(ctrl, sens, atk, lo, hi)
    assignin('base','CONTROLLER_MODE',ctrl);
    assignin('base','CONTROL_LAW_MODE',"PI");
    assignin('base','RUN_MODE',"Test");
    assignin('base','SYSTEM_TRAN_MODE',"Trans");
    assignin('base','DEMAND_MODE',"Static");
    assignin('base','SENSOR_OBSERVER_MODE',sens);
    assignin('base','ATTACK_MODE_OVERRIDE',atk);
    assignin('base','ATTACK_LOW',double(lo));
    assignin('base','ATTACK_HIGH',double(hi));
    assignin('base','BASELINE_CSV_OVERRIDE',"");
    assignin('base','ENABLE_PLOTS_OVERRIDE',0);
    assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0);
    assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
    assignin('base','FIXED_INFO_STEPS_OVERRIDE',[]);
    assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE',[]);
end
