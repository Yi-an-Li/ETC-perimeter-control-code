function run_sweep_0624(nRuns, baseSeed)
% L/theta 敏感性扫描 (#4-C23/C11/C19)。配置 ETC+P+Luenberger(Open)。
% 每个场景跑完即算紧凑指标(cost/conv/Ntrig/Neff/观测器误差)写入 sweep_0624_results.csv，
% 然后删掉该场景的大 run CSV(只留 meta)——磁盘几乎零增长。
if nargin < 1 || isempty(nRuns),   nRuns   = 30;   end
if nargin < 2 || isempty(baseSeed),baseSeed = 2025; end
root = setup_project_paths();
out_root = fullfile(root,'output'); logf = fullfile(out_root,'sweep_0624_progress.log');
resf = fullfile(out_root,'sweep_0624_results.csv');
if isfile(resf), delete(resf); end
try
    body(nRuns, baseSeed, out_root, logf, resf);
catch ME
    plog(logf, sprintf('!!!! FATAL: %s', ME.message));
    fid=fopen(fullfile(out_root,'sweep_0624_FAIL.flag'),'w'); fprintf(fid,'%s',ME.message); fclose(fid);
end
end

function body(nRuns, baseSeed, out_root, logf, resf)
plog(logf, sprintf('======== SWEEP 0624 START nRuns=%d ========', nRuns));
write_header(resf);

% ---- L 扫描：ETC+L, A1, 中(0.2-0.3)/高(0.4-0.5)强度 ----
Lvals = [0.005 0.01 0.03 0.1 0.3 0.6];
Lbins = [0.2 0.3; 0.4 0.5];
for li = 1:numel(Lvals)
  for bi = 1:size(Lbins,1)
    tag = sprintf('Lsweep_L%.3f_A1_%.1f-%.1f', Lvals(li), Lbins(bi,1), Lbins(bi,2));
    do_one('Lsweep', Lvals(li), NaN, "Information_Loss", Lbins(bi,1), Lbins(bi,2), Lvals(li), [], nRuns, baseSeed, logf, resf, tag);
  end
end

% ---- theta 扫描：ETC+L, attack-free + A1(0.3-0.4) + A2(0.3-0.4) ----
thvals = [0.01 0.03 0.05 0.1 0.3 0.6];
thconds = { "None",0,0,1; "Information_Loss",0.3,0.4,nRuns; "Cyber_Attack",0.3,0.4,nRuns };
for ti = 1:numel(thvals)
  for ci = 1:size(thconds,1)
    atk = thconds{ci,1}; lo = thconds{ci,2}; hi = thconds{ci,3}; nr = thconds{ci,4};
    tag = sprintf('thsweep_th%.2f_%s', thvals(ti), char(atk));
    do_one('thsweep', NaN, thvals(ti), atk, lo, hi, [], thvals(ti), nr, baseSeed, logf, resf, tag);
  end
end

plog(logf, '======== SWEEP 0624 DONE ========');
fid=fopen(fullfile(out_root,'sweep_0624_DONE.flag'),'w'); fprintf(fid,'done'); fclose(fid);
end

function do_one(sweep, Lval, thval, atk, lo, hi, Lov, thetaov, nRuns, baseSeed, logf, resf, tag)
    try
        d = run_scn(atk, lo, hi, Lov, thetaov, nRuns, baseSeed, logf, tag);
        [costc, conv, ntr, neff, oerr] = summarize_dir(d, nRuns);
        append_row(resf, sweep, Lval, thval, char(atk), hi, nRuns, costc, conv, ntr, neff, oerr);
        prune_csvs(d);
        plog(logf, sprintf('[OK ] %-30s cost=%.0f conv=%.2f Ntrig=%.0f Neff=%.1f oerr=%.2f', tag, costc, conv, ntr, neff, oerr));
    catch ME
        plog(logf, sprintf('[FAIL] %-30s : %s', tag, ME.message));
    end
end

function d = run_scn(atk, lo, hi, Lov, thetaov, nRuns, baseSeed, logf, tag)
    assignin('base','CONTROLLER_MODE',"Static_ETC");  assignin('base','CONTROL_LAW_MODE',"PI");
    assignin('base','RUN_MODE',"Test"); assignin('base','SYSTEM_TRAN_MODE',"Trans");
    assignin('base','DEMAND_MODE',"Static"); assignin('base','SENSOR_OBSERVER_MODE',"Open");
    assignin('base','ATTACK_MODE_OVERRIDE',atk);
    assignin('base','ATTACK_LOW',double(lo)); assignin('base','ATTACK_HIGH',double(hi));
    assignin('base','BASELINE_CSV_OVERRIDE',""); assignin('base','ENABLE_PLOTS_OVERRIDE',0);
    assignin('base','DBSTOP_ON_ERROR_OVERRIDE',0); assignin('base','SKIP_WORKSPACE_SAVE_OVERRIDE',1);
    assignin('base','FIXED_INFO_STEPS_OVERRIDE',[]); assignin('base','FIXED_CYBER_T0_STEPS_OVERRIDE',[]);
    assignin('base','ATTACK_SIGN_OVERRIDE',[]);
    if isempty(Lov), assignin('base','L_OVERRIDE',[]); else, assignin('base','L_OVERRIDE',Lov); end
    if isempty(thetaov), assignin('base','ETC_THETA_OVERRIDE',[]); else, assignin('base','ETC_THETA_OVERRIDE',thetaov); end
    plog(logf, sprintf('  -> %-30s (atk=%s bin=[%.1f,%.1f] L=%s th=%s n=%d)', tag, char(atk), lo, hi, mat2str(Lov), mat2str(thetaov), nRuns));
    d = run_main_to_output(nRuns, baseSeed, 0, true);
end

function [costc, conv, ntr, neff, oerr] = summarize_dir(d, nRuns)
    costs=[]; convs=[]; ntrs=[]; neffs=[]; oerrs=[];
    for k = 1:nRuns
        mj = fullfile(d, sprintf('%d_meta.json', k));
        if isfile(mj)
            m = jsondecode(fileread(mj));
            cf = 1; if isfield(m,'converged_flag'), cf = double(m.converged_flag); end
            convs(end+1) = cf; %#ok<AGROW>
            if cf==1 && isfield(m,'cost_tot_all'), costs(end+1) = double(m.cost_tot_all); end %#ok<AGROW>
            if isfield(m,'N_trig'), ntrs(end+1) = double(m.N_trig); end %#ok<AGROW>
            if isfield(m,'N_eff'),  neffs(end+1) = double(m.N_eff); end %#ok<AGROW>
        end
        cf2 = fullfile(d, sprintf('%d.csv', k));
        if isfile(cf2)
            T = readtable(cf2);
            if all(ismember({'n1','n2','n1_hat','n2_hat'}, T.Properties.VariableNames))
                W = min(5000, height(T));
                e = abs(T.n1(end-W+1:end)-T.n1_hat(end-W+1:end)) + abs(T.n2(end-W+1:end)-T.n2_hat(end-W+1:end));
                oerrs(end+1) = mean(e,'omitnan'); %#ok<AGROW>
            end
        end
    end
    costc = mean(costs,'omitnan'); conv = mean(convs,'omitnan');
    ntr = mean(ntrs,'omitnan'); neff = mean(neffs,'omitnan'); oerr = mean(oerrs,'omitnan');
end

function prune_csvs(d)
    f = dir(fullfile(d,'*.csv'));
    for i=1:numel(f)
        if ~isempty(regexp(f(i).name,'^\d+\.csv$','once')), delete(fullfile(f(i).folder,f(i).name)); end
    end
end

function write_header(resf)
    fid=fopen(resf,'w'); fprintf(fid,'sweep,Lval,thetaval,attack,intensity,nRuns,cost_conv,conv_rate,N_trig,N_eff,obs_err\n'); fclose(fid);
end
function append_row(resf, sweep, Lval, thval, atk, intensity, nRuns, costc, conv, ntr, neff, oerr)
    fid=fopen(resf,'a');
    fprintf(fid,'%s,%.4f,%.4f,%s,%.2f,%d,%.2f,%.4f,%.2f,%.3f,%.4f\n', sweep, Lval, thval, atk, intensity, nRuns, costc, conv, ntr, neff, oerr);
    fclose(fid);
end

function plog(logf, msg)
    fid = fopen(logf,'a'); if fid>0, fprintf(fid,'%s\n',msg); fclose(fid); end
    fprintf('%s\n', msg);
end
