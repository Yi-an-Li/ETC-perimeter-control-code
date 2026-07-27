function train_adp_disturbed_clean(noise_level, iterTime, sampleTime, save_name, seed)
% Train one disturbance-trained ADP policy for paired TTC/ETC evaluation.
%
% Training samples use perturbed controller-side observations:
%   x_obs = x .* (1 + noise_level * u),  u ~ U[-1, 1].
% The inner W_best validation is attack-free, so the resulting policy is not
% tuned to any specific A1/A2 attack interval.

if nargin < 1 || isempty(noise_level), noise_level = 0.3; end
if nargin < 2, iterTime = []; end
if nargin < 3, sampleTime = []; end
if nargin < 4 || isempty(save_name), save_name = 'W_best_adp_disturbed.mat'; end
if nargin < 5 || isempty(seed), seed = 7; end

root = setup_project_paths();

out_root = fullfile(root, 'output');
if ~exist(out_root, 'dir'), mkdir(out_root); end
stamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
logf = fullfile(out_root, sprintf('adp_disturbed_clean_train_%s.log', stamp));
plog(logf, sprintf('======== ADP DISTURBED CLEAN TRAIN START noise=%.3g save=%s seed=%d ========', ...
    noise_level, save_name, seed));

assignin('base', 'CONTROLLER_MODE', "TTC");
assignin('base', 'CONTROL_LAW_MODE', "ADP");
assignin('base', 'RUN_MODE', "Train");
assignin('base', 'SYSTEM_TRAN_MODE', "Trans");
assignin('base', 'DEMAND_MODE', "Static");
assignin('base', 'SENSOR_OBSERVER_MODE', "Close");
assignin('base', 'ATTACK_MODE_OVERRIDE', "None");
assignin('base', 'ATTACK_LOW', 0.0);
assignin('base', 'ATTACK_HIGH', 0.0);
assignin('base', 'BASELINE_CSV_OVERRIDE', "");
assignin('base', 'ENABLE_PLOTS_OVERRIDE', 0);
assignin('base', 'DBSTOP_ON_ERROR_OVERRIDE', 0);
assignin('base', 'SKIP_WORKSPACE_SAVE_OVERRIDE', 1);
assignin('base', 'FIXED_INFO_STEPS_OVERRIDE', []);
assignin('base', 'FIXED_CYBER_T0_STEPS_OVERRIDE', []);
assignin('base', 'ATTACK_SIGN_OVERRIDE', []);
assignin('base', 'L_OVERRIDE', []);
assignin('base', 'ETC_THETA_OVERRIDE', []);
assignin('base', 'ADP_NOISY_OVERRIDE', 1);
assignin('base', 'ADP_NOISE_LEVEL_OVERRIDE', noise_level);
assignin('base', 'ADP_NOISY_SAVENAME_OVERRIDE', char(save_name));
assignin('base', 'ADP_CONVSELECT_OVERRIDE', 1);
assignin('base', 'ADP_ITERTIME_OVERRIDE', iterTime);
assignin('base', 'ADP_SAMPLETIME_OVERRIDE', sampleTime);

try
    rng(seed);
    tic;
    evalin('base', 'Main');
    wall = toc;
    out_file = fullfile(root, char(save_name));
    assert(isfile(out_file), 'Training finished but weight file was not created: %s', out_file);
    info = dir(out_file);
    plog(logf, sprintf('[OK] saved %s (%d bytes) in %.2f min', out_file, info.bytes, wall/60));
catch ME
    plog(logf, sprintf('[FATAL] %s', ME.message));
    if ~isempty(ME.stack)
        plog(logf, sprintf('        @ %s line %d', ME.stack(1).name, ME.stack(1).line));
    end
    rethrow(ME);
end

clear_adp_overrides();
plog(logf, '======== ADP DISTURBED CLEAN TRAIN DONE ========');
end

function clear_adp_overrides()
assignin('base', 'ADP_NOISY_OVERRIDE', []);
assignin('base', 'ADP_NOISE_LEVEL_OVERRIDE', []);
assignin('base', 'ADP_NOISY_SAVENAME_OVERRIDE', []);
assignin('base', 'ADP_CONVSELECT_OVERRIDE', []);
assignin('base', 'ADP_ITERTIME_OVERRIDE', []);
assignin('base', 'ADP_SAMPLETIME_OVERRIDE', []);
end

function plog(logf, msg)
fid = fopen(logf, 'a');
if fid > 0
    fprintf(fid, '%s\n', msg);
    fclose(fid);
end
fprintf('%s\n', msg);
end
