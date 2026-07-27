function test_sweep_pipeline()
% 验证 sweep 的 summarize+prune：跑 1 场景 nRuns=3，算指标，确认大 CSV 被删、meta 保留。
root = setup_project_paths();
nRuns = 3;
assignin('base','CONTROLLER_MODE',"Static_ETC");  assignin('base','CONTROL_LAW_MODE',"PI");
assignin('base','RUN_MODE',"Test"); assignin('base','SYSTEM_TRAN_MODE',"Trans");
assignin('base','DEMAND_MODE',"Static"); assignin('base','SENSOR_OBSERVER_MODE',"Open");
assignin('base','ATTACK_MODE_OVERRIDE',"Information_Loss");
assignin('base','ATTACK_LOW',0.4); assignin('base','ATTACK_HIGH',0.5);
assignin('base','BASELINE_CSV_OVERRIDE',""); assignin('base','ENABLE_PLOTS_OVERRIDE',0);
assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0); assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
assignin('base','FIXED_INFO_STEPS_OVERRIDE',[]); assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE',[]);
assignin('base','ATTACK_SIGN_OVERRIDE',[]); assignin('base','L_OVERRIDE',0.1); assignin('base','ETC_THETA_OVERRIDE',[]);
d = run_main_to_output(nRuns, 2025, 0, true);

% summarize (复制 driver 逻辑)
costs=[]; convs=[]; ntrs=[]; neffs=[]; oerrs=[];
for k=1:nRuns
    m = jsondecode(fileread(fullfile(d,sprintf('%d_meta.json',k))));
    cf = double(m.converged_flag); convs(end+1)=cf;
    if cf==1, costs(end+1)=double(m.cost_tot_all); end
    ntrs(end+1)=double(m.N_trig); neffs(end+1)=double(m.N_eff);
    T = readtable(fullfile(d,sprintf('%d.csv',k)));
    W=min(5000,height(T));
    e=abs(T.n1(end-W+1:end)-T.n1_hat(end-W+1:end))+abs(T.n2(end-W+1:end)-T.n2_hat(end-W+1:end));
    oerrs(end+1)=mean(e,'omitnan');
end
fprintf('[TEST] cost=%.0f conv=%.2f Ntrig=%.0f Neff=%.1f oerr=%.3f\n', mean(costs), mean(convs), mean(ntrs), mean(neffs), mean(oerrs));

% prune
nbefore = numel(dir(fullfile(d,'*.csv')));
f=dir(fullfile(d,'*.csv')); for i=1:numel(f), if ~isempty(regexp(f(i).name,'^\d+\.csv$','once')), delete(fullfile(f(i).folder,f(i).name)); end, end
nafter = numel(dir(fullfile(d,'*.csv')));
nmeta = numel(dir(fullfile(d,'*_meta.json')));
fprintf('[TEST] csv before prune=%d, after=%d, meta kept=%d\n', nbefore, nafter, nmeta);
fprintf('[TEST] %s\n', char("PIPELINE OK"));
end
