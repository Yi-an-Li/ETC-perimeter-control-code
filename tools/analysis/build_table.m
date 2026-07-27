clc;
clear all;
close all;
dbstop if error

% etc_open_dir  = { ...
%   fullfile(pwd,'output','log_20260220_034355_Static_ETC_0.10_Information_Loss_Open_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_035617_Static_ETC_0.20_Information_Loss_Open_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_040834_Static_ETC_0.30_Information_Loss_Open_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_042049_Static_ETC_0.40_Information_Loss_Open_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_043257_Static_ETC_0.50_Information_Loss_Open_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_044502_Static_ETC_0.60_Information_Loss_Open_Trans_Static') ...
% };
% 
% etc_close_dir  = { ...
%   fullfile(pwd,'output','log_20260220_045705_Static_ETC_0.10_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_050723_Static_ETC_0.20_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_051727_Static_ETC_0.30_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_052729_Static_ETC_0.40_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_053735_Static_ETC_0.50_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_054733_Static_ETC_0.60_Information_Loss_Close_Trans_Static') ...
% };
% 
% ttc_close_dir  = { ...
%   fullfile(pwd,'output','log_20260220_115125_TTC_0.10_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_120110_TTC_0.20_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_121118_TTC_0.30_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_122121_TTC_0.40_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_123124_TTC_0.50_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260220_124127_TTC_0.60_Information_Loss_Close_Trans_Static') ...
% };

% ttc_close_dir  = { ...
%   fullfile(pwd,'output','log_20260228_004416_Static_ETC_ADP_0.10_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260228_004513_Static_ETC_ADP_0.20_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260228_004611_Static_ETC_ADP_0.30_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260228_004709_Static_ETC_ADP_0.40_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260228_004808_Static_ETC_ADP_0.50_Information_Loss_Close_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260228_004915_Static_ETC_ADP_0.60_Information_Loss_Close_Trans_Static') ...
% };
% 
% etc_close_dir  = { ...
%   fullfile(pwd,'output','log_20260228_005030_Static_ETC_ADP_0.10_Information_Loss_Open_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260228_005156_Static_ETC_ADP_0.20_Information_Loss_Open_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260228_005311_Static_ETC_ADP_0.30_Information_Loss_Open_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260228_005426_Static_ETC_ADP_0.40_Information_Loss_Open_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260228_005544_Static_ETC_ADP_0.50_Information_Loss_Open_Trans_Static'), ...
%   fullfile(pwd,'output','log_20260228_005658_Static_ETC_ADP_0.60_Information_Loss_Open_Trans_Static') ...
% };

ttc_close_dir  = { ...
  fullfile(pwd,'output','log_20260228_024055_Static_ETC_ADP_0.10_Cyber_Attack_Close_Trans_Static'), ...
  fullfile(pwd,'output','log_20260228_025107_Static_ETC_ADP_0.20_Cyber_Attack_Close_Trans_Static'), ...
  fullfile(pwd,'output','log_20260228_031208_Static_ETC_ADP_0.30_Cyber_Attack_Close_Trans_Static'), ...
  fullfile(pwd,'output','log_20260228_033317_Static_ETC_ADP_0.40_Cyber_Attack_Close_Trans_Static'), ...
  fullfile(pwd,'output','log_20260228_034904_Static_ETC_ADP_0.50_Cyber_Attack_Close_Trans_Static'), ...
  fullfile(pwd,'output','log_20260228_040351_Static_ETC_ADP_0.60_Cyber_Attack_Close_Trans_Static') ...
};

dirMap = struct();
dirMap.("TTC_Close") = ttc_close_dir;
% dirMap.("ETC_Close") = etc_close_dir;
% dirMap.("ETC_Open")  = etc_open_dir;

T = build_table_from_dirlists(dirMap, 'BinSize', 0.1, 'SaveCSV', fullfile(pwd,'output','paper_table.csv'));
disp(T);

