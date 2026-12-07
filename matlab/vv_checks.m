% three correctness checks
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'results');
S = load(fullfile(outDir, 'detectorScores.mat'));   % scores from exp1
words = ["FAIL" "PASS"];
pf = @(ok) words(1 + ok);
% V1: hand-counted confusion matrix
sc = [0.9 0.8 0.7 0.3 0.6 0.55 0.2 0.1]';
yy = [1 1 0 1 1 0 0 0]';
m = metricsAt(sc, yy, 0.5);
ok1 = m.TP == 3 && m.FP == 2 && m.FN == 1 && m.TN == 2 && abs(m.recall - 0.75) < 1e-12 && ...
    abs(m.far - 0.5) < 1e-12 && abs(m.precision - 0.6) < 1e-12;
fprintf('V1 metricsAt on a hand-counted example: TP %d FP %d FN %d TN %d -> %s\n', m.TP, m.FP, m.FN, m.TN, pf(ok1));
% V2: AUC by brute force
b = S.botScores; h = S.humanScores;
wins = 0;   % pairs the bot wins
for i = 1:numel(b)
    wins = wins + sum(b(i) > h) + 0.5*sum(b(i) == h);
end
aucBrute = wins / (numel(b)*numel(h));
aucFast = aucScore([b; h], [ones(numel(b), 1); zeros(numel(h), 1)]);
ok2 = abs(aucBrute - aucFast) < 1e-12;
fprintf('V2 AUC: brute force %.6f, aucScore %.6f -> %s\n', aucBrute, aucFast, pf(ok2));
% V5: synthetic data with a known AUC
rng(6);
Rv = 100; aucSyn = zeros(Rv, 1);
for r = 1:Rv
    xTr = [randn(2000, 1) + 1; randn(2000, 1)]; yTr = [ones(2000, 1); zeros(2000, 1)];
    xTe = [randn(2000, 1) + 1; randn(2000, 1)];
    mdlS = fitglm(xTr, yTr, 'Distribution', 'binomial');
    aucSyn(r) = aucScore(predict(mdlS, xTe), yTr);
end
aucTheory = normcdf(1/sqrt(2));   % 0.7602
ciSyn = mean(aucSyn) + [-1 1]*1.96*std(aucSyn)/sqrt(Rv);   % 95% CI
ok5 = aucTheory >= ciSyn(1) && aucTheory <= ciSyn(2);
fprintf('V5 synthetic data: AUC %.4f, 95%% CI [%.4f, %.4f], theory %.4f -> %s\n', mean(aucSyn), ciSyn, aucTheory, pf(ok5));
allOk = ok1 && ok2 && ok5;
fprintf('\nall checks: %s\n', pf(allOk));
