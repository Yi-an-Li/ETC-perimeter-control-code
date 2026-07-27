function run_sweep_ranges(n_runs, baseSeed)
    if nargin < 1, n_runs = 100; end
    if nargin < 2, baseSeed = 2025; end

    ranges = [ ...
        0.0 0.1; ...
        0.1 0.2; ...
        0.2 0.3; ...
        0.3 0.4; ...
        0.4 0.5; ...
        0.5 0.6  ...
    ];

    global ATTACK_LOW ATTACK_HIGH SENSOR_OBSERVER_MODE

    observer_list = "Close";

    for s = 1:numel(observer_list)
        SENSOR_OBSERVER_MODE = observer_list(s);

        fprintf('\n=============================================\n');
        fprintf(' SENSOR_OBSERVER_MODE = %s | start full sweep\n', SENSOR_OBSERVER_MODE);
        fprintf('=============================================\n');

        for i = 1:size(ranges,1)
            ATTACK_LOW  = ranges(i,1);
            ATTACK_HIGH = ranges(i,2);

            fprintf('\n------------------------------\n');
            fprintf(' Observer=%s | range=[%.1f, %.1f] | run_main_to_output(%d,%d)\n', ...
                SENSOR_OBSERVER_MODE, ATTACK_LOW, ATTACK_HIGH, n_runs, baseSeed);
            fprintf('------------------------------\n');

            run_main_to_output(n_runs, baseSeed);
        end
    end
end
