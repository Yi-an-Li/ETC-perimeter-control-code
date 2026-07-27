function run_adv100_0624(nRuns, baseSeed)
% 100-run 终批（对抗最坏批，#4-C17，ATTACK_SIGN_OVERRIDE=+1）。结构与 run_adv_0624 一致。
% 每个【攻击】场景跑完即 prune_csvs(留 *_meta.json) => 磁盘几乎零增长；基线 dir 不 prune。
% 沿用同名 index 文件 adv_0624_index.csv，honest_summary.ps1 自动认。
if nargin < 1 || isempty(nRuns),   nRuns   = 100;  end
if nargin < 2 || isempty(baseSeed),baseSeed = 2025; end
root = setup_project_paths();
out_root = fullfile(root,'output'); if ~exist(out_root,'dir'), mkdir(out_root); end
logf = fullfile(out_root, 'adv100_0624_progress.log');
try
    body(nRuns, baseSeed, out_root, logf);
catch ME
    plog(logf, sprintf('!!!! FATAL: %s', ME.message));
    fid=fopen(fullfile(out_root,'adv100_0624_FAIL.flag'),'w'); fprintf(fid,'%s',ME.message); fclose(fid);
end
end

function body(nRuns, baseSeed, out_root, logf)
plog(logf, sprintf('======== ADV100 START (sign=+1 worst-case) nRuns=%d ========', nRuns));
bins = [0 .1; .1 .2; .2 .3; .3 .4; .4 .5; .5 .6];
pairs = { "Static_ETC","Open",'ETC_P_Luenberger';
          "Static_ETC","Close",'ETC_P';
          "TTC","Close",'TTC_P'; };
base_csv = strings(size(pairs,1),1); index = {};
for p = 1:size(pairs,1)
    try
        d = run_scn(pairs{p,1}, pairs{p,2}, "None", 0,0, 1, baseSeed, "", [], logf, sprintf('BASE_%s',pairs{p,3}));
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
        d = run_scn(pairs{p,1}, pairs{p,2}, atk, bins(b,1), bins(b,2), nRuns, baseSeed, base_csv(p), 1, logf, tag);
        index(end+1,:) = {tag, d}; %#ok<AGROW>
        prune_csvs(d);
        plog(logf, sprintf('[OK ] %-26s -> %s', tag, d));
      catch ME, plog(logf, sprintf('[FAIL] %-26s : %s', tag, ME.message)); end
    end
  end
end
try, writetable(cell2table(index,'VariableNames',{'tag','dir'}), fullfile(out_root,'adv_0624_index.csv')); catch, end
plog(logf, '======== ADV100 DONE ========');
fid=fopen(fullfile(out_root,'adv100_0624_DONE.flag'),'w'); fprintf(fid,'done'); fclose(fid);
end

function d = run_scn(ctrl, sens, atk, lo, hi, nRuns, baseSeed, baseline_csv, sgn, logf, tag)
    assignin('base','CONTROLLER_MODE',ctrl);  assignin('base','CONTROL_LAW_MODE',"PI");
    assignin('base','RUN_MODE',"Test"); assignin('base','SYSTEM_TRAN_MODE',"Trans");
    assignin('base','DEMAND_MODE',"Static"); assignin('base','SENSOR_OBSERVER_MODE',sens);
    assignin('base','ATTACK_MODE_OVERRIDE',atk);
    assignin('base','ATTACK_LOW',double(lo)); assignin('base','ATTACK_HIGH',double(hi));
    assignin('base','BASELINE_CSV_OVERRIDE',baseline_csv);
    assignin('base','ENABLE_PLOTS_OVERRIDE',0); assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0);
    assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
    assignin('base','FIXED_INFO_STEPS_OVERRIDE',[]); assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE',[]);
    if isempty(sgn), assignin('base','ATTACK_SIGN_OVERRIDE',[]); else, assignin('base','ATTACK_SIGN_OVERRIDE',sgn); end
    plog(logf, sprintf('  -> %-26s (ctrl=%s sens=%s atk=%s bin=[%.1f,%.1f] sign=%s n=%d)', ...
        tag, ctrl, sens, atk, lo, hi, mat2str(sgn), nRuns));
    d = run_main_to_output(nRuns, baseSeed, 0, true);
end

function prune_csvs(d)
    f = dir(fullfile(d,'*.csv'));
    for i=1:numel(f)
        if ~isempty(regexp(f(i).name,'^\d+\.csv$','once')), delete(fullfile(f(i).folder,f(i).name)); end
    end
end

function plog(logf, msg)
    fid = fopen(logf,'a'); if fid>0, fprintf(fid,'%s\n',msg); fclose(fid); end
    fprintf('%s\n', msg);
end
