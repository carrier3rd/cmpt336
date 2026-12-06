% Verification and validation of the detector pipeline (runs right after exp1)
%verification = "did I build it correctly?": the measuring tools give the right answer on cases worked out by hand
%validation = "does it behave the way theory says it should?": the detector matches known results
%   V1 metricsAt on a tiny hand-counted example (the four boxes of chapter 5 part 2's confusion matrix)
%   V2 aucScore against counting every bot-human pair by brute force (the definition of AUC)
%   V3 extreme thresholds: a bar of 0 flags everyone, a bar above 1 flags nobody
%   V4 the threshold hits its target: about 5% of the training humans' out-of-fold scores pass t5
%   V5 synthetic data with a KNOWN answer: two normal classes one standard deviation apart have AUC
%      normcdf(1/sqrt(2)) = 0.760 (chapter 3, normal distribution); logistic regression must recover it
%   V6 the bootstrap: resampled recalls average out to the real test recall
%   (exp2 adds one more validation: simulated precision follows Bayes' rule, chapter 3 slide 34)
%every check prints PASS or FAIL
%no clear/clc/close all here: main.m clears once at the start
%
% IN PLAIN WORDS
%before trusting any number the project reports, we test the tools that make the numbers
%first on tiny examples where we already know the right answer by counting on paper, then on extreme settings
%where the answer is obvious, and finally on made-up data where math tells us the exact answer in advance
%if the tools get all of these right, we can trust them on the real Reddit accounts
%
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'results');
S = load(fullfile(outDir, 'detectorScores.mat'));
words = ["FAIL" "PASS"];
pf = @(ok) words(1 + ok);   %turns false/true into "FAIL"/"PASS"
%
%% V1: metricsAt on 8 accounts counted by hand
%scores and labels (1 = bot). with threshold 0.5:
%   flagged = scores >= 0.5 = accounts 1,2,3,5,6 ; bots = accounts 1,2,4,5
%   TP (bots flagged) = 1,2,5 -> 3   FP (humans flagged) = 3,6 -> 2
%   FN (bots missed) = 4 -> 1        TN (humans passed) = 7,8 -> 2
%so recall = 3/4, false-alarm rate = 2/4, precision = 3/5
sc = [0.9 0.8 0.7 0.3 0.6 0.55 0.2 0.1]';
yy = [1 1 0 1 1 0 0 0]';
m = metricsAt(sc, yy, 0.5);
ok1 = m.TP == 3 && m.FP == 2 && m.FN == 1 && m.TN == 2 && abs(m.recall - 0.75) < 1e-12 && ...
    abs(m.far - 0.5) < 1e-12 && abs(m.precision - 0.6) < 1e-12;
fprintf('V1 metricsAt on a hand-counted example: TP %d FP %d FN %d TN %d -> %s\n', m.TP, m.FP, m.FN, m.TN, pf(ok1));
%
%% V2: AUC by brute force. AUC = the chance a random bot outscores a random human (a tie counts half)
%we compare every bot with every human on the real test scores and count
b = S.botScores; h = S.humanScores;
wins = 0;
for i = 1:numel(b)
    wins = wins + sum(b(i) > h) + 0.5*sum(b(i) == h);
end
aucBrute = wins / (numel(b)*numel(h));
aucFast = aucScore([b; h], [ones(numel(b), 1); zeros(numel(h), 1)]);
ok2 = abs(aucBrute - aucFast) < 1e-12;
fprintf('V2 AUC: brute force %.6f, aucScore %.6f -> %s\n', aucBrute, aucFast, pf(ok2));
%
%% V3: extreme thresholds
yAll = [ones(numel(b), 1); zeros(numel(h), 1)];
m0 = metricsAt([b; h], yAll, 0);     %everyone is at or above 0
mBig = metricsAt([b; h], yAll, 1.1); %nobody reaches 1.1
ok3 = m0.recall == 1 && m0.far == 1 && mBig.recall == 0 && mBig.far == 0;
fprintf('V3 threshold 0: recall %.2f, false alarms %.2f; threshold 1.1: recall %.2f, false alarms %.2f -> %s\n', ...
    m0.recall, m0.far, mBig.recall, mBig.far, pf(ok3));
%
%% V4: the 5% threshold lets about 5% of the training humans' out-of-fold scores through
shareAbove = mean(S.oofLR(S.ytr == 0) > S.thr.t5);
ok4 = abs(shareAbove - 0.05) < 0.005;
fprintf('V4 share of training humans above t5: %.4f (target 0.05) -> %s\n', shareAbove, pf(ok4));
%
%% V5: synthetic data with a known AUC
%two classes of 2,000 accounts each, one feature: humans ~ Normal(0, 1), bots ~ Normal(1, 1)
%for two normals one standard deviation apart, theory says AUC = normcdf(1/sqrt(2)) = 0.7602
%we fit logistic regression on one sample and score a fresh sample, 100 times with different seeds
rng(6);
Rv = 100; aucSyn = zeros(Rv, 1);
for r = 1:Rv
    xTr = [randn(2000, 1) + 1; randn(2000, 1)]; yTr = [ones(2000, 1); zeros(2000, 1)];
    xTe = [randn(2000, 1) + 1; randn(2000, 1)];
    mdlS = fitglm(xTr, yTr, 'Distribution', 'binomial');
    aucSyn(r) = aucScore(predict(mdlS, xTe), yTr);
end
aucTheory = normcdf(1/sqrt(2));
ciSyn = mean(aucSyn) + [-1 1]*1.96*std(aucSyn)/sqrt(Rv);
ok5 = aucTheory >= ciSyn(1) && aucTheory <= ciSyn(2);
fprintf('V5 synthetic data: AUC %.4f, 95%% CI [%.4f, %.4f], theory %.4f -> %s\n', mean(aucSyn), ciSyn, aucTheory, pf(ok5));
%
%% V6: the bootstrap is centred on the real value
%resample the real test bots 2,000 times and recompute recall at t5; the average must be close to the real recall
rng(7);
Bv = 2000; recB = zeros(Bv, 1);
for k = 1:Bv
    bs = b(randi(numel(b), numel(b), 1));
    recB(k) = mean(bs >= S.thr.t5);
end
recReal = mean(b >= S.thr.t5);
ok6 = abs(mean(recB) - recReal) < 0.01;
fprintf('V6 bootstrap mean recall %.4f vs real %.4f -> %s\n', mean(recB), recReal, pf(ok6));
%
allOk = ok1 && ok2 && ok3 && ok4 && ok5 && ok6;
fprintf('\nall checks: %s\n', pf(allOk));
