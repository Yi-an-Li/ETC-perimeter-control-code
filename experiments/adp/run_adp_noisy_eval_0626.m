function run_adp_noisy_eval_0626(nRuns, baseSeed)
% [#3-C2] 评估 attack-aware 含噪重训的 ADP 权重，与原 ADP / P 同口径两子集对照。
% weight-swap：临时把 W_best_{etc,ttc}_noisy.mat 覆盖 Main.m Test 模式加载的 W_best_ttc.mat，
%   跑完务必恢复（备份 -> W_best_ttc.__bak_noisy_eval__.mat，恢复后删备份）。
% 口径与 run_adp_eval_0624 完全一致：Close、随机符号、A1/A2、6 bins、nRuns（默认30，对齐手稿）。
% 产 adpeval_noisy_0626_index.csv(+_n30 供 honest 脚本读)；每个受攻击场景跑完即裁大 csv
%   (honest 汇总只读 *_meta.json) 保磁盘。BASE 的 csv 保留作 Rloss 基线。
if nargin<1||isempty(nRuns), nRuns=30; end
if nargin<2||isempty(baseSeed), baseSeed=2025; end
root = setup_project_paths();
out_root=fullfile(root,'output'); logf=fullfile(out_root,'adpeval_noisy_0626_progress.log');
live=fullfile(root,'W_best_ttc.mat'); bak=fullfile(root,'W_best_ttc.__bak_noisy_eval__.mat');
plog(logf, sprintf('======== ADP-NOISY-EVAL START nRuns=%d ========', nRuns));
copyfile(live, bak, 'f'); plog(logf, sprintf('backed up %s -> %s', live, bak));

bins=[0 .1; .1 .2; .2 .3; .3 .4; .4 .5; .5 .6];
attacks={"Cyber_Attack",'A2'; "Information_Loss",'A1'};
jobs={ "Static_ETC",'ETC_ADPn','W_best_etc_noisy.mat';
       "TTC",       'TTC_ADPn','W_best_ttc_noisy.mat' };
index={};
try
  for j=1:size(jobs,1)
    ctrl=jobs{j,1}; tagc=jobs{j,2}; wfile=fullfile(root,jobs{j,3});
    if ~exist(wfile,'file'), plog(logf,sprintf('[SKIP] missing weight %s',jobs{j,3})); continue; end
    copyfile(wfile, live, 'f');   % 换入 noisy 权重
    plog(logf, sprintf('=== controller=%s  weight=%s ===', ctrl, jobs{j,3}));
    % BASE（attack-free，作该 controller 攻击场景的 Rloss 基线；保留其 csv 不裁）
    dB=run_scn(ctrl,"Close","None",0,0,1,baseSeed,"",logf,sprintf('BASE_%s',tagc));
    base_csv=string(fullfile(dB,"1.csv")); index(end+1,:)={sprintf('BASE_%s',tagc),dB}; %#ok<AGROW>
    for a=1:size(attacks,1)
      for b=1:size(bins,1)
        tag=sprintf('%s_%s_bin%d_%0.1f-%0.1f', attacks{a,2},tagc,b,bins(b,1),bins(b,2));
        try
          d=run_scn(ctrl,"Close",attacks{a,1},bins(b,1),bins(b,2),nRuns,baseSeed,base_csv,logf,tag);
          index(end+1,:)={tag,d}; %#ok<AGROW>
          prune_csv(d);   % 裁 per-run 大 csv（honest 汇总只读 meta）
          plog(logf,sprintf('[OK ] %-26s -> %s (csv pruned)', tag, d));
        catch ME, plog(logf,sprintf('[FAIL] %-26s : %s', tag, ME.message)); end
      end
    end
  end
catch ME
  plog(logf,sprintf('!!!! FATAL: %s', ME.message));
end
% 恢复原权重（无论成功失败都执行）
if exist(bak,'file'), copyfile(bak, live, 'f'); delete(bak); plog(logf,'restored W_best_ttc.mat from backup'); end
% 写索引（同时写 _n30 供 honest 汇总脚本读）
if ~isempty(index)
    T=cell2table(index,'VariableNames',{'tag','dir'});
    writetable(T, fullfile(out_root,'adpeval_noisy_0626_index.csv'));
    writetable(T, fullfile(out_root,'adpeval_noisy_0626_index_n30.csv'));
end
plog(logf,'======== ADP-NOISY-EVAL DONE ========');
fid=fopen(fullfile(out_root,'adpeval_noisy_0626_DONE.flag'),'w'); fprintf(fid,'done'); fclose(fid);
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
  assignin('base','ATTACK_SIGN_OVERRIDE',[]); assignin('base','L_OVERRIDE',[]); assignin('base','ETC_THETA_OVERRIDE',[]);
  assignin('base','ADP_NOISY_OVERRIDE',[]);  % 评估走 Test 加载、绝不触发训练分支
  plog(logf, sprintf('  -> %-26s (ctrl=%s sens=%s atk=%s bin=[%.1f,%.1f] n=%d)', tag, ctrl, sens, atk, lo, hi, nRuns));
  d = run_main_to_output(nRuns, baseSeed, 0, true);
end

function prune_csv(d)
  f = dir(fullfile(d,'*.csv'));   % 仅删 d 下 1.csv..k.csv（非递归，summary/ 与 *_meta.json 不受影响）
  for i=1:numel(f), try, delete(fullfile(d,f(i).name)); catch, end, end
end

function plog(logf, msg)
  fid=fopen(logf,'a'); if fid>0, fprintf(fid,'%s\n',msg); fclose(fid); end
  fprintf('%s\n', msg);
end
