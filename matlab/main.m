% main: runs the whole project in order (the detector, the checks, the simulation)
clear; clc; close all;   % start clean: no old variables, window or figures
warning('off', 'stats:LinearModel:RankDefDesignMat');   % silence one known, harmless fitglm warning (one feature is the sum of two others)
steps = {'exp1_detectors', 'vv_checks', 'exp2_imbalance'};   % steps = the scripts to run, in order
for k = 1:numel(steps)   % k = which step we are on
    runStep(steps{k});
end
% runStep: prints a banner, runs one step and times it
function runStep(name)
fprintf('\n==================== %s ====================\n', name);
t0 = tic;   % t0 = stopwatch start
runIsolated(name);
fprintf('(%s took %.1f s)\n', name, toc(t0));
end
% runIsolated: runs a script in its own workspace so steps cannot overwrite each other
function runIsolated(scriptName)
run(scriptName);
end
