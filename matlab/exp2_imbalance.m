% Experiment 2: class imbalance (Ch 3 slide 34; Ch 4 P1 Ex 10; Ch 4 P2 Ex 49)
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'results');
S = load(fullfile(outDir, 'detectorScores.mat'));   % scores from exp1
t = S.thr.t5;   % threshold
shares = [0.005 0.01 0.02 0.03 0.05 0.075 0.10 0.15 0.20 0.28];   % bot shares
N = 1000; R = 500; seed0 = 2000;   % community size, replications, first seed
TPR = mean(S.botScores >= t);   % recall
FPR = mean(S.humanScores >= t);   % false-alarm rate
prec = zeros(R, numel(shares)); rec = prec; far = prec; f1 = prec; acc = prec;
for j = 1:numel(shares)
    nB = round(shares(j)*N); nH = N - nB;   % bots, humans
    for r = 1:R
        rng(seed0 + r);   % common random numbers
        sB = S.botScores(randi(numel(S.botScores), nB, 1));   % bot scores, with replacement
        sH = S.humanScores(randi(numel(S.humanScores), nH, 1));   % human scores
        scores = [sB; sH];
        y = [ones(nB, 1); zeros(nH, 1)];   % true labels
        m = metricsAt(scores, y, t);
        prec(r, j) = m.precision; rec(r, j) = m.recall; far(r, j) = m.far;
        f1(r, j) = m.F1; acc(r, j) = m.accuracy;
    end
end
ci = @(M) 1.96*std(M)/sqrt(R);   % 95% CI half-width
bayes = shares*TPR ./ (shares*TPR + (1 - shares)*FPR);   % Bayes' rule
allHuman = 1 - shares;   % accuracy of calling everyone human
T = table(100*shares', mean(prec)', ci(prec)', bayes', mean(rec)', mean(far)', mean(f1)', mean(acc)', allHuman', ...
    'VariableNames', {'botSharePct', 'precision', 'precision_ci95', 'precisionBayes', 'recall', 'falseAlarmRate', ...
    'F1', 'accuracy', 'accuracyAllHuman'});
disp(T);
writetable(T, fullfile(outDir, 'exp2_imbalance.csv'));
fprintf('largest gap between simulated precision and Bayes'' rule: %.4f\n', max(abs(mean(prec) - bayes)));
mP = mean(prec);
figure;
plot(100*shares, mP, 'o-'); hold on
plot([100*shares NaN 100*shares], [mP - ci(prec) NaN mP + ci(prec)], '--');
plot(100*shares, bayes, 'x:');
title('Precision: share of flagged accounts that are really bots');
xlabel('bot share of the community (%)'); ylabel('precision'); grid on
legend('simulated', 'simulated 95% CI', 'Bayes'' rule', 'Location', 'southeast');
saveas(gcf, fullfile(outDir, 'exp2_precision.png'));
figure;
plot(100*shares, mean(acc), 'o-', 100*shares, allHuman, 's--'); grid on
title('Accuracy is misleading when bots are rare');
xlabel('bot share of the community (%)'); ylabel('accuracy (share labelled correctly)');
legend('detector', 'calling everyone human', 'Location', 'southwest');
saveas(gcf, fullfile(outDir, 'exp2_accuracy.png'));
