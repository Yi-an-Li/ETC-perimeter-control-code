function run_adp_eval_0624(nRuns, baseSeed)
% ADP 在修复后仿真器下"重评估"(沿用现有 W_best 权重, 非重训)，让 §5 的 P 行(新仿真器)
% 与 ADP 行口径自洽。配置 TTC+ADP / ETC+ADP(均 Close)，随机符号，A1/A2，6 bins。
% 注：这是"评估"不是 #3-C2 的含噪重训(那是另一轮、需谨慎)。
if nargin < 1 || isempty(nRuns),   nRuns   = 30;   end
if nargin < 2 || isempty(baseSeed),baseSeed = 2025; end
root = setup_project_paths();
out_root = fullfile(root,'output'); logf = fullfile(out_root,'adpeval_0624_progress.log');
try
    body(nRuns, baseSeed, out_root, logf);
catch ME
    plog(logf, sprintf('!!!! FATAL: %s', ME.message));
    fid=fopen(fullfile(out_root,'adpeval_0624_FAIL.flag'),'w'); fprintf(fid,'%s',ME.message); fclose(fid);
end
end

function body(nRuns, baseSeed, out_root, logf)
plog(logf, sprintf('======== ADP-EVAL 0624 START nRuns=%d ========', nRuns));
bins = [0 .1; .1 .2; .2 .3; .3 .4; .4 .5; .5 .6];
pairs = { "Static_ETC","Close",'ETC_ADP';
          "TTC","Close",'TTC_ADP'; };
base_csv = strings(size(pairs,1),1); index = {};
for p = 1:size(pairs,1)
    try
        d = run_scn(pairs{p,1}, pairs{p,2}, "None", 0,0, 1, baseSeed, "", logf, sprintf('BASE_%s',pairs{p,3}));
        base_csv(p) = string(fullfile(d,"1.csv")); index(end+1,:)={sprintf('BASE_%s',pairs{p,3}),d}; %#ok<AGROW>
    catch ME, plog(logf, sprintf('[BASE FAIL] %s : %s', pairs{p,3}, ME.message)); end
end
attacks = { "Cyber_Attack",'A2'; "Information_Loss",'A1' };
for a = 1:size(attacks,1)
  atk = attacks{a,1}; atag = attacks{a,2};
  for p = 1:size(pairs,1)
    for b = 1:size(bins,1)
      tag = sprintf('%s_%s_bin%d_%0.1f-%0.1f', atag, pairs{p,3}, b, bins(b,1), bins(b,2));
      try
        d = run_scn(pairs{p,1}, pairs{p,2}, atk, bins(b,1), bins(b,2), nRuns, baseSeed, base_csv(p), logf, tag);
        index(end+1,:) = {tag, d}; %#ok<AGROW>
        plog(logf, sprintf('[OK ] %-24s -> %s', tag, d));
      catch ME, plog(logf, sprintf('[FAIL] %-24s : %s', tag, ME.message)); end
    end
  end
end
try, writetable(cell2table(index,'VariableNames',{'tag','dir'}), fullfile(out_root,'adpeval_0624_index.csv')); catch, end
plog(logf, '======== ADP-EVAL 0624 DONE ========');
fid=fopen(fullfile(out_root,'adpeval_0624_DONE.flag'),'w'); fprintf(fid,'done'); fclose(fid);
end

function d = run_scn(ctrl, sens, atk, lo, hi, nRuns, baseSeed, baseline_csv, logf, tag)
    assignin('base','CONTROLLER_MODE',ctrl);  assignin('base','CONTROL_LAW_MODE',"ADP");
    assignin('base','RUN_MODE',"Test"); assignin('base','SYSTEM_TRAN_MODE',"Trans");
    assignin('base','DEMAND_MODE',"Static"); assignin('base','SENSOR_OBSERVER_MODE',sens);
    assignin('base','ATTACK_MODE_OVERRIDE',atk);
    assignin('base','ATTACK_LOW',double(lo)); assignin('base','ATTACK_HIGH',double(hi));
    assignin('base','BASELINE_CSV_OVERRIDE',baseline_csv);
    assignin('base','ENABLE_PLOTS_OVERRIDE',0); assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0);
    assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
    assignin('base','FIXED_INFO_STEPS_OVERRIDE',[]); assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE',[]);
    assignin('base','ATTACK_SIGN_OVERRIDE',[]);
    plog(logf, sprintf('  -> %-24s (ctrl=%s sens=%s atk=%s bin=[%.1f,%.1f] n=%d)', tag, ctrl, sens, atk, lo, hi, nRuns));
    d = run_main_to_output(nRuns, baseSeed, 0, true);
end

function plog(logf, msg)
    fid = fopen(logf,'a'); if fid>0, fprintf(fid,'%s\n',msg); fclose(fid); end
    fprintf('%s\n', msg);
end