function T = build_table_from_dirlists(dirMap, varargin)
%BUILD_TABLE_FROM_DIRLISTS  从“指定目录列表”汇总成论文表格
%
% 用法：
%   dirMap = struct();
%   dirMap.("TTC-Close") = ttc_close_dir;
%   dirMap.("ETC-Close") = etc_close_dir;
%   dirMap.("ETC-Open")  = etc_open_dir;
%   T = build_table_from_dirlists(dirMap, 'BinSize', 0.1, 'SaveCSV', 'all.csv');
%
% 输入：
%   dirMap: struct，字段名=场景名（如 "ETC-Close"），值=cellstr 目录列表（每个目录对应一个强度点/区间）
%
% 可选参数：
%   'BinSize' : 默认 0.1，用于从 high 回推 low（当 meta 没写 attack_low 时）
%   'SaveCSV' : 默认 ""，若给路径则输出总表 csv
%
% 输出：
%   T: table，列：
%      scenario, attack_range, converged, N_trig, N_eff, cost_tot_all,
%      info_str, Ieff_all_bits, Iwaste_all_bits, Rloss_all, scenario_dir

    p = inputParser;
    p.addParameter('BinSize', 0.1, @(x)isnumeric(x)&&isscalar(x)&&x>0);
    p.addParameter('SaveCSV', "", @(s)isstring(s)||ischar(s));
    p.parse(varargin{:});
    binSize = double(p.Results.BinSize);
    saveCSV = string(p.Results.SaveCSV);

    scenNames = string(fieldnames(dirMap));
    if isempty(scenNames)
        error('dirMap 为空：请传入 struct("ETC-Close", {..}, "ETC-Open",{..}) 这种格式');
    end

    out = struct('scenario',{},'attack_low',{},'attack_high',{},'attack_range',{}, ...
                 'converged',{},'N_trig',{},'N_eff',{},'cost_tot_all',{}, ...
                 'Ieff_all_bits',{},'Iwaste_all_bits',{},'info_str',{}, ...
                 'Rloss_all',{},'scenario_dir',{});

    for s = 1:numel(scenNames)
        scen = scenNames(s);
        dirs = dirMap.(scen);
        if isstring(dirs), dirs = cellstr(dirs); end
        if ~iscell(dirs), error('dirMap.%s 必须是 cell array of char/string', scen); end

        for i = 1:numel(dirs)
            scenario_dir = string(dirs{i});

            % --- metrics_summary.csv ---
            metrics_path = fullfile(scenario_dir, 'summary', 'metrics_summary.csv');
            if ~isfile(metrics_path)
                warning('[SKIP] 缺少 metrics_summary.csv: %s', metrics_path);
                continue;
            end
            M = readtable(metrics_path);

            mean_idx = findMeanRow(M);
            mrow = M(mean_idx, :);

            % --- meta（可选）---
            meta = struct();
            meta_file = fullfile(scenario_dir, '1_meta.json');
            if isfile(meta_file)
                meta = jsondecode(fileread(meta_file));
            else
                % 兜底：找任意 *_meta.json
                cands = dir(fullfile(scenario_dir, '*_meta.json'));
                if ~isempty(cands)
                    meta = jsondecode(fileread(fullfile(cands(1).folder, cands(1).name)));
                end
            end

            % --- 攻击区间 low/high ---
            [low, high] = getAttackRange(meta, scenario_dir, binSize);

            % --- 指标字段 ---
            converged = pickField(mrow, 'converged');
            N_trig    = pickField(mrow, 'N_trig');
            N_eff     = pickField(mrow, 'N_eff');
            cost      = pickField(mrow, 'cost_tot_all');
            Ieff      = pickField(mrow, 'Ieff_all_bits');
            Iwaste    = pickField(mrow, 'Iwaste_all_bits');
            Rloss     = pickField(mrow, 'Rloss_all');

            info_str = "Ieff=" + prettyNum(Ieff) + ", Iwaste=" + prettyNum(Iwaste);

            out(end+1).scenario       = scen; %#ok<AGROW>
            out(end).attack_low       = low;
            out(end).attack_high      = high;
            out(end).attack_range     = sprintf('%.1f-%.1f', low, high);

            out(end).converged        = converged;
            out(end).N_trig           = N_trig;
            out(end).N_eff            = N_eff;
            out(end).cost_tot_all     = cost;
            out(end).Ieff_all_bits    = Ieff;
            out(end).Iwaste_all_bits  = Iwaste;
            out(end).info_str         = info_str;
            out(end).Rloss_all        = Rloss;
            out(end).scenario_dir     = scenario_dir;
        end
    end

    T = struct2table(out);

    % --- 排序：先按场景顺序分块，再按 attack_low ---
    if ~isempty(T)
        scen_str = string(T.scenario);
    
        % 你希望的场景块顺序
        desired = ["TTC_Close","ETC_Close","ETC_Open"];   % <- 用你现在实际的名字
        % 如果你在输出时做了 "_"->"-" 展示，那这里写 "TTC-Close" 也行，保持一致即可
    
        [tf, loc] = ismember(scen_str, desired);
        scen_order = loc;
        scen_order(~tf) = numel(desired) + 1;  % 不在 desired 的排最后
    
        % 关键：先 scen_order，再 attack_low
        [~, idx] = sortrows([scen_order(:), T.attack_low(:)]);
        T = T(idx,:);
    end



    % --- 仅展示论文需要的列（你也可自行改） ---
    T = movevars(T, {'scenario','attack_range','converged','N_trig','N_eff','cost_tot_all','info_str','Rloss_all'}, 'Before', 1);

    if strlength(saveCSV) > 0
        writetable(T, saveCSV);
        fprintf('[OK] 总表已保存：%s\n', saveCSV);
    end
