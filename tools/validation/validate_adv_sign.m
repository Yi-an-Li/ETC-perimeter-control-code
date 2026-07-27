function validate_adv_sign()
% 验证 ATTACK_SIGN_OVERRIDE 符号映射：ETC_P(Close) A1 bin6 应 +1→~8180(欠报致拥堵), -1→~3252(过报排空)。
root = setup_project_paths();
pre = {dir('log_*.csv').name};
prem = {dir('log_*_meta.json').name};

for sgn = [1 -1]
  costs = [];
  for seed = 1:6
    assignin('base','CONTROLLER_MODE',"Static_ETC");  assignin('base','CONTROL_LAW_MODE',"PI");
    assignin('base','RUN_MODE',"Test"); assignin('base','SYSTEM_TRAN_MODE',"Trans");
    assignin('base','DEMAND_MODE',"Static"); assignin('base','SENSOR_OBSERVER_MODE',"Close");
    assignin('base','ATTACK_MODE_OVERRIDE',"Information_Loss");
    assignin('base','ATTACK_LOW',0.5); assignin('base','ATTACK_HIGH',0.6);
    assignin('base','BASELINE_CSV_OVERRIDE',""); assignin('base','ENABLE_PLOTS_OVERRIDE',0);
    assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0); assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
    assignin('base','FIXED_INFO_STEPS_OVERRIDE',[]); assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE',[]);
    assignin('base','ATTACK_SIGN_OVERRIDE',sgn);
    evalc(sprintf("evalin('base','rng(%d); Main');", seed));
    c = evalin('base','cost_tot_all');
    af = evalin('base','ATTACK_INTENSITY*ATTACK_FACTOR');
    costs(end+1) = c; %#ok<AGROW>
    fprintf('  sign=%+d seed=%d  a=%+.3f  cost=%.0f\n', sgn, seed, af, c);
  end
  fprintf('==> sign=%+d  MEAN cost=%.0f\n\n', sgn, mean(costs));
end
fprintf('[期望] +1 (有害/欠报) cost 远高于 -1 (良性/过报)；若反了说明符号映射要翻。\n');

nc = setdiff({dir('log_*.csv').name}, pre);  for j=1:numel(nc), delete(nc{j}); end
nm = setdiff({dir('log_*_meta.json').name}, prem); for j=1:numel(nm), delete(nm{j}); end
end
