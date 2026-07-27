T_TTC = read_metrics_summary('output\log_20260228_105649_TTC_PI_0.35_Cyber_Attack_Close_Trans_Static\summary\metrics_summary.csv');
T_ETC = read_metrics_summary('output\log_20260228_110020_Static_ETC_PI_0.30_Cyber_Attack_Close_Trans_Static\summary\metrics_summary.csv');
T_ADP = read_metrics_summary('output\log_20260228_212530_Static_ETC_ADP_0.35_Cyber_Attack_Close_Trans_Static\summary\metrics_summary.csv');

% 对齐 seed
[AB, ia, ib] = innerjoin(T_ETC(:,{'seed','converged'}), T_TTC(:,{'seed','converged'}), 'Keys','seed');
p_conv_ETC_vs_TTC = mcnemar_exact(AB.converged_A, AB.converged_B);

o1 = paired_wilcoxon(T_ETC, T_TTC, 'N_trig', false);
o2 = paired_wilcoxon(T_ETC, T_TTC, 'Ieff_all_bits', false);
o3 = paired_wilcoxon(T_ETC, T_TTC, 'cost_tot_all', true);  % 只在双方都收敛
o4 = paired_wilcoxon(T_ETC, T_TTC, 'Rloss_all', true);     % 只在双方都收敛


function T = read_metrics_summary(csv_file)
    T = readtable(csv_file);

    % 你这个 MEAN 行特征：seed 为 NaN 或 csv_path 为 'MEAN'
    if any(strcmpi(T.csv_path, 'MEAN'))
        T = T(~strcmpi(T.csv_path, 'MEAN'), :);
    end
    if any(isnan(T.seed))
        T = T(~isnan(T.seed), :);
    end
end

function p = mcnemar_exact(convA, convB)
% convA/convB: 0/1 向量，已按 seed 对齐
    n10 = sum(convA==1 & convB==0);
    n01 = sum(convA==0 & convB==1);
    n = n10 + n01;
    if n == 0
        p = 1; return; % 完全一致
    end
    % exact two-sided p-value under Binomial(n, 0.5)
    k = min(n10, n01);
    p = 2 * binocdf(k, n, 0.5);
    p = min(p, 1);
end

function out = paired_wilcoxon(A, B, metric, only_converged)
% A/B: table，必须都有 seed
% metric: 例如 'cost_tot_all'
% only_converged: true/false

    [C, ia, ib] = innerjoin(A, B, 'Keys', 'seed', ...
        'LeftVariables', [{'seed','converged'}, metric], ...
        'RightVariables',[{'converged'}, metric]);

    xa = C{:, [metric '_A']};  % innerjoin 会自动加 _A/_B 后缀
    xb = C{:, [metric '_B']};
    ca = C.converged_A;
    cb = C.converged_B;

    if only_converged
        keep = (ca==1 & cb==1);
        xa = xa(keep); xb = xb(keep);
    end

    if isempty(xa)
        out.p = NaN; out.medDiff = NaN; out.n = 0; return;
    end

    % Wilcoxon signed-rank（配对非参数）
    out.p = signrank(xa, xb);            % H0: median(xa-xb)=0
    out.medDiff = median(xa - xb);       % 效应量：中位数差
    out.n = numel(xa);
end