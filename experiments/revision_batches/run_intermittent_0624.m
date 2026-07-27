function run_intermittent_0624(nRuns, baseSeed)
% #1 / #4-C8(间歇)：在固定强度 0.3 下，比较攻击的"时间结构"对性能的影响。
%   - 'intermittent' 稀疏脉冲（3 个间隔很远的小爆发，共 9 个攻击窗）
%   - 'burst'        单段持续爆发（[600,1500]s 连续 16 个攻击窗）
%   （'sustained' 全程周期攻击=主批默认时序，已在 run_rebatch_0624 里，无需重跑）
% 配置：ETC+P+Luenberger(Open) 与 TTC+P(Close) —— 最佳保护 vs 基线，对比最清晰。
% ETC/TTC 采样步长均为 60，故攻击窗起点取 60s 的整数倍（步=秒+1）。

if nargin < 1 || isempty(nRuns),    nRuns    = 30;   end
if nargin < 2 || isempty(baseSeed), baseSeed = 2025; end

root = setup_project_paths();

out_root = fullfile(root,'output');
logf = fullfile(out_root, 'intermittent_0624_progress.log');

try
    body(nRuns, baseSeed, out_root, logf);
catch ME
    ilog(logf, sprintf('!!!! FATAL: %s', ME.message));
    fid=fopen(fullfile(out_root,'intermittent_0624_FAIL.flag'),'w'); fprintf(fid,'%s',ME.message); fclose(fid);
end
end

% ============================================================
function body(nRuns, baseSeed, out_root, logf)
ilog(logf, sprintf('======== INTERMITTENT 0624 START nRuns=%d ========', nRuns));

% 攻击窗起点（步）。秒为 60 整数倍 -> 步 = 秒 + 1（dt=1），均为采样/窗口起点。
patterns = {
  'intermittent', [301 361 421 1201 1261 1321 2041 2101 2161];
  'burst',        (601:60:1501);
};
pairs = {
  "Static_ETC", "Open",  'ETC_P_Luenberger';
  "TTC",        "Close", 'TTC_P';
};
INT = 0.3;   % 固定攻击强度 |a|=0.3 (low=high=0.3)
index = {};

% 各配置的 attack-free 基线（默认时序无所谓，attack=None）
base_csv = strings(size(pairs,1),1);
for p = 1:size(pairs,1)
    try
        d = run_one(pairs{p,1}, pairs{p,2}, "None", 0, 0, [], [], 1, baseSeed, "", logf, ...
                    sprintf('BASE_%s', pairs{p,3}));
        base_csv(p) = string(fullfile(d,"1.csv"));
        index(end+1,:) = {sprintf('BASE_%s',pairs{p,3}), d}; %#ok<AGROW>
    catch ME
        ilog(logf, sprintf('[BASE FAIL] %s : %s', pairs{p,3}, ME.message));
    end
end

attacks = { "Cyber_Attack",'A2'; "Information_Loss",'A1' };
for a = 1:size(attacks,1)
  atk = attacks{a,1}; atag = attacks{a,2};
  for q = 1:size(patterns,1)
    pat = patterns{q,1}; steps = patterns{q,2};
    if atk == "Information_Loss"
        info_steps  = steps; cyber_steps = [];
    else
        info_steps  = []; cyber_steps = steps;
    end
    for p = 1:size(pairs,1)
      tag = sprintf('%s_%s_%s', atag, pairs{p,3}, pat);
      try
        d = run_one(pairs{p,1}, pairs{p,2}, atk, INT, INT, info_steps, cyber_steps, ...
                    nRuns, baseSeed, base_csv(p), logf, tag);
        index(end+1,:) = {tag, d}; %#ok<AGROW>
        ilog(logf, sprintf('[OK ] %-30s -> %s', tag, d));
      catch ME
        ilog(logf, sprintf('[FAIL] %-30s : %s', tag, ME.message));
      end
    end
  end
end

try
    writetable(cell2table(index,'VariableNames',{'tag','dir'}), ...
        fullfile(out_root,'intermittent_0624_index.csv'));
catch
end
ilog(logf, '======== INTERMITTENT 0624 DONE ========');
fid=fopen(fullfile(out_root,'intermittent_0624_DONE.flag'),'w'); fprintf(fid,'done'); fclose(fid);
end

% ============================================================
function d = run_one(ctrl, sens, atk, lo, hi, info_steps, cyber_steps, nRuns, baseSeed, baseline_csv, logf, tag)
    assignin('base','CONTROLLER_MODE',ctrl);
    assignin('base','CONTROL_LAW_MODE',"PI");
    assignin('base','RUN_MODE',"Test");
    assignin('base','SYSTEM_TRAN_MODE',"Trans");
    assignin('base','DEMAND_MODE',"Static");
    assignin('base','SENSOR_OBSERVER_MODE',sens);
    assignin('base','ATTACK_MODE_OVERRIDE',atk);
    assignin('base','ATTACK_LOW',double(lo));
    assignin('base','ATTACK_HIGH',double(hi));
    assignin('base','BASELINE_CSV_OVERRIDE',baseline_csv);
    assignin('base','ENABLE_PLOTS_OVERRIDE',0);
    assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0);
    assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
    assignin('base','FIXED_INFO_STEPS_OVERRIDE', info_steps);
    assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE', cyber_steps);
    ilog(logf, sprintf('  -> %-30s (ctrl=%s sens=%s atk=%s n=%d)', tag, ctrl, sens, atk, nRuns));
    d = run_main_to_output(nRuns, baseSeed, 0, true);
end

% ============================================================
function ilog(logf, msg)
    fid = fopen(logf,'a'); if fid>0, fprintf(fid,'%s\n',msg); fclose(fid); end
    fprintf('%s\n', msg);
end
