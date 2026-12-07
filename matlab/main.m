% main: runs the whole project from a clean MATLAB session, in order
%exp1 must run first: it trains the detector and saves the scores every other
%step uses (results/detectorScores.mat)
%every step runs inside runIsolated, its own fresh function workspace, so no
%step can see or wipe another's variables (the experiments used to start with
%"clear"; that crashed the first full run on Nov 30 and was removed, and main
%now clears once, here)
%
% IN PLAIN WORDS
%this is the "start button" of the project. you open MATLAB, run main, and it
%runs every other script one after another, the same way every time
%order: exp1 builds the bot detector from real Reddit accounts, vv_checks tests
%the measuring tools and the detector against answers known in advance, then
%then the two experiments: exp2, class imbalance (how rare bots are), and exp4,
%bots that change over time
%(Dec 7, 2026: cut down to keep the project focused. exp3, threshold policies, and
%exp5, a forward test that was always skipped, were removed; the steps that stay
%are unchanged and set their own seeds, so their numbers are the same)
%main itself computes nothing. it prints a banner before each step and how many
%seconds the step took
%(Dec 3, 2026: the project is now intrusion-detection style, idea 24 of the
%course list. the earlier moderation-queue simulation is kept in
%the folder archive_queue_version next to this one, and is not run)
%a "script" here is a .m file that is just a list of commands (no inputs or
%outputs); a "function" is a .m file that takes inputs and hands back outputs
%
%start clean: forget old variables (clear), wipe the command window (clc) and
%close any figure windows left over from before (close all)
clear; clc; close all;
%one known, harmless warning is silenced: in the data, items = pw_earlier_items +
%pw_window_items exactly, so fitglm drops one of the three columns and says so on
%every refit (hundreds of times in exp4). predictions are unaffected
%two more known, harmless warnings while exp4 refits on drifted data: a few features
%separate bots almost perfectly, so the fit stops at its iteration limit (exp4 turns
%these off itself around its loop)
warning('off', 'stats:LinearModel:RankDefDesignMat');
%the list of steps, in the order they must run. each name is a script file
steps = {'exp1_detectors', 'vv_checks', 'exp2_imbalance', 'exp4_drift'};
%go through the list and run each step (numel = how many items are in the list)
for k = 1:numel(steps)
    runStep(steps{k});
end

%runStep: prints a header line, starts a stopwatch (tic), runs the step, then
%prints how long it took (toc reads the stopwatch)
function runStep(name)
fprintf('\n==================== %s ====================\n', name);
t0 = tic;
runIsolated(name);
fprintf('(%s took %.1f s)\n', name, toc(t0));
end

function runIsolated(scriptName)
%runs one experiment script in this function's own empty workspace, one level
%below runStep, so nothing it does can touch name and t0 there
%(a "workspace" is the set of variables a piece of code can see. each function
%call gets its own, so the script's variables vanish when it finishes)
run(scriptName);
end
