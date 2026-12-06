% Experiment 2: class imbalance. what happens to the detector's numbers when bots are rare or common?
%the detector (logistic regression and its 5% false-alarm threshold, both from exp1) stays fixed. we build
%simulated communities of 1,000 accounts with a chosen bot share, drawing real test accounts at random
%(with replacement) from the right class: the bootstrap idea from chapter 4 part 1, example 10
%500 replications per bot share (raised from 30 on Dec 3, the owner wanted a lot of data: 500 x 1,000 =
%500,000 simulated accounts per bot share), with the SAME seeds for every share (common random numbers, chapter 4 part 2,
%example 49), and a 95% confidence interval mean +- 1.96*s/sqrt(R) (chapter 3, slide 76)
%validation: precision must follow Bayes' rule (chapter 3, slide 34)
%outputs: results/exp2_imbalance.csv, exp2_precision.png, exp2_accuracy.png
%no clear/clc/close all here: main.m clears once at the start
%
% IN PLAIN WORDS
%"class imbalance" means one kind of account is much rarer than the other. bots are rare: about 5% of accounts.
%the detector itself does not change with the bot share: it still catches the same share of bots (recall) and
%wrongly flags the same share of humans (false-alarm rate). but PRECISION, the share of flagged accounts that are
%really bots, changes a lot: when bots are rare, most flags land on humans, because there are so many more humans
%to make mistakes on. this is Bayes' rule, and the simulation must agree with it
%we also show why ACCURACY (share of all accounts labelled correctly) is a misleading grade here: at a 1% bot
%share, a "detector" that calls everyone human is 99% accurate and catches no bots at all
%
%load the fixed detector's real test scores and its 5% threshold, saved by exp1
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'results');
S = load(fullfile(outDir, 'detectorScores.mat'));
t = S.thr.t5;
%
%the experiment's settings: bot shares to try (the last one, 28%, is the share in the real test set),
%accounts per simulated community, replications, and the first seed (0.5% added at the rare end)
shares = [0.005 0.01 0.02 0.03 0.05 0.075 0.10 0.15 0.20 0.28];
N = 1000; R = 500; seed0 = 2000;
%
%Bayes' rule needs the detector's two error rates, measured once on ALL the real test accounts:
%   TPR (true positive rate = recall): share of real bots scoring at or above t
%   FPR (false positive rate = false-alarm rate): share of real humans scoring at or above t
TPR = mean(S.botScores >= t);
FPR = mean(S.humanScores >= t);
%
%one row per replication and bot share for each measure
prec = zeros(R, numel(shares)); rec = prec; far = prec; f1 = prec; acc = prec;
for j = 1:numel(shares)
    nB = round(shares(j)*N); nH = N - nB;   %how many bots and humans in this community
    for r = 1:R
        rng(seed0 + r);                     %same seed for every share: common random numbers
        %draw real test scores at random, with replacement, from each class (bootstrap)
        sB = S.botScores(randi(numel(S.botScores), nB, 1));
        sH = S.humanScores(randi(numel(S.humanScores), nH, 1));
        scores = [sB; sH];
        y = [ones(nB, 1); zeros(nH, 1)];    %1 = bot, 0 = human
        m = metricsAt(scores, y, t);        %flag everyone at or above the threshold, then count
        prec(r, j) = m.precision; rec(r, j) = m.recall; far(r, j) = m.far;
        f1(r, j) = m.F1; acc(r, j) = m.accuracy;
    end
end
%
%summaries: the mean over the 500 replications and the half-width of its 95% confidence interval
ci = @(M) 1.96*std(M)/sqrt(R);
bayes = shares*TPR ./ (shares*TPR + (1 - shares)*FPR);   %Bayes' rule: P(bot | flagged)
allHuman = 1 - shares;                                   %accuracy of calling everyone human
T = table(100*shares', mean(prec)', ci(prec)', bayes', mean(rec)', mean(far)', mean(f1)', mean(acc)', allHuman', ...
    'VariableNames', {'botSharePct', 'precision', 'precision_ci95', 'precisionBayes', 'recall', 'falseAlarmRate', ...
    'F1', 'accuracy', 'accuracyAllHuman'});
disp(T);
writetable(T, fullfile(outDir, 'exp2_imbalance.csv'));
fprintf('largest gap between simulated precision and Bayes'' rule: %.4f\n', max(abs(mean(prec) - bayes)));
%
%graph 1: precision against the bot share; simulation (circles) with its 95% interval (dashed, one line with
%a gap between the lower and upper bound) and Bayes' rule (crosses). they should sit on top of each other
mP = mean(prec);
figure;
plot(100*shares, mP, 'o-'); hold on
plot([100*shares NaN 100*shares], [mP - ci(prec) NaN mP + ci(prec)], '--');
plot(100*shares, bayes, 'x:');
title('Precision: share of flagged accounts that are really bots');
xlabel('bot share of the community (%)'); ylabel('precision'); grid on
legend('simulated', 'simulated 95% CI', 'Bayes'' rule', 'Location', 'southeast');
saveas(gcf, fullfile(outDir, 'exp2_precision.png'));
%
%graph 2: why accuracy misleads. the detector's accuracy against the accuracy of calling everyone human
figure;
plot(100*shares, mean(acc), 'o-', 100*shares, allHuman, 's--'); grid on
title('Accuracy is misleading when bots are rare');
xlabel('bot share of the community (%)'); ylabel('accuracy (share labelled correctly)');
legend('detector', 'calling everyone human', 'Location', 'southwest');
saveas(gcf, fullfile(outDir, 'exp2_accuracy.png'));
