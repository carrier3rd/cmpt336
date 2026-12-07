% Experiment 1: train three detectors on the training accounts and grade them on the test accounts
% Built on Ch 5 Part 2 slides 31-33 (logistic regression), 38 and 40 (metrics), 43 (kNN)
here = fileparts(mfilename('fullpath'));
D = loadRedditData(findDataFile(here));   % D = the prepared data
outDir = fullfile(here, '..', 'results'); if ~exist(outDir, 'dir'), mkdir(outDir); end   % outDir = the results folder
fprintf('training: %d accounts (%d bots), test: %d accounts (%d bots)\n', ...
    numel(D.ytr), sum(D.ytr), numel(D.yte), sum(D.yte));
mdl = fitglm(D.Xtr_s, D.ytr, 'Distribution', 'binomial');   % mdl = logistic regression fitted on the training accounts
pLR = predict(mdl, D.Xte_s);   % pLR = its score, P(bot), for each test account
rng(1);   % fix the random fold assignment
cvp = cvpartition(D.ytr, 'KFold', 5);   % cvp = the training accounts cut into 5 folds
oofLR = zeros(size(D.ytr));   % oofLR = out-of-fold scores: each training account scored by a model that did not see it
for f = 1:5   % f = which fold is held out
    m = fitglm(D.Xtr_s(training(cvp, f), :), D.ytr(training(cvp, f)), 'Distribution', 'binomial');
    oofLR(test(cvp, f)) = predict(m, D.Xtr_s(test(cvp, f), :));
end
ks = 1:2:25;   % ks = the numbers of neighbours to try
cvErr = zeros(size(ks));   % cvErr = cross-validation error for each k
for i = 1:numel(ks)
    m = fitcknn(D.Xtr_s, D.ytr, 'NumNeighbors', ks(i));
    rng(1);
    cv = crossval(m, 'KFold', 5);
    cvErr(i) = kfoldLoss(cv);
end
[~, best] = min(cvErr);   % best = position of the lowest error
bestK = ks(best);   % bestK = the k with the lowest error
knn = fitcknn(D.Xtr_s, D.ytr, 'NumNeighbors', bestK);   % knn = kNN fitted with that k
[~, sc] = predict(knn, D.Xte_s);
pKNN = sc(:, 2);   % pKNN = share of the k neighbours that are bots, for each test account
rng(1);
oofKNN = zeros(size(D.ytr));   % oofKNN = out-of-fold kNN scores for the training accounts
for f = 1:5
    m = fitcknn(D.Xtr_s(training(cvp, f), :), D.ytr(training(cvp, f)), 'NumNeighbors', bestK);
    [~, s] = predict(m, D.Xtr_s(test(cvp, f), :));
    oofKNN(test(cvp, f)) = s(:, 2);
end
figure;
plot(ks, cvErr, 'o-'); grid on;
title('kNN: 5-fold cross-validation error vs k'); xlabel('number of neighbours k'); ylabel('CV error (share misclassified)');
saveas(gcf, fullfile(outDir, 'exp1_knn_cv.png'));
pAge = -D.trueAgeTe; oofAge = -D.trueAgeTr;   % pAge, oofAge = age-rule scores: younger account = higher score
names = ["logistic regression"; sprintf("kNN (k = %d)", bestK); "account-age rule"];   % names = the three detectors
testScores = {pLR, pKNN, pAge};   % testScores = each detector's test scores
oofScores = {oofLR, oofKNN, oofAge};   % oofScores = each detector's out-of-fold training scores
targets = [0.01 0.05];   % targets = the false-alarm budgets (1% and 5%)
rows = [];   % rows = one row of results per detector
for j = 1:3
    ctl = oofScores{j}(D.ytr == 0);   % ctl = out-of-fold scores of the ordinary training accounts
    row = [aucScore(testScores{j}, D.yte)];   % row starts with the detector's AUC on the test accounts
    for a = targets
        t = prctile(ctl, 100*(1 - a));   % t = threshold that only a share a of ordinary training accounts beat
        mt = metricsAt(testScores{j}, D.yte, t + eps(t));   % mt = metrics on the test accounts, flagging scores strictly above t
        row = [row, mt.recall, mt.far, mt.precision]; %#ok<AGROW>
    end
    rows = [rows; row]; %#ok<AGROW>
