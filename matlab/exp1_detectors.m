% Experiment 1: which detector separates bots from ordinary accounts best?
%trains three detectors on the real training accounts and scores them on the
%test accounts, which they never saw:
%   logistic regression (chapter 5 part 2, slides 31-33: fitglm + predict)
%   k-nearest neighbours with k chosen by 5-fold cross-validation (slide 43)
%   a simple rule: the younger the account, the more suspicious
%thresholds are NOT picked on the test set. they come from out-of-fold scores
%of the training controls, so "1% false alarms" is a target set before the
%test accounts are looked at
%outputs: results/exp1_*.csv, figures, and results/detectorScores.mat, which
%every later experiment loads (the fitted model, its scores and thresholds)
%no clear/clc/close all here: main.m clears once at the start, so every step's output and figures stay
%
% IN PLAIN WORDS
%this step builds the bot detector, using only real data
%a detector looks at an account's habits and gives it a score: higher = more
%likely a bot. we try three kinds and grade them on accounts they never saw:
%   logistic regression: adds up the account's features with learned weights
%     and squeezes the total into a number between 0 and 1, read as P(bot)
%   kNN (k nearest neighbours): finds the k most similar training accounts;
%     the score is the share of them that are bots
%   the age rule: younger account = more suspicious, no learning at all
%result: logistic regression wins (AUC 0.852; it catches 57% of bots while
%flagging about 10% of ordinary test accounts), so it is the detector the later experiments use
%main runs this first; every later step loads the file it saves
%
%find the data, prepare it (loadRedditData), and make the results folder if
%it does not exist yet
here = fileparts(mfilename('fullpath'));
D = loadRedditData(findDataFile(here));
outDir = fullfile(here, '..', 'results'); if ~exist(outDir, 'dir'), mkdir(outDir); end
%print the group sizes (real run: 2,336 training with 114 bots; 668 test with 190)
fprintf('training: %d accounts (%d bots), test: %d accounts (%d bots)\n', ...
    numel(D.ytr), sum(D.ytr), numel(D.yte), sum(D.yte));

%% 1. logistic regression (slide 32), and its out-of-fold training scores
%fitglm with 'binomial' = fit a logistic regression: learn one weight per
%feature from the training accounts and their labels
mdl = fitglm(D.Xtr_s, D.ytr, 'Distribution', 'binomial');
pLR = predict(mdl, D.Xte_s); %P(bot) for every test account (slide 33)

%cross-validation: cut the training accounts into 5 equal parts ("folds"),
%train on 4, score the 5th, and repeat so every part gets scored once.
%"out-of-fold" scores are those: each account scored by a model that never saw
%it. rng(1) fixes the random cut so a rerun gives the same folds
rng(1);
cvp = cvpartition(D.ytr, 'KFold', 5); %stratified: each fold keeps the bot share
oofLR = zeros(size(D.ytr)); %every training account scored by a model that
%did not see it, which is what a new account would get
for f = 1:5
    m = fitglm(D.Xtr_s(training(cvp, f), :), D.ytr(training(cvp, f)), 'Distribution', 'binomial');
    oofLR(test(cvp, f)) = predict(m, D.Xtr_s(test(cvp, f), :));
end

%% 2. kNN with k chosen by 5-fold cross-validation (slide 43)
%try k = 1, 3, 5, ..., 25 neighbours; for each, measure the cross-validation
%error (the share of training accounts it gets wrong when scored out-of-fold)
ks = 1:2:25;
cvErr = zeros(size(ks));
for i = 1:numel(ks)
    m = fitcknn(D.Xtr_s, D.ytr, 'NumNeighbors', ks(i));
    rng(1);
    cv = crossval(m, 'KFold', 5);
    cvErr(i) = kfoldLoss(cv); %share misclassified
end
%keep the k with the lowest error (k = 5 in the real run, error about 0.042),
%then refit on all training accounts with that k and score the test accounts
[~, best] = min(cvErr);
bestK = ks(best);
knn = fitcknn(D.Xtr_s, D.ytr, 'NumNeighbors', bestK);
[~, sc] = predict(knn, D.Xte_s);
pKNN = sc(:, 2); %the share of the k neighbours that are bots
%out-of-fold kNN scores on the training accounts, using the same 5 folds as
%the logistic regression, for setting kNN's thresholds in section 4
rng(1);
oofKNN = zeros(size(D.ytr));
for f = 1:5
    m = fitcknn(D.Xtr_s(training(cvp, f), :), D.ytr(training(cvp, f)), 'NumNeighbors', bestK);
    [~, s] = predict(m, D.Xtr_s(test(cvp, f), :));
    oofKNN(test(cvp, f)) = s(:, 2);
end
%plot the error for each k and save the picture
figure;
plot(ks, cvErr, 'o-'); grid on;
title('kNN: 5-fold cross-validation error vs k'); xlabel('number of neighbours k'); ylabel('CV error (share misclassified)');
saveas(gcf, fullfile(outDir, 'exp1_knn_cv.png'));

%% 3. the age rule: a younger account gets a higher score
%the minus sign is NOT scaling: this rule has no weights, it only ranks
%accounts by age, so scale does not matter. negating just flips the order so
%young accounts score high, like the other detectors (higher = more suspicious),
%and the same threshold and AUC code works for all three. the models that DO
%have weights/distances use true_age standardized, as one of their 34 features
%(loadRedditData). the rule uses raw days and needs no training, so its
%"out-of-fold" training scores are just the negated training ages
pAge = -D.trueAgeTe; oofAge = -D.trueAgeTr;

