% Experiment 2: class imbalance. The detector stays fixed; the share of bots changes
% Built on Ch 3 slide 34 (Bayes' rule), Ch 4 Part 1 Example 10 (bootstrap), Ch 4 Part 2 Example 49 (common random numbers)
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'results');
S = load(fullfile(outDir, 'detectorScores.mat'));   % S = the real test scores and thresholds saved by exp1
t = S.thr.t5;   % t = the threshold for a 5% false-alarm budget
shares = [0.005 0.01 0.02 0.03 0.05 0.075 0.10 0.15 0.20 0.28];   % shares = the bot shares to try
N = 1000; R = 500; seed0 = 2000;   % N = accounts per community, R = replications, seed0 = first seed
TPR = mean(S.botScores >= t);   % TPR = share of real bots at or above t (recall)
FPR = mean(S.humanScores >= t);   % FPR = share of real humans at or above t (false-alarm rate)
prec = zeros(R, numel(shares)); rec = prec; far = prec; f1 = prec; acc = prec;   % result tables: one row per replication, one column per bot share
for j = 1:numel(shares)   % j = which bot share
    nB = round(shares(j)*N); nH = N - nB;   % nB = bots in the community, nH = humans
    for r = 1:R   % r = which replication
        rng(seed0 + r);   % same seed for every bot share (common random numbers)
        sB = S.botScores(randi(numel(S.botScores), nB, 1));   % sB = nB real bot scores drawn at random, with replacement
        sH = S.humanScores(randi(numel(S.humanScores), nH, 1));   % sH = nH real human scores drawn the same way
        scores = [sB; sH];   % scores = the whole community's scores
        y = [ones(nB, 1); zeros(nH, 1)];   % y = the true labels (1 = bot, 0 = human)
        m = metricsAt(scores, y, t);   % m = the metrics for this community
        prec(r, j) = m.precision; rec(r, j) = m.recall; far(r, j) = m.far;
        f1(r, j) = m.F1; acc(r, j) = m.accuracy;
    end
end
ci = @(M) 1.96*std(M)/sqrt(R);   % ci = half-width of the 95% confidence interval
bayes = shares*TPR ./ (shares*TPR + (1 - shares)*FPR);   % bayes = precision predicted by Bayes' rule
allHuman = 1 - shares;   % allHuman = accuracy of calling everyone human
% T = the results table, one row per bot share
T = table(100*shares', mean(prec)', ci(prec)', bayes', mean(rec)', mean(far)', mean(f1)', mean(acc)', allHuman', ...
    'VariableNames', {'botSharePct', 'precision', 'precision_ci95', 'precisionBayes', 'recall', 'falseAlarmRate', ...
    'F1', 'accuracy', 'accuracyAllHuman'});
disp(T);
writetable(T, fullfile(outDir, 'exp2_imbalance.csv'));
fprintf('largest gap between simulated precision and Bayes'' rule: %.4f\n', max(abs(mean(prec) - bayes)));
mP = mean(prec);   % mP = mean simulated precision at each bot share
% chart 1: simulated precision, its 95% interval and Bayes' rule
figure;
plot(100*shares, mP, 'o-'); hold on
plot([100*shares NaN 100*shares], [mP - ci(prec) NaN mP + ci(prec)], '--');
plot(100*shares, bayes, 'x:');
title('Precision: share of flagged accounts that are really bots');
xlabel('bot share of the community (%)'); ylabel('precision'); grid on
legend('simulated', 'simulated 95% CI', 'Bayes'' rule', 'Location', 'southeast');
saveas(gcf, fullfile(outDir, 'exp2_precision.png'));
% chart 2: the detector's accuracy against calling everyone human
figure;
plot(100*shares, mean(acc), 'o-', 100*shares, allHuman, 's--'); grid on
title('Accuracy is misleading when bots are rare');
xlabel('bot share of the community (%)'); ylabel('accuracy (share labelled correctly)');
legend('detector', 'calling everyone human', 'Location', 'southwest');
saveas(gcf, fullfile(outDir, 'exp2_accuracy.png'));