end
% R1 = the comparison table
R1 = array2table(rows, 'VariableNames', {'AUC', 'recall_at1', 'FAR_at1', 'precision_at1', ...
    'recall_at5', 'FAR_at5', 'precision_at5'}, 'RowNames', cellstr(names));
disp(R1);
writetable(R1, fullfile(outDir, 'exp1_detectors.csv'), 'WriteRowNames', true);
B = 10000;   % B = number of bootstrap resamples
rng(2);
bootAUC = zeros(B, 1); bootRec = zeros(B, 1);   % bootAUC, bootRec = AUC and recall from each resample
t5 = prctile(oofLR(D.ytr == 0), 95);   % t5 = the logistic regression's threshold for a 5% false-alarm budget
iB = find(D.yte == 1); iH = find(D.yte == 0);   % iB, iH = row numbers of the test bots and test humans
for b = 1:B
    s = [iB(randi(numel(iB), numel(iB), 1)); iH(randi(numel(iH), numel(iH), 1))];   % s = a resampled test set: bots and humans drawn with replacement
    bootAUC(b) = aucScore(pLR(s), D.yte(s));
    mb = metricsAt(pLR(s), D.yte(s), t5 + eps(t5));
    bootRec(b) = mb.recall;
end
ciAUC = prctile(bootAUC, [2.5 97.5]); ciRec = prctile(bootRec, [2.5 97.5]);   % ciAUC, ciRec = the middle 95% of the resampled values
fprintf('logistic regression: AUC %.3f (95%% CI %.3f-%.3f), recall at the 5%% target %.3f (95%% CI %.3f-%.3f)\n', ...
    R1.AUC(1), ciAUC, R1.recall_at5(1), ciRec);
t = 0.05:0.05:0.95;   % t = thresholds to sweep, 0.05 to 0.95
prec = zeros(size(t)); rec = zeros(size(t));   % prec, rec = precision and recall at each threshold
for i = 1:numel(t)
    mt = metricsAt(pLR, D.yte, t(i));
    prec(i) = mt.precision; rec(i) = mt.recall;
end
% chart: recall and precision against the threshold (slide 40)
figure;
plot(t, rec, 'o-', t, prec, 's-'); grid on;
title('Logistic regression on the test accounts'); xlabel('threshold on P(bot)'); ylabel('rate (fraction)');
legend('recall', 'precision', 'Location', 'best');
saveas(gcf, fullfile(outDir, 'exp1_threshold_sweep.png'));
% chart: the confusion matrix at t5 (slide 38)
figure;
confusionchart(D.yte, double(pLR >= t5 + eps(t5)), 'RowSummary', 'row-normalized');
title(sprintf('Logistic regression at the 5%% false-alarm threshold (t = %.3f)', t5));
saveas(gcf, fullfile(outDir, 'exp1_confusion.png'));
botScores = pLR(D.yte == 1);   % botScores = the test bots' scores
humanScores = pLR(D.yte == 0);   % humanScores = the test humans' scores
thr = struct('t1', prctile(oofLR(D.ytr == 0), 99), 't5', t5);   % thr = the 1% and 5% thresholds
ytr = D.ytr;
% saved for the checks and Experiment 2
save(fullfile(outDir, 'detectorScores.mat'), 'botScores', 'humanScores', 'thr', 'mdl', 'oofLR', 'ytr');
fprintf('saved %d bot and %d human test scores for the later experiments\n', numel(botScores), numel(humanScores));
