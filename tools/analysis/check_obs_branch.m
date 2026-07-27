function check_obs_branch()
  pre_csv  = {dir('log_*.csv').name};
  pre_meta = {dir('log_*_meta.json').name};
  cfgs = {
    'Close_A1',"Static_ETC","Close","Information_Loss";
    'Open_A1', "Static_ETC","Open", "Information_Loss";
    'Close_A2',"Static_ETC","Close","Cyber_Attack";
    'Open_A2', "Static_ETC","Open", "Cyber_Attack";
  };
  for i=1:size(cfgs,1)
    assignin('base','CONTROLLER_MODE',cfgs{i,2});
    assignin('base','CONTROL_LAW_MODE',"PI");
    assignin('base','RUN_MODE',"Test"); assignin('base','SYSTEM_TRAN_MODE',"Trans");
    assignin('base','DEMAND_MODE',"Static");
    assignin('base','SENSOR_OBSERVER_MODE',cfgs{i,3});
    assignin('base','ATTACK_MODE_OVERRIDE',cfgs{i,4});
    assignin('base','ATTACK_LOW',0.2); assignin('base','ATTACK_HIGH',0.3);
    assignin('base','BASELINE_CSV_OVERRIDE',""); assignin('base','ENABLE_PLOTS_OVERRIDE',0);
    assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0); assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
    evalc("evalin('base','rng(1); Main');");
    cost = evalin('base','cost_tot_all');
    xh = evalin('base','x_hat'); xx = evalin('base','x');
    n = min(size(xh,2), size(xx,2));
    d = max(abs(xh(:,1:n) - xx(:,1:n)),[],'all');
    fprintf('%-9s cost=%.6f  max|xhat-x|=%.4g\n', cfgs{i,1}, cost, d);
  end
  % 只删本次新增的 root log/meta（保护默认 baseline CSV）
  nc = setdiff({dir('log_*.csv').name}, pre_csv);
  for j=1:numel(nc), delete(nc{j}); end
  nm = setdiff({dir('log_*_meta.json').name}, pre_meta);
  for j=1:numel(nm), delete(nm{j}); end
end
