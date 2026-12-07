% vv_checks: three correctness checks; each prints PASS or FAIL
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'results');
S = load(fullfile(outDir, 'detectorScores.mat'));   % S = the scores and thresholds saved by exp1
words = ["FAIL" "PASS"];
pf = @(ok) words(1 + ok);   % pf = turns false/true into "FAIL"/"PASS"
% V1: metricsAt against a confusion matrix counted by hand (TP 3, FP 2, FN 1, TN 2)
sc = [0.9 0.8 0.7 0.3 0.6 0.55 0.2 0.1]';
yy = [1 1 0 1 1 0 0 0]';   % sc, yy = 8 made-up scores and their labels
m = metricsAt(sc, yy, 0.5);   % m = the metrics at threshold 0.5
% ok1 = true if every count and rate matches the hand count
ok1 = m.TP == 3 && m.FP == 2 && m.FN == 1 && m.TN == 2 && abs(m.recall - 0.75) < 1e-12 && ...
    abs(m.far - 0.5) < 1e-12 && abs(m.precision - 0.6) < 1e-12;
fprintf('V1 metricsAt on a hand-counted example: TP %d FP %d FN %d TN %d -> %s\n', m.TP, m.FP, m.FN, m.TN, pf(ok1));
% V2: AUC by comparing every bot with every human
b = S.botScores; h = S.humanScores;
wins = 0;   % wins = bot-human pairs where the bot scores higher (a tie counts half)
for i = 1:numel(b)
    wins = wins + sum(b(i) > h) + 0.5*sum(b(i) == h);
end
aucBrute = wins / (numel(b)*numel(h));   % aucBrute = share of pairs the bot wins
aucFast = aucScore([b; h], [ones(numel(b), 1); zeros(numel(h), 1)]);   % aucFast = the same AUC from the rank formula
ok2 = abs(aucBrute - aucFast) < 1e-12;   % ok2 = true if the two agree
fprintf('V2 AUC: brute force %.6f, aucScore %.6f -> %s\n', aucBrute, aucFast, pf(ok2));
% V5: made-up data with a known AUC (two normal classes one standard deviation apart)
rng(6);
Rv = 100; aucSyn = zeros(Rv, 1);   % Rv = number of repeats; aucSyn = the AUC from each repeat
for r = 1:Rv
    xTr = [randn(2000, 1) + 1; randn(2000, 1)]; yTr = [ones(2000, 1); zeros(2000, 1)];   % xTr, yTr = training sample: 2,000 bots ~ N(1,1), 2,000 humans ~ N(0,1)
    xTe = [randn(2000, 1) + 1; randn(2000, 1)];   % xTe = a fresh test sample drawn the same way
    mdlS = fitglm(xTr, yTr, 'Distribution', 'binomial');   % mdlS = logistic regression fitted on the made-up data
    aucSyn(r) = aucScore(predict(mdlS, xTe), yTr);
end
aucTheory = normcdf(1/sqrt(2));   % aucTheory = the exact AUC from theory, 0.7602
ciSyn = mean(aucSyn) + [-1 1]*1.96*std(aucSyn)/sqrt(Rv);   % ciSyn = 95% confidence interval of the simulated AUC
ok5 = aucTheory >= ciSyn(1) && aucTheory <= ciSyn(2);   % ok5 = true if theory is inside the interval
fprintf('V5 synthetic data: AUC %.4f, 95%% CI [%.4f, %.4f], theory %.4f -> %s\n', mean(aucSyn), ciSyn, aucTheory, pf(ok5));
allOk = ok1 && ok2 && ok5;   % allOk = true if all three checks passed
fprintf('\nall checks: %s\n', pf(allOk));
