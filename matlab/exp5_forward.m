% Experiment 5: a forward test. does the frozen detector work on verdicts that came in after it was built?
%262 accounts in the data were still "pending" at Bot Bouncer when the data was frozen (Oct 28), so they had no
%label and were never used. their verdicts came in during November. this step scores them with the EXACT model and
%thresholds exp1 saved (results/detectorScores.mat), with no retraining and nothing tuned on these accounts, then
%compares the scores with the verdicts. it is the honest version of "would this have worked going forward?"
%needs: data/pending_verdicts.csv (id, verdict: 1 = banned as a bot, 0 = cleared). accounts still undecided are
%simply not in that file. built Dec 1 2026 from Bot Bouncer listings dated before Dec 1 only
%no clear/clc/close all here: main.m clears once at the start, so every step's output and figures stay
%
% IN PLAIN WORDS
%a real-world test of the detector, not a simulation. when the data was
%collected, 262 accounts had no decision yet, so exp1 never saw them. their
%decisions (bot or not) arrived later. we score them with the detector exactly as
%exp1 saved it, then check how it did
%"frozen" = nothing is changed or re-fitted after seeing these accounts, so the
%result cannot be flattered by tuning
%it reports the same grades as exp1 (AUC, recall, false alarms, precision) with
%bootstrap 95% intervals, and draws the score spread of banned vs cleared accounts
%main runs this last; if the verdict file is missing, it just skips itself
%
%find the files it needs: the data, the verdicts (same folder as the data) and
%the saved detector
here = fileparts(mfilename('fullpath'));
csvFile = findDataFile(here);
outDir = fullfile(here, '..', 'results');
vFile = fullfile(fileparts(csvFile), 'pending_verdicts.csv');
mFile = fullfile(outDir, 'detectorScores.mat');
%no verdict file yet: print a note and stop this step without an error
if ~isfile(vFile)
    fprintf('exp5 skipped: %s not found (it is added once the November verdicts are in)\n', vFile);
    return
end
%no saved detector: exp1 has to run first, so stop with an error
if ~isfile(mFile)
    error('run exp1_detectors first: it saves the frozen model in results/detectorScores.mat');
end

D = loadRedditData(csvFile); %same filling and scaling as exp1 (training medians, mean, std)
%match each pending account to its verdict by id. ismember says whether each
%id is in the verdict file (found) and on which row (loc). accounts with no
%verdict keep NaN, and keep marks the ones that have one
T = readtable(csvFile, 'TextType', 'string');
pendId = T.id(T.split == "pending"); %same order as D.Xpend_s
V = readtable(vFile, 'TextType', 'string');
[found, loc] = ismember(pendId, V.id);
y = nan(size(pendId));
y(found) = V.verdict(loc(found));
keep = ~isnan(y);
fprintf('pending accounts: %d; verdict in by Dec 1: %d (%d banned, %d cleared); still undecided: %d\n', ...
    numel(pendId), sum(keep), sum(y == 1), sum(y == 0), sum(~keep));

%score the decided accounts with the saved model (P(bot) for each)
S = load(mFile, 'mdl', 'thr'); %the frozen model and thresholds from exp1, untouched
p = predict(S.mdl, D.Xpend_s(keep, :));
yk = y(keep);

%% the same metrics as exp1, at the same two thresholds
%(t1 = 1% false-alarm target, t5 = 5%; + eps means "strictly above", as in exp1)
A = aucScore(p, yk);
m1 = metricsAt(p, yk, S.thr.t1 + eps(S.thr.t1));
m5 = metricsAt(p, yk, S.thr.t5 + eps(S.thr.t5));
R6 = table(A, m1.recall, m1.far, m1.precision, m5.recall, m5.far, m5.precision, ...
    'VariableNames', {'AUC', 'recall_at1', 'FAR_at1', 'precision_at1', 'recall_at5', 'FAR_at5', 'precision_at5'});
disp(R6);
writetable(R6, fullfile(outDir, 'exp5_forward.csv'));

%% uncertainty: bootstrap, as in exp1 (resample bots and cleared accounts separately)
%only if there are at least 5 of each; with fewer, the intervals mean little
if sum(yk == 1) >= 5 && sum(yk == 0) >= 5
    B = 2000; rng(3);
    iB = find(yk == 1); iH = find(yk == 0);
    bootAUC = zeros(B, 1); bootRec = zeros(B, 1);
    for b = 1:B
        s = [iB(randi(numel(iB), numel(iB), 1)); iH(randi(numel(iH), numel(iH), 1))];
        bootAUC(b) = aucScore(p(s), yk(s));
        mb = metricsAt(p(s), yk(s), S.thr.t5 + eps(S.thr.t5));
        bootRec(b) = mb.recall;
    end
    fprintf('forward test: AUC %.3f (95%% CI %.3f-%.3f), recall at the 5%% threshold %.3f (95%% CI %.3f-%.3f)\n', ...
        A, prctile(bootAUC, [2.5 97.5]), m5.recall, prctile(bootRec, [2.5 97.5]));
else
    fprintf('forward test: too few banned or cleared accounts for a bootstrap interval\n');
end
fprintf('compare: exp1 test accounts AUC 0.852, recall at the 5%% threshold 0.574\n');

%% picture: score distributions of the banned and the cleared accounts, with the 5% threshold
%two histograms (bar charts of how many accounts fall in each score range of
%width 0.05), shown as shares so the groups compare fairly despite their sizes
figure;
histogram(p(yk == 0), 0:0.05:1, 'Normalization', 'probability'); hold on;
histogram(p(yk == 1), 0:0.05:1, 'Normalization', 'probability');
xline(S.thr.t5, '--', '5% threshold'); grid on;
legend('cleared', 'banned', 'Location', 'best');
title('Forward test: frozen detector on verdicts that came in after it was built');
xlabel('P(bot) from the exp1 model'); ylabel('share of accounts');
saveas(gcf, fullfile(outDir, 'exp5_forward.png'));
