function dig_a1_monotone_0624()
% 诊断：A1 下 ETC+Luenberger 的 cost/Rloss 为何随强度下降。
% 只读 metrics_summary.csv(每run cost/Rloss/conv) + k_meta.json(attack_strength=强度*因子)。
% 输出每 bin：n、mean±std、SEM；并按 attack_factor 符号拆 cost（验证"过报→排空更快→cost更低"假设）。
root = setup_project_paths();
IDX = readtable(fullfile(root,'output','rebatch_0624_index.csv'), ...
    'TextType','string','Delimiter',',','VariableNamingRule','preserve');
tg = string(IDX{:,1}); dr = string(IDX{:,2});

cfgs = ["A1_ETC_P_Luenberger","A1_ETC_P","A1_TTC_P"];
for c = 1:numel(cfgs)
    fprintf('\n==================== %s ====================\n', cfgs(c));
    fprintf('%4s | %3s | %18s %8s | %18s %8s | %10s | cost(a<0) cost(a>=0)\n', ...
        'bin','n','mean_cost(SEM)','std','mean_Rloss(SEM)','std','mean|a|');
    for b = 1:6
        sel = find(startsWith(tg, sprintf('%s_bin%d_',cfgs(c),b)));
        if isempty(sel), continue; end
        d = dr(sel(1));
        ms = fullfile(d,'summary','metrics_summary.csv');
        T = readtable(ms);
        T = T(T.run>=1, :);                 % 去掉 MEAN 行
        n = height(T);
        cost = T.cost_tot_all; Rl = T.Rloss_all; conv = T.converged;

        % 每 run 的 attack_strength（=ATTACK_INTENSITY*ATTACK_FACTOR）从 meta 读
        a = nan(n,1);
        for k = 1:n
            mj = fullfile(d, sprintf('%d_meta.json',k));
            if isfile(mj)
                try, m=jsondecode(fileread(mj));
                    if isfield(m,'attack_strength_col'), a(k)=double(m.attack_strength_col); end
                catch, end
            end
        end

        sem = @(x) std(x,'omitnan')/sqrt(sum(~isnan(x)));
        cNeg = mean(cost(a<0),'omitnan');     % 过报(gain>1)
        cPos = mean(cost(a>=0),'omitnan');    % 欠报(gain<1)
        fprintf('%4d | %3d | %10.0f(%5.0f) %8.0f | %10.0f(%5.0f) %8.0f | %10.4f | %8.0f %8.0f  [conv=%.2f]\n', ...
            b, n, mean(cost,'omitnan'), sem(cost), std(cost,'omitnan'), ...
            mean(Rl,'omitnan'), sem(Rl), std(Rl,'omitnan'), ...
            mean(abs(a),'omitnan'), cNeg, cPos, mean(conv,'omitnan'));
    end
end
fprintf('\n[判读] 若 mean 的 bin 间差 < ~2*SEM => 噪声；若 cost(a<0) 明显 < cost(a>=0) => 过报加速排空假设成立。\n');
end