end

% ========== helpers ==========

function idx = findMeanRow(M)
    idx = [];
    if any(strcmpi(M.Properties.VariableNames, 'csv_path'))
        idx = find(strcmp(string(M.csv_path), "MEAN"), 1, 'first');
    end
    if isempty(idx) && any(strcmpi(M.Properties.VariableNames, 'run'))
        idx = find(M.run == 0, 1, 'first');
    end
    if isempty(idx)
        idx = height(M); % 兜底
    end
end

function v = pickField(row, fieldname)
    if any(strcmpi(row.Properties.VariableNames, fieldname))
        v = row.(fieldname);
        v = double(v(1));
    else
        v = NaN;
    end
end

function s = prettyNum(x)
    if isnan(x), s = "NaN"; return; end
    if abs(x - round(x)) < 1e-9
        s = string(round(x));
    elseif abs(x) >= 1e6
        s = string(sprintf('%.5g', x)); % 大数用科学计数友好
    else
        s = string(sprintf('%.1f', x));
    end
end

function [low, high] = getAttackRange(meta, scenario_dir, binSize)
    low = NaN; high = NaN;

    % 1) 优先 meta.attack_low/high（强烈建议你 Main 里写进 meta）
    if isfield(meta,'attack_low') && isfield(meta,'attack_high')
        low  = double(meta.attack_low);
        high = double(meta.attack_high);
        return;
    end

    % 2) 次优：meta.ATTACK_INTENSITY 当作 high
    if isfield(meta,'ATTACK_INTENSITY')
        high = double(meta.ATTACK_INTENSITY);
        low  = max(0, high - binSize);
        return;
    end

    % 3) 兜底：从目录名解析（例如 ..._0.10_Information_Loss_...）
    name = string(scenario_dir);
    % 常见：_0.10_Information 或 _0.10_Cyber 或 _0.10_Both
    tok = regexp(name, '_(\d+\.\d+)_Information', 'tokens', 'once');
    if isempty(tok)
        tok = regexp(name, '_(\d+\.\d+)_Cyber', 'tokens', 'once');
    end
    if isempty(tok)
        tok = regexp(name, '_(\d+\.\d+)_Both', 'tokens', 'once');
    end
    % 还不行：取目录名里“最后一个小数”
    if isempty(tok)
        allTok = regexp(name, '(\d+\.\d+)', 'tokens');
        if ~isempty(allTok)
            tok = allTok{end};
        end
    end

    if ~isempty(tok)
        high = str2double(tok{1});
        low  = max(0, high - binSize);
    end
end

