function run_rebatch_0624(nRuns, baseSeed)
% 0624 大修：观测器时序 Option A 修复后，全量重跑 A1/A2 + attack-free 基线。
% 关键点：
%   - A2 的 ETC+P+Luenberger(Open) 是本次新增配置(#3-C1 / 任务#2)，排最前最先出。
%   - 沿用可信的 run_main_to_output 管线，保留每场景 metrics_summary.csv + 全部 run CSV。
%   - 每场景显式设 DBSTOP_ON_ERROR_OVERRIDE=0，避免报错让无人值守批卡进调试模式。
%   - 每步 try/catch + 进度写日志，单场景失败不拖垮整批。
%   - 控制器 "PI" 即手稿里的 P 控制器(代码层命名沿用 PI)；Open=观测器开,Close=直接量测。

if nargin < 1 || isempty(nRuns),   nRuns   = 30;   end
if nargin < 2 || isempty(baseSeed),baseSeed = 2025; end

root = setup_project_paths();

out_root = fullfile(root,'output');
if ~exist(out_root,'dir'), mkdir(out_root); end
logf = fullfile(out_root, 'rebatch_0624_progress.log');

try
run_rebatch_body(nRuns, baseSeed, out_root, logf);
catch ME
    plog(logf, sprintf('!!!! FATAL: %s', ME.message));
    for s = 1:numel(ME.stack)
        plog(logf, sprintf('    at %s line %d', ME.stack(s).name, ME.stack(s).line));
    end
    fid = fopen(fullfile(out_root,'rebatch_0624_FAIL.flag'),'w'); fprintf(fid,'%s', ME.message); fclose(fid);
end
end

% ============================================================
function run_rebatch_body(nRuns, baseSeed, out_root, logf)
plog(logf, sprintf('================ REBATCH 0624 START  nRuns=%d baseSeed=%d ================', nRuns, baseSeed));
plog(logf, sprintf('Main=%s', which('Main')));
plog(logf, sprintf('Sim =%s', which('Simulate_fix_step')));

bins = [0 .1; .1 .2; .2 .3; .3 .4; .4 .5; .5 .6];

% (controller, sensor, 短标签)  —— 顺序即优先级：观测器配置最前
pairs = {
  "Static_ETC", "Open",  'ETC_P_Luenberger';
  "Static_ETC", "Close", 'ETC_P';
  "TTC",        "Close", 'TTC_P';
};

% ---- 1) 各 (controller,sensor) 的 attack-free 基线(1 run)，作韧性 baseline ----
base_csv = strings(size(pairs,1),1);
index = {};  % {tag, dir}
for p = 1:size(pairs,1)
    tag = sprintf('BASE_%s', pairs{p,3});
    try
        d = run_scenario(pairs{p,1}, pairs{p,2}, "None", 0, 0, 1, baseSeed, "", logf, tag);
        base_csv(p) = string(fullfile(d, "1.csv"));
        index(end+1,:) = {tag, d}; %#ok<AGROW>
        plog(logf, sprintf('[BASE OK] %-16s -> %s', tag, d));
    catch ME
        plog(logf, sprintf('[BASE FAIL] %-16s : %s', tag, ME.message));
    end
end

% ---- 2) 攻击场景：A2(Cyber) 先于 A1(Info)，每个 attack 内观测器配置最前 ----
attacks = { "Cyber_Attack", 'A2'; "Information_Loss", 'A1' };

for a = 1:size(attacks,1)
    atk = attacks{a,1}; atag = attacks{a,2};
    for p = 1:size(pairs,1)
        % A2 下 TTC+P 与 ETC+P 是 #0 重跑；A2 下 ETC+P+Luenberger 是 #2 新增
        for b = 1:size(bins,1)
            tag = sprintf('%s_%s_bin%d_%0.1f-%0.1f', atag, pairs{p,3}, b, bins(b,1), bins(b,2));
            try
                d = run_scenario(pairs{p,1}, pairs{p,2}, atk, bins(b,1), bins(b,2), ...
                                 nRuns, baseSeed, base_csv(p), logf, tag);
                index(end+1,:) = {tag, d}; %#ok<AGROW>
                plog(logf, sprintf('[OK ] %-26s -> %s', tag, d));
            catch ME
                plog(logf, sprintf('[FAIL] %-26s : %s', tag, ME.message));
            end
        end
    end
end

% ---- 写场景索引 ----
try
    idx_tbl = cell2table(index, 'VariableNames', {'tag','dir'});
    writetable(idx_tbl, fullfile(out_root, 'rebatch_0624_index.csv'));
catch
end
plog(logf, '================ REBATCH 0624 DONE ================');
fid = fopen(fullfile(out_root,'rebatch_0624_DONE.flag'),'w'); fprintf(fid,'done'); fclose(fid);
end

% ============================================================
function d = run_scenario(ctrl, sens, atk, lo, hi, nRuns, baseSeed, baseline_csv, logf, tag)
    assignin('base','CONTROLLER_MODE',       ctrl);
    assignin('base','CONTROL_LAW_MODE',      "PI");
    assignin('base','RUN_MODE',              "Test");
    assignin('base','SYSTEM_TRAN_MODE',      "Trans");
    assignin('base','DEMAND_MODE',           "Static");
    assignin('base','SENSOR_OBSERVER_MODE',  sens);
    assignin('base','ATTACK_MODE_OVERRIDE',  atk);
    assignin('base','ATTACK_LOW',            double(lo));
    assignin('base','ATTACK_HIGH',           double(hi));
    assignin('base','BASELINE_CSV_OVERRIDE', baseline_csv);
    assignin('base','ENABLE_PLOTS_OVERRIDE', 0);
    assignin('base','DBSTOP_ON_ERROR_OVERRIDE', 0);   % 关键：不进调试模式
    assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE', 1);
    % 确保不带间歇 override（用默认周期攻击时序）
    assignin('base','FIXED_INFO_STEPS_OVERRIDE', []);
    assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE', []);
    plog(logf, sprintf('  -> running %-26s (ctrl=%s sens=%s atk=%s bin=[%.1f,%.1f] n=%d)', ...
        tag, ctrl, sens, atk, lo, hi, nRuns));
    d = run_main_to_output(nRuns, baseSeed, 0, true);
end

% ============================================================
function plog(logf, msg)
    fid = fopen(logf, 'a');
    if fid > 0
        fprintf(fid, '%s\n', msg);   % datestr 不可在某些场景用；时间靠文件 mtime
        fclose(fid);
    end
    fprintf('%s\n', msg);
end
