% runs the whole project in order
clear; clc; close all;
warning('off', 'stats:LinearModel:RankDefDesignMat');   % known harmless warning
steps = {'exp1_detectors', 'vv_checks', 'exp2_imbalance'};   % scripts to run
for k = 1:numel(steps)
    runStep(steps{k});
end
function runStep(name)
fprintf('\n==================== %s ====================\n', name);
t0 = tic;
runIsolated(name);
fprintf('(%s took %.1f s)\n', name, toc(t0));
end
function runIsolated(scriptName)
run(scriptName);
end