%% 4. the comparison table, thresholds from the training controls
%("controls" = the ordinary, non-bot accounts)
%for each detector: its AUC on the test accounts, then at each false-alarm
%target (1% and 5%) its recall, false-alarm rate and precision
%(recall = share of bots flagged; false-alarm rate = share of ordinary users
%flagged; precision = share of flagged accounts that are bots)
names = ["logistic regression"; sprintf("kNN (k = %d)", bestK); "account-age rule"];
testScores = {pLR, pKNN, pAge};
oofScores = {oofLR, oofKNN, oofAge};
targets = [0.01 0.05]; %the false alarm rates the thresholds aim for
rows = [];
for j = 1:3
    %this detector's out-of-fold scores for the ordinary training accounts only
    ctl = oofScores{j}(D.ytr == 0);
    row = [aucScore(testScores{j}, D.yte)];
    for a = targets
        %prctile(x, 95) = the value that 95% of x is below (the 95th percentile)
        t = prctile(ctl, 100*(1 - a)); %the score that only a% of training
        %controls beat
        %eps(t) is the tiniest step above t, so "at or above t + eps" = "above t"
        mt = metricsAt(testScores{j}, D.yte, t + eps(t)); %flag strictly above
        row = [row, mt.recall, mt.far, mt.precision]; %#ok<AGROW>
    end
    rows = [rows; row]; %#ok<AGROW>
end
%turn the numbers into a labelled table, show it, and save it as a CSV
%(real run: logistic AUC 0.852, kNN 0.728, age rule 0.578)
R1 = array2table(rows, 'VariableNames', {'AUC', 'recall_at1', 'FAR_at1', 'precision_at1', ...
    'recall_at5', 'FAR_at5', 'precision_at5'}, 'RowNames', cellstr(names));
disp(R1);
writetable(R1, fullfile(outDir, 'exp1_detectors.csv'), 'WriteRowNames', true);

%% 5. uncertainty: bootstrap the test accounts (chapter 3, replications + 95% CI)
%the bootstrap: we only have one test set, so we make B = 10,000 pretend test sets
%by drawing accounts from it at random WITH replacement (the same account can be
%drawn twice), score each one, and see how much AUC and recall move. the middle
%95% of those 10,000 values is the 95% confidence interval (the 4e idea in the
%code-from-slides notes: the chapter 3 slide 76 replication CI, by resampling)
B = 10000;   %bootstrap resamples (raised from 2,000 on Dec 3: more resamples = steadier interval ends)
rng(2);
bootAUC = zeros(B, 1); bootRec = zeros(B, 1);
%t5: the logistic threshold for the 5% false-alarm target (0.141 in the real run)
t5 = prctile(oofLR(D.ytr == 0), 95);
iB = find(D.yte == 1); iH = find(D.yte == 0);
for b = 1:B %resample bots and humans separately so every sample keeps both
    s = [iB(randi(numel(iB), numel(iB), 1)); iH(randi(numel(iH), numel(iH), 1))];
    bootAUC(b) = aucScore(pLR(s), D.yte(s));
    mb = metricsAt(pLR(s), D.yte(s), t5 + eps(t5));
    bootRec(b) = mb.recall;
end
%the 2.5th and 97.5th percentiles cut off the outer 5% (Dec 6 run: AUC 0.819-0.882,
%recall 0.500-0.642)
ciAUC = prctile(bootAUC, [2.5 97.5]); ciRec = prctile(bootRec, [2.5 97.5]);
fprintf('logistic regression: AUC %.3f (95%% CI %.3f-%.3f), recall at the 5%% target %.3f (95%% CI %.3f-%.3f)\n', ...
    R1.AUC(1), ciAUC, R1.recall_at5(1), ciRec);

%% 6. precision and recall against the threshold (slide 40), and a confusion chart (slide 38)
%slide the threshold from 0.05 to 0.95: a higher threshold flags fewer accounts,
%so recall falls (about 0.77 down to 0.04) and precision rises (to about 0.85)
t = 0.05:0.05:0.95;
prec = zeros(size(t)); rec = zeros(size(t));
for i = 1:numel(t)
    mt = metricsAt(pLR, D.yte, t(i));
    prec(i) = mt.precision; rec(i) = mt.recall;
end
figure;
plot(t, rec, 'o-', t, prec, 's-'); grid on;
title('Logistic regression on the test accounts'); xlabel('threshold on P(bot)'); ylabel('rate (fraction)');
legend('recall', 'precision', 'Location', 'best');
saveas(gcf, fullfile(outDir, 'exp1_threshold_sweep.png'));
%the confusion chart: the four boxes (caught, missed, false alarms, correctly
%passed) at t5. real run: 109 bots caught, 81 missed, 47 humans flagged, 431 passed
figure;
confusionchart(D.yte, double(pLR >= t5 + eps(t5)), 'RowSummary', 'row-normalized');
title(sprintf('Logistic regression at the 5%% false-alarm threshold (t = %.3f)', t5));
saveas(gcf, fullfile(outDir, 'exp1_confusion.png'));

%% 7. what the later experiments need: the real score of every test account by class
%split the logistic test scores into bots (190) and humans (478), keep both
%thresholds (t1 for 1% false alarms, t5 for 5%) and the fitted model, and save
%them in one file for every later step
botScores = pLR(D.yte == 1);
humanScores = pLR(D.yte == 0);
thr = struct('t1', prctile(oofLR(D.ytr == 0), 99), 't5', t5);
%also saved for exp3: the out-of-fold training scores (each training account scored by a model that never
%saw it) and the training labels, so exp3 can choose thresholds without touching the test set
ytr = D.ytr;
save(fullfile(outDir, 'detectorScores.mat'), 'botScores', 'humanScores', 'thr', 'mdl', 'oofLR', 'ytr');
fprintf('saved %d bot and %d human test scores for the later experiments\n', numel(botScores), numel(humanScores));
