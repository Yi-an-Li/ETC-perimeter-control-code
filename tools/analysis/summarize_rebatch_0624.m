function summarize_rebatch_0624(idxf, outcsv)
% 读每个场景的 summary/metrics_summary.csv 的 MEAN 行，按 (attack, config, bin) 汇总成对比表，
% 并打印关键对比。只读已算好的均值，不重算。可传 (索引csv, 输出csv)；缺省=rebatch。
root = setup_project_paths();
out  = fullfile(root,'output');
if nargin < 1 || isempty(idxf),   idxf   = fullfile(out,'rebatch_0624_index.csv'); end
if nargin < 2 || isempty(outcsv), outcsv = fullfile(out,'rebatch_0624_summary.csv'); end
if ~isfile(idxf)
    error('未找到索引 %s（批次是否已生成？）', idxf);
end
% 显式逗号分隔：dir 路径含大量反斜杠，否则 readtable 会误把 \ 当分隔符
IDX = readtable(idxf, 'TextType','string', 'Delimiter',',', ...
    'ReadVariableNames',true, 'VariableNamingRule','preserve');
tagcol = string(IDX{:,1});   % 按列位置取，稳健
dircol = string(IDX{:,2});

rows = {};
for i = 1:height(IDX)
    tag = tagcol(i); d = dircol(i);
    msum = fullfile(d, 'summary', 'metrics_summary.csv');
    if ~isfile(msum), continue; end
    T = readtable(msum);
    % MEAN 行：run==0
    mrow = T(T.run==0, :);
    if isempty(mrow), mrow = T(end,:); end

    % 解析 tag：A2_ETC_P_Luenberger_bin3_0.2-0.3 / A1_TTC_P_bin1_0.0-0.1 / BASE_ETC_P
    tg = char(tag);
    attack = ''; config = ''; binno = NaN; lo = NaN; hi = NaN;
    if startsWith(tg, 'BASE_')
        attack = 'baseline'; config = tg(6:end);
    else
        tok = regexp(tg, '^(A\d)_(.*)_bin(\d+)_([\d\.]+)-([\d\.]+)$', 'tokens', 'once');
        if ~isempty(tok)
            attack = tok{1}; config = tok{2}; binno = str2double(tok{3});
            lo = str2double(tok{4}); hi = str2double(tok{5});
        else
            attack = 'other'; config = tg;
        end
    end

    rows(end+1,:) = { string(attack), string(config), binno, lo, hi, ...
        getf(mrow,'converged'), getf(mrow,'N_trig'), getf(mrow,'N_eff'), ...
        getf(mrow,'cost_tot_all'), getf(mrow,'Ieff_all_bits'), ...
        getf(mrow,'Iwaste_all_bits'), getf(mrow,'Rloss_all'), string(d) }; %#ok<AGROW>
end

S = cell2table(rows, 'VariableNames', {'attack','config','bin','lo','hi', ...
    'converged','N_trig','N_eff','cost','Ieff','Iwaste','Rloss','dir'});
S = sortrows(S, {'attack','config','bin'});
writetable(S, outcsv);
fprintf('\n[OK] 汇总表已写：%s  (%d 场景)\n', outcsv, height(S));

% 打印关键对比：A2/A1 下三配置随 bin 的 converged / cost / Rloss
for atk = ["A2","A1"]
    fprintf('\n===== %s : converged | cost | Rloss  by bin =====\n', atk);
    sub = S(S.attack==atk, :);
    cfgs = unique(sub.config);
    for c = 1:numel(cfgs)
        cs = sortrows(sub(sub.config==cfgs(c), :), 'bin');
        fprintf('  %-18s | conv: %s\n', cfgs(c), num2str(cs.converged','%.2f '));
        fprintf('  %-18s | cost: %s\n', '', num2str(cs.cost','%.0f '));
        fprintf('  %-18s | Rlos: %s\n', '', num2str(cs.Rloss','%.0f '));
    end
end
fprintf('\n');
end

function v = getf(T, name)
    if ismember(name, T.Properties.VariableNames), v = T.(name)(1); else, v = NaN; end
end
