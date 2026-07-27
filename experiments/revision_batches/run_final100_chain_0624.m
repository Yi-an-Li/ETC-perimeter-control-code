function run_final100_chain_0624()
% 100-run 终批链：随机(rebatch100) -> 对抗最坏(adv100) -> 触发 honest_summary 重算标志。
% disk-frugal(每攻击场景跑完 prune 大 CSV)。沿用同名 index，跑完后 honest_summary.ps1 自动出 100-run 主表。
root = setup_project_paths();
out_root = fullfile(root,'output');
chainlog = fullfile(out_root,'final100_chain.log');
plog(chainlog, '======== FINAL100 CHAIN START ========');
% 清掉上一轮可能残留的 DONE 标志
for f = {'rebatch100_0624_DONE.flag','adv100_0624_DONE.flag','final100_chain_DONE.flag'}
    ff = fullfile(out_root, f{1}); if isfile(ff), delete(ff); end
end
try
    plog(chainlog, '-> run_rebatch100_0624(100) [random]');
    run_rebatch100_0624(100);
    plog(chainlog, '<- rebatch100 done');
catch ME
    plog(chainlog, sprintf('!! rebatch100 FATAL: %s', ME.message));
end
try
    plog(chainlog, '-> run_adv100_0624(100) [adversarial worst-case]');
    run_adv100_0624(100);
    plog(chainlog, '<- adv100 done');
catch ME
    plog(chainlog, sprintf('!! adv100 FATAL: %s', ME.message));
end
plog(chainlog, '======== FINAL100 CHAIN DONE ========');
fid=fopen(fullfile(out_root,'final100_chain_DONE.flag'),'w'); fprintf(fid,'done'); fclose(fid);
end

function plog(logf, msg)
    fid = fopen(logf,'a'); if fid>0, fprintf(fid,'%s\n',msg); fclose(fid); end
    fprintf('%s\n', msg);
end
