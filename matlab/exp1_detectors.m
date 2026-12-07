% Experiment 1: train and compare three detectors (Ch 5 P2, slides 31-33, 38, 40, 43)
here = fileparts(mfilename('fullpath'));
D = loadRedditData(findDataFile(here));
outDir = fullfile(here, '..', 'results'); if ~exist(outDir, 'dir'), mkdir(outDir); end
fprintf('training: %d accounts (%d bots), test: %d accounts (%d bots)\n', ...
    numel(D.ytr), sum(D.ytr), numel(D.yte), sum(D.yte));
% logistic regression
mdl = fitglm(D.Xtr_s, D.ytr, 'Distribution', 'binomial');
pLR = predict(mdl, D.Xte_s);   % test scores
rng(1);
cvp = cvpartition(D.ytr, 'KFold', 5);   % 5 folds
oofLR = zeros(size(D.ytr));   % out-of-fold training scores
for f = 1:5
    m = fitglm(D.Xtr_s(training(cvp, f), :), D.ytr(training(cvp, f)), 'Distribution', 'binomial');
    oofLR(test(cvp, f)) = predict(m, D.Xtr_s(test(cvp, f), :));
end
% kNN, k chosen by cross-validation
ks = 1:2:25;
cvErr = zeros(size(ks));   % CV error per k
for i = 1:numel(ks)
    m = fitcknn(D.Xtr_s, D.ytr, 'NumNeighbors', ks(i));
    rng(1);
    cv = crossval(m, 'KFold', 5);
    cvErr(i) = kfoldLoss(cv);
end
[~, best] = min(cvErr);
bestK = ks(best);   % best k
knn = fitcknn(D.Xtr_s, D.ytr, 'NumNeighbors', bestK);
[~, sc] = predict(knn, D.Xte_s);
pKNN = sc(:, 2);   % test scores
rng(1);
oofKNN = zeros(size(D.ytr));   % out-of-fold training scores
for f = 1:5
    m = fitcknn(D.Xtr_s(training(cvp, f), :), D.ytr(training(cvp, f)), 'NumNeighbors', bestK);
    [~, s] = predict(m, D.Xtr_s(test(cvp, f), :));
    oofKNN(test(cvp, f)) = s(:, 2);
end
figure;
plot(ks, cvErr, 'o-'); grid on;
title('kNN: 5-fold cross-validation error vs k'); xlabel('number of neighbours k'); ylabel('CV error (share misclassified)');
saveas(gcf, fullfile(outDir, 'exp1_knn_cv.png'));
% age rule: younger = higher score
pAge = -D.trueAgeTe; oofAge = -D.trueAgeTr;
names = ["logistic regression"; sprintf("kNN (k = %d)", bestK); "account-age rule"];
testScores = {pLR, pKNN, pAge};
oofScores = {oofLR, oofKNN, oofAge};
targets = [0.01 0.05];   % false-alarm targets
rows = [];
for j = 1:3
    ctl = oofScores{j}(D.ytr == 0);   % ordinary training accounts
    row = [aucScore(testScores{j}, D.yte)];
    for a = targets
        t = prctile(ctl, 100*(1 - a));   % threshold
        mt = metricsAt(testScores{j}, D.yte, t + eps(t));
        row = [row, mt.recall, mt.far, mt.precision]; %#ok<AGROW>
    end
    rows = [rows; row]; %#ok<AGROW>
end
R1 = array2table(rows, 'VariableNames', {'AUC', 'recall_at1', 'FAR_at1', 'precision_at1', ...
    'recall_at5', 'FAR_at5', 'precision_at5'}, 'RowNames', cellstr(names));
disp(R1);
writetable(R1, fullfile(outDir, 'exp1_detectors.csv'), 'WriteRowNames', true);
% bootstrap confidence intervals
B = 10000;
rng(2);
bootAUC = zeros(B, 1); bootRec = zeros(B, 1);
t5 = prctile(oofLR(D.ytr == 0), 95);   % 5% threshold
iB = find(D.yte == 1); iH = find(D.yte == 0);   % test bots, test humans
for b = 1:B
    s = [iB(randi(numel(iB), numel(iB), 1)); iH(randi(numel(iH), numel(iH), 1))];   % resample
    bootAUC(b) = aucScore(pLR(s), D.yte(s));
    mb = metricsAt(pLR(s), D.yte(s), t5 + eps(t5));
    bootRec(b) = mb.recall;
end
ciAUC = prctile(bootAUC, [2.5 97.5]); ciRec = prctile(bootRec, [2.5 97.5]);   % 95% CI
fprintf('logistic regression: AUC %.3f (95%% CI %.3f-%.3f), recall at the 5%% target %.3f (95%% CI %.3f-%.3f)\n', ...
    R1.AUC(1), ciAUC, R1.recall_at5(1), ciRec);
% threshold sweep and confusion chart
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
figure;
confusionchart(D.yte, double(pLR >= t5 + eps(t5)), 'RowSummary', 'row-normalized');
title(sprintf('Logistic regression at the 5%% false-alarm threshold (t = %.3f)', t5));
saveas(gcf, fullfile(outDir, 'exp1_confusion.png'));
% saved for the checks and exp2
botScores = pLR(D.yte == 1);
humanScores = pLR(D.yte == 0);
thr = struct('t1', prctile(oofLR(D.ytr == 0), 99), 't5', t5);
ytr = D.ytr;
save(fullfile(outDir, 'detectorScores.mat'), 'botScores', 'humanScores', 'thr', 'mdl', 'oofLR', 'ytr');
fprintf('saved %d bot and %d human test scores for the later experiments\n', numel(botScores), numel(humanScores));
