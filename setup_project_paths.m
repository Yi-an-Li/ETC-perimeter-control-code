function root = setup_project_paths()
%SETUP_PROJECT_PATHS Add ETC perimeter-control modules to the MATLAB path.
%
% Call this at the start of scripts that may run from a cloned repository on
% another machine. The project root is inferred from this file location.

root = fileparts(mfilename('fullpath'));
cd(root);

addpath(root);
addpath(genpath(fullfile(root, 'ADP')));
addpath(genpath(fullfile(root, 'ETC')));
addpath(genpath(fullfile(root, 'TTC')));
addpath(genpath(fullfile(root, 'MFD')));
addpath(genpath(fullfile(root, 'Simulation')));
addpath(genpath(fullfile(root, 'Plot')));
addpath(genpath(fullfile(root, 'CyberAttack')));
addpath(genpath(fullfile(root, 'experiments')));
addpath(genpath(fullfile(root, 'tools')));
end
