clc;
close all;

repo_root = pwd;
addpath(genpath(fullfile(repo_root, 'Plot')));

pic_dir = fullfile(repo_root, 'Manuscript', 'Pic');
if ~exist(pic_dir, 'dir')
    mkdir(pic_dir);
end

parent_etc = fileparts(repo_root);
backup74_root = "";
cand = dir(fullfile(parent_etc, '*ETC7.4*'));
for i = 1:numel(cand)
    if cand(i).isdir && ~strcmpi(cand(i).name, 'ETC7.4')
        backup74_root = string(fullfile(parent_etc, cand(i).name));
        break;
    end
end
assert(strlength(backup74_root) > 0, 'Backup ETC7.4 directory not found under: %s', parent_etc);

out_74 = fullfile(repo_root, 'output');
out_74_bak = fullfile(backup74_root, 'output');
roots = {out_74, out_74_bak}; % local first, backup second (backup is read-only)

labels = {'0-0.1','0.1-0.2','0.2-0.3','0.3-0.4','0.4-0.5','0.5-0.6'};

dirs_ttc_pi  = cell(6, 1);
dirs_etc_pi  = cell(6, 1);
dirs_ttc_adp = cell(6, 1);
dirs_etc_adp = cell(6, 1);

for i = 1:6
    hi = sprintf('0.%d0', i);
    hs = sprintf('0.%d', i);
    dirs_ttc_pi{i} = pick_best_dir(roots, { ...
        ['*TTC_PI_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_PI_', hs, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_', hs, '_Cyber_Attack_Close_Trans_Static'] ...
    });
    dirs_etc_pi{i} = pick_best_dir(roots, { ...
        ['*Static_ETC_PI_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_PI_', hs, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_', hs, '_Cyber_Attack_Close_Trans_Static'] ...
    });
    dirs_ttc_adp{i} = pick_best_dir(roots, { ...
        ['*TTC_ADP_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*TTC_ADP_', hs, '_Cyber_Attack_Close_Trans_Static'] ...
    });
    dirs_etc_adp{i} = pick_best_dir(roots, { ...
        ['*Static_ETC_ADP_', hi, '_Cyber_Attack_Close_Trans_Static'], ...
        ['*Static_ETC_ADP_', hs, '_Cyber_Attack_Close_Trans_Static'] ...
    });
end

all_means = [ ...
    read_group_mean_perf(dirs_ttc_pi,  'Rloss_all'); ...
    read_group_mean_perf(dirs_etc_pi,  'Rloss_all'); ...
    read_group_mean_perf(dirs_ttc_adp, 'Rloss_all'); ...
    read_group_mean_perf(dirs_etc_adp, 'Rloss_all') ...
];
all_means = all_means(isfinite(all_means));
assert(~isempty(all_means), 'No valid mean Rloss data found for A2 sensitivity plots.');
ymax = ceil((1.05 * max(all_means)) / 500) * 500;
ymax = max(1000, ymax);
perf_ylim = [0, ymax];
fprintf('Unified A2 loss-summary right ylim: [%.0f, %.0f]\n', perf_ylim(1), perf_ylim(2));

plot_convprob_perf_barline(dirs_ttc_pi, ...
    'PerfCol', 'Rloss_all', ...
    'BinLabels', labels, ...
    'PerfYLim', perf_ylim, ...
    'SavePath', fullfile(pic_dir, 'A2_sens_sysloss_ttc.png'), ...
    'DPI', 300);

plot_convprob_perf_barline(dirs_etc_pi, ...
    'PerfCol', 'Rloss_all', ...
    'BinLabels', labels, ...
    'PerfYLim', perf_ylim, ...
    'SavePath', fullfile(pic_dir, 'A2_sens_sysloss_etc.png'), ...
    'DPI', 300);

plot_convprob_perf_barline(dirs_ttc_adp, ...
    'PerfCol', 'Rloss_all', ...
    'BinLabels', labels, ...
    'PerfYLim', perf_ylim, ...
    'SavePath', fullfile(pic_dir, 'A2_sens_sysloss_ttc_adp.png'), ...
    'DPI', 300);

plot_convprob_perf_barline(dirs_etc_adp, ...
    'PerfCol', 'Rloss_all', ...
    'BinLabels', labels, ...
    'PerfYLim', perf_ylim, ...
    'SavePath', fullfile(pic_dir, 'A2_sens_sysloss_adp.png'), ...
    'DPI', 300);

fprintf('A2 loss-summary panels regenerated.\n');

function vals = read_group_mean_perf(scene_dirs, col_name)
vals = nan(numel(scene_dirs), 1);
for i = 1:numel(scene_dirs)
    summary_csv = fullfile(scene_dirs{i}, 'summary', 'metrics_summary.csv');
    assert(isfile(summary_csv), 'Missing metrics_summary.csv: %s', summary_csv);
    T = readtable(summary_csv);
    idx = [];
    if ismember('csv_path', T.Properties.VariableNames)
        idx = find(strcmpi(string(T.csv_path), "MEAN"), 1, 'first');
    end
    if isempty(idx) && ismember('run', T.Properties.VariableNames)
        idx = find(T.run == 0, 1, 'first');
    end
    if isempty(idx)
        idx = height(T);
    end
    vals(i) = double(T.(col_name)(idx));
end
end

function best_dir = pick_best_dir(roots, patterns)
cands = struct('path', {}, 'runs', {}, 'datenum', {});
for r = 1:numel(roots)
    root = roots{r};
    if exist(root, 'dir') ~= 7
        continue;
    end
    for p = 1:numel(patterns)
        d = dir(fullfile(root, patterns{p}));
        for k = 1:numel(d)
            if ~d(k).isdir
                continue;
            end
            scene = fullfile(d(k).folder, d(k).name);
            [ok, nruns] = get_run_count(scene);
            if ~ok
                continue;
            end
            cands(end+1).path = scene; %#ok<AGROW>
            cands(end).runs = nruns;
            cands(end).datenum = d(k).datenum;
        end
    end
end

assert(~isempty(cands), 'No matching scene dir found for patterns: %s', strjoin(patterns, ', '));
runs = [cands.runs]';
tms  = [cands.datenum]';
[~, idx] = sortrows([runs, tms], [-1, -2]); % prefer more runs, then newer
best_dir = cands(idx(1)).path;
end

function [ok, nruns] = get_run_count(scene_dir)
ok = false;
nruns = 0;
sm = fullfile(scene_dir, 'summary', 'metrics_summary.csv');
if ~isfile(sm)
    return;
end
try
    T = readtable(sm);
    if ~ismember('run', T.Properties.VariableNames)
        return;
    end
    nruns = sum(T.run > 0);
    ok = (nruns > 0);
catch
    ok = false;
    nruns = 0;
end
end
