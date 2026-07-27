function make_a2_sep_plots_0624()
% #3(a) / #2-C7：把多强度 A2 轨迹图按 收敛/不收敛 分离重画（预览版，用本轮 nRuns=30 新数据）。
% 每个 bin：实线=收敛均值(+band)，虚线=不收敛均值。仅 P 控制器(TTC+P / ETC+P)；
% ADP 两个 panel 需 ADP 重训数据(另一轮)，此处不画。
root = setup_project_paths();
outdir = fullfile(root,'ch4_preview'); if ~isfolder(outdir), mkdir(outdir); end

IDX = readtable(fullfile(root,'output','rebatch_0624_index.csv'), ...
    'TextType','string','Delimiter',',','VariableNamingRule','preserve');
tg = string(IDX{:,1}); dr = string(IDX{:,2});

specs = { 'A2_ETC_P',  'ETC+P (Open=Luenberger off here is ETC_P; observer panel identical under A2)';
          'A2_TTC_P',  'TTC+P' };
% 实际只取 ETC_P 与 TTC_P；ETC_P_Luenberger 在 A2 与 ETC_P 数值一致，无需单独画。

for s = 1:size(specs,1)
    pref = specs{s,1};
    sel = find(startsWith(tg, pref+"_bin"));
    if isempty(sel), warning('no dirs for %s', pref); continue; end
    % 按 bin 号排序
    bno = arrayfun(@(x) sscanf(regexprep(char(tg(x)),'.*_bin(\d+)_.*','$1'),'%d'), sel);
    [~,o] = sort(bno); sel = sel(o);
    folders = cellstr(dr(sel));
    save_png = fullfile(outdir, sprintf('A2_%s_multi_intensity_n1_SEP_0624.png', erase(pref,'A2_')));
    plot_sep(folders, 'n1', sprintf('%s : A2 multi-intensity (converged solid / non-converged dashed)', erase(pref,'A2_')), save_png);
end
fprintf('[OK] 分离预览图已写到 %s\n', outdir);
end

% ---- 分离收敛/不收敛的多 bin 叠加图 ----
function plot_sep(folders, col, ttl, savepath)
    K = numel(folders); cols = lines(K);
    figure('Visible','off','Position',[100 100 900 480]); hold on; grid on; box on;
    hC = gobjects(K,1); labs = strings(K,1);
    for i = 1:K
        [t, muC, sgC, muN, nC, nN, lab] = load_split(folders{i}, col);
        labs(i) = sprintf('%s (conv %d, non %d)', lab, nC, nN);
        if ~isempty(muC)
            fill([t; flipud(t)], [muC+sgC; flipud(muC-sgC)], cols(i,:), ...
                'FaceAlpha',0.10,'EdgeColor','none','HandleVisibility','off');
            hC(i) = plot(t, muC, '-','LineWidth',1.8,'Color',cols(i,:),'DisplayName',labs(i));
        end
        if ~isempty(muN)
            h = plot(t, muN, '--','LineWidth',1.5,'Color',cols(i,:),'HandleVisibility','off');
        end
        if ~isgraphics(hC(i)) && ~isempty(muN)
            hC(i) = plot(NaN,NaN,'-','Color',cols(i,:),'DisplayName',labs(i)); % 占位 legend
        end
    end
    xlabel('Time (steps)'); ylabel(col);
    title(ttl,'Interpreter','none');
    valid = isgraphics(hC); if any(valid), legend(hC(valid),'Location','best','Interpreter','none'); end
    print(gcf, savepath, '-dpng','-r150'); close(gcf);
    fprintf('  saved %s\n', savepath);
end

% ---- 读一个 bin 目录：按 meta.converged_flag 分收敛/不收敛，分别求均值 ----
function [t, muC, sgC, muN, nC, nN, lab] = load_split(folder, col)
    files = dir(fullfile(folder,'*.csv'));
    names = {files.name};
    m = ~cellfun(@isempty, regexp(names,'^\d+\.csv$','once'));
    files = files(m);
    nums = cellfun(@(s) sscanf(s,'%d'), {files.name}); [~,ix]=sort(nums); files=files(ix);
    t=[]; C=[]; N=[];
    for k=1:numel(files)
        T = readtable(fullfile(files(k).folder,files(k).name));
        if isempty(t), t = T.t; end
        y = T.(col);
        mj = fullfile(files(k).folder, sprintf('%d_meta.json', sscanf(files(k).name,'%d')));
        cf = 1;
        if isfile(mj)
            try, mm=jsondecode(fileread(mj)); if isfield(mm,'converged_flag'), cf=double(mm.converged_flag); end, catch, end
        end
        if cf==1, C(:,end+1)=y; else, N(:,end+1)=y; end %#ok<AGROW>
    end
    nC=size(C,2); nN=size(N,2);
    if nC>0, muC=mean(C,2); sgC=std(C,0,2); else, muC=[]; sgC=[]; end
    if nN>0, muN=mean(N,2); else, muN=[]; end
    [~,nm]=fileparts(folder);
    tok = regexp(nm,'_(\d\.\d\d)_','tokens','once');
    if ~isempty(tok), lab=sprintf('int %.2f', str2double(tok{1})); else, lab=nm; end
end
