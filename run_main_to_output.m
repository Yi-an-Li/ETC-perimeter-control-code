function scenario_dir = run_main_to_output(n_runs, baseSeed, verbose_mode, force_disable_plots)

    if nargin < 1
        n_runs = 10;
    end
    if nargin < 2
        baseSeed = 2025;
    end
    if nargin < 3 || isempty(verbose_mode)
        verbose_mode = 0;  % 0: concise progress, 1: detailed per-run logs
    end
    if nargin < 4 || isempty(force_disable_plots)
        force_disable_plots = true;
    end
    verbose_mode = double(verbose_mode);
    show_detail = (verbose_mode >= 1);
    progress_every = 10;

    root_output = fullfile(pwd, 'output');
    if ~exist(root_output, 'dir')
        mkdir(root_output);
    end

    orig_dir = pwd;
    cleanup_cwd = onCleanup(@()cd(orig_dir)); %#ok<NASGU>
    staging_dir = fullfile(tempdir, 'etc74_runmain_stage');
    if ~exist(staging_dir, 'dir')
        mkdir(staging_dir);
    end

    % Ensure Main.m and dependent modules are resolvable even when running
    % from the temp staging directory.
    addpath(orig_dir);
    addpath(genpath(fullfile(orig_dir, 'ADP')));
    addpath(genpath(fullfile(orig_dir, 'ETC')));
    addpath(genpath(fullfile(orig_dir, 'TTC')));
    addpath(genpath(fullfile(orig_dir, 'MFD')));
    addpath(genpath(fullfile(orig_dir, 'Simulation')));
    addpath(genpath(fullfile(orig_dir, 'Plot')));
    addpath(genpath(fullfile(orig_dir, 'CyberAttack')));

    cd(staging_dir);

    % ===== 记录已有 csv/meta，避免混淆 =====
    prev_csv  = dir('log_*.csv');
    prev_meta = dir('log_*_meta.json');
    known_csv  = {prev_csv.name};
    known_meta = {prev_meta.name};

    scenario_dir = '';

    if force_disable_plots
        evalin('base', 'ENABLE_PLOTS_OVERRIDE = 0;');
        evalin('base', 'SKIP_WORKSPACE_SAVE_OVERRIDE = 1;');
        evalin('base', 'set(0, ''DefaultFigureVisible'', ''off'');');
    end

    % ===== [ADD] 指标结果容器 =====
    run_id   = (1:n_runs)';
    seed_col = zeros(n_runs,1);
    csv_col  = strings(n_runs,1);

    converged_col = nan(n_runs,1);  % 0/1
    Ntrig_col     = nan(n_runs,1);  % 触发次数（以 meta.N_trig 为准）
    Neff_col      = nan(n_runs,1);  % 有效攻击次数（meta.N_eff）
    cost_col      = nan(n_runs,1);  % 系统损失（meta.cost_tot_all）
    Ieff_col      = nan(n_runs,1);  % 有效信息量（meta.Ieff_all）
    Iwaste_col    = nan(n_runs,1);  % 浪费信息量（meta.Iwaste_all）
    Rloss_col     = nan(n_runs,1);  % 韧性损失（meta.Rloss_all）
    attack_strength_col = nan(n_runs,1);  % 实际攻击强度 = ATTACK_INTENSITY * ATTACK_FACTOR

    for k = 1:n_runs
        seed_k = baseSeed + (k - 1);
        seed_col(k) = seed_k;

        if force_disable_plots
            evalin('base', 'ENABLE_PLOTS_OVERRIDE = 0; SKIP_WORKSPACE_SAVE_OVERRIDE = 1; close all force hidden;');
        end
        cmd = sprintf('rng(%d); Main', seed_k);
        % Suppress verbose per-run console logs from Main to keep batch runs stable.
        evalc('evalin(''base'', cmd);');

        % ===== 找新 csv =====
        now_csv  = dir('log_*.csv');
        now_csv_names = {now_csv.name};
        new_csv_names = setdiff(now_csv_names, known_csv);

        if numel(new_csv_names) ~= 1
            error('预期每次只生成 1 个 log_*.csv，但实际发现 %d 个。', numel(new_csv_names));
        end
        new_csv = new_csv_names{1};
        if show_detail
            fprintf('  [NEW-CSV] %s\n', new_csv);
        end

        % ===== 找新 meta（允许有/没有） =====
        now_meta = dir('log_*_meta.json');
        now_meta_names = {now_meta.name};
        new_meta_names = setdiff(now_meta_names, known_meta);

        if numel(new_meta_names) > 1
            error('预期每次最多生成 1 个 *_meta.json，但发现 %d 个。', numel(new_meta_names));
        end

        if numel(new_meta_names) == 1
            new_meta = new_meta_names{1};
            if show_detail
                fprintf('  [NEW-META] %s\n', new_meta);
            end
        else
            new_meta = '';
            if show_detail
                fprintf('  [NEW-META] (none)\n');
            end
        end

        % ===== 第一次 run：确定场景目录 =====
        [~, baseName, ext] = fileparts(new_csv);
        if k == 1
            scenario_dir_name = baseName;   % 用第一次 log 名做目录名
            scenario_dir = fullfile(root_output, scenario_dir_name);
            if ~exist(scenario_dir, 'dir')
                mkdir(scenario_dir);
            end
            fprintf('  [DIR ] 创建场景目录：%s\n', scenario_dir);
        end

        % ===== 移动 csv 到场景目录并改名 k.csv =====
        src_csv = fullfile(pwd, new_csv);
        dst_csv = fullfile(scenario_dir, sprintf('%d%s', k, ext));
        movefile(src_csv, dst_csv);
        csv_col(k) = string(dst_csv);
        fprintf('  [MOVE] %s  →  %s\n', new_csv, dst_csv);

        % ===== [ADD] 读取当次 meta 提取指标 =====
        if ~isempty(new_meta) && isfile(fullfile(pwd, new_meta))
            meta_txt = fileread(fullfile(pwd, new_meta));
            m = jsondecode(meta_txt);

            % --- [ADD] 读取实际攻击强度（来自 meta）
            if isfield(m, 'attack_strength_col')
                attack_strength_col(k) = double(m.attack_strength_col);
            else
                attack_strength_col(k) = NaN;
            end


            % --- 收敛（你在 Main 里加的 0/1 字段；这里做字段名兼容）
            if isfield(m,'converged_flag')
                converged_col(k) = double(m.converged_flag);
            elseif isfield(m,'converged')
                converged_col(k) = double(m.converged);
            elseif isfield(m,'is_converged')
                converged_col(k) = double(m.is_converged);
            end

            % --- 触发/有效攻击
            if isfield(m,'N_trig') && ~isempty(m.N_trig), Ntrig_col(k) = double(m.N_trig); end
            if isfield(m,'N_eff')  && ~isempty(m.N_eff),  Neff_col(k)  = double(m.N_eff);  end

            % --- 系统损失
            if isfield(m,'cost_tot_all') && ~isempty(m.cost_tot_all), cost_col(k) = double(m.cost_tot_all); end

            % --- 信息量
            if isfield(m,'Ieff_all')   && ~isempty(m.Ieff_all),   Ieff_col(k)   = double(m.Ieff_all);   end
            if isfield(m,'Iwaste_all') && ~isempty(m.Iwaste_all), Iwaste_col(k) = double(m.Iwaste_all); end

            % --- 韧性损失
            if isfield(m,'Rloss_all')  && ~isempty(m.Rloss_all),  Rloss_col(k) = double(m.Rloss_all); end

            % ===== [MOD] 每次 run 都保留 meta：保存为 k_meta.json =====
            dst_meta_k = fullfile(scenario_dir, sprintf('%d_meta.json', k));
            movefile(fullfile(pwd, new_meta), dst_meta_k);
            fprintf('  [MOVE] %s  →  %s\n', new_meta, dst_meta_k);
        else
            warning('Run %d 未生成 meta，指标将为 NaN（除 csv 路径外）。', k);
        end

        fprintf('\n===== Run %d / %d | rng seed = %d =====\n', k, n_runs, seed_k);

        % ===== 更新“已知列表”（用当前目录现状刷新，避免移动/删除影响下一次 setdiff）=====
        known_csv  = {dir('log_*.csv').name};
        known_meta = {dir('log_*_meta.json').name};
    end

    % ===== [ADD] cap 未收敛的 loss：
    % 若 attack_strength > 0.3 且发散：用 1.5 * REF_LOSS
    % 否则（发散但强度不大）：用 1.5 * max(本批收敛loss)
    alpha = 1.2;
    
    % ===== 你需要填写：参考损失（你“给我的损失”）=====
    REF_COST_LOSS  = 21567.78;  % <<< 改成你的参考系统损失（cost_tot_all）
    REF_RLOSS_LOSS = 4300.22;   % <<< 改成你的参考韧性损失（Rloss_all）
    
    conv = (converged_col == 1);

    % ===================== [ADD] 收敛但损失过大：也按 1.5*REF 记 =====================
    idx_conv_cost_bad  = conv & ~isnan(cost_col)  & (cost_col  > REF_COST_LOSS);
    idx_conv_Rloss_bad = conv & ~isnan(Rloss_col) & (Rloss_col > REF_RLOSS_LOSS);
    
    cost_col(idx_conv_cost_bad)   = alpha * REF_COST_LOSS;
    Rloss_col(idx_conv_Rloss_bad) = alpha * REF_RLOSS_LOSS;
    
    % --- 本批收敛最大值 cap（兜底：若本批无收敛，则也用参考损失）
    if any(conv) && any(~isnan(cost_col(conv)))
        cap_cost_conv = alpha * max(cost_col(conv), [], 'omitnan');
    else
        cap_cost_conv = alpha * REF_COST_LOSS;
    end
    
    if any(conv) && any(~isnan(Rloss_col(conv)))
        cap_R_conv = alpha * max(Rloss_col(conv), [], 'omitnan');
    else
        cap_R_conv = alpha * REF_RLOSS_LOSS;
    end
    
    % --- 条件：强度>0.3 且发散
    idx_high_div = (~conv) & (attack_strength_col > 0.3);
    
    % --- 其他发散（含 attack_strength NaN 或 <=0.3）
    idx_other_div = (~conv) & ~idx_high_div;
    
    % --- 赋值
    cost_col(idx_high_div)  = alpha * REF_COST_LOSS;
    Rloss_col(idx_high_div) = alpha * REF_RLOSS_LOSS;
    
    cost_col(idx_other_div)  = cap_cost_conv;
    Rloss_col(idx_other_div) = cap_R_conv;
    
    fprintf('[CAP] conv-cap cost  = %.6g | conv-cap Rloss = %.6g (alpha=%.2f)\n', cap_cost_conv, cap_R_conv, alpha);
    fprintf('[CAP] high-div (atk>0.3) use cost=%.6g, Rloss=%.6g | count=%d\n', alpha*REF_COST_LOSS, alpha*REF_RLOSS_LOSS, nnz(idx_high_div));



    % ===== [ADD] 生成指标表 =====
    metrics_table = table( ...
        run_id, seed_col, csv_col, ...
        converged_col, Ntrig_col, Neff_col, ...
        cost_col, Ieff_col, Iwaste_col, Rloss_col, ...
        'VariableNames', { ...
            'run', 'seed', 'csv_path', ...
            'converged', 'N_trig', 'N_eff', ...
            'cost_tot_all', 'Ieff_all_bits', 'Iwaste_all_bits', 'Rloss_all' ...
        } ...
    );

    % ===== [ADD] 均值（converged 的均值=收敛比例）=====
    mean_converged = mean(converged_col, 'omitnan');
    mean_Ntrig     = mean(Ntrig_col,     'omitnan');
    mean_Neff      = mean(Neff_col,      'omitnan');
    mean_cost      = mean(cost_col,      'omitnan');
    mean_Ieff      = mean(Ieff_col,      'omitnan');
    mean_Iwaste    = mean(Iwaste_col,    'omitnan');
    mean_Rloss     = mean(Rloss_col,     'omitnan');

    mean_row = table( ...
        0, NaN, "MEAN", ...
        mean_converged, mean_Ntrig, mean_Neff, ...
        mean_cost, mean_Ieff, mean_Iwaste, mean_Rloss, ...
        'VariableNames', metrics_table.Properties.VariableNames ...
    );

    metrics_table_with_mean = [metrics_table; mean_row];

    % ===== [ADD] 写入一个专门的表格文件 =====
    summary_dir = fullfile(scenario_dir, 'summary');
    if ~exist(summary_dir, 'dir'), mkdir(summary_dir); end
    metrics_csv = fullfile(summary_dir, 'metrics_summary.csv');
    writetable(metrics_table_with_mean, metrics_csv);
    fprintf('\n[OK] 指标汇总表已保存：%s\n', metrics_csv);

    % ===== [ADD] 额外输出均值 =====
    fprintf('\n========== MEAN METRICS (%d runs) ==========\n', n_runs);
    fprintf('Converged rate = %.4f\n', mean_converged);
    fprintf('N_trig         = %.3f\n', mean_Ntrig);
    fprintf('N_eff          = %.3f\n', mean_Neff);
    fprintf('cost_tot_all   = %.6g\n', mean_cost);
    fprintf('Ieff_all(bits) = %.6g\n', mean_Ieff);
    fprintf('Iwaste(bits)   = %.6g\n', mean_Iwaste);
    fprintf('Rloss_all      = %.6g\n', mean_Rloss);
    fprintf('===========================================\n\n');

    fprintf('[OK] 本批 %d 次仿真结果已整理到：%s\n', n_runs, scenario_dir);
end
