% Experiment 3: where should the threshold go? false alarms against missed bots
%policies compared, all chosen on TRAINING data only (out-of-fold scores saved by exp1, never the test set):
%   three false-alarm targets: 1%, 5% and 10% of humans flagged
%   four cost-based thresholds: a missed bot costs k times a false alarm, k = 1, 5, 10 or 20; the threshold is
%   the one with the lowest expected cost on the training scores (chapter 5 part 2, cost-based thresholds)
%each policy is then run on 500 simulated communities of 1,000 accounts at a 5% bot share, drawn from the real
%test accounts (bootstrap, as in exp2), with the same seeds for every policy (common random numbers)
%outputs: results/exp3_thresholds.csv, exp3_errors.png, exp3_cost.png
%no clear/clc/close all here: main.m clears once at the start
%
% IN PLAIN WORDS
%every threshold trades two mistakes: a MISSED BOT (it gets through) and a FALSE ALARM (a human gets flagged and
%a moderator wastes time on them). a lower threshold misses fewer bots and raises more false alarms
%there is no single right answer: it depends on how much worse a missed bot is than a false alarm. so we try
%two ways of choosing: (1) "flag at most x% of humans", and (2) "a missed bot costs k false alarms; pick the
%threshold with the lowest total cost". then we count both mistakes per 1,000 accounts for each policy
%
%load the out-of-fold training scores and labels (to choose thresholds) and the test scores (to judge them)
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'results');
S = load(fullfile(outDir, 'detectorScores.mat'));
oofB = S.oofLR(S.ytr == 1);   %training bots' out-of-fold scores
oofH = S.oofLR(S.ytr == 0);   %training humans' out-of-fold scores
pi0 = 0.05; N = 1000; R = 500; seed0 = 3000;   %R raised from 30 on Dec 3 (500,000 simulated accounts)
%
%policy 1: false-alarm targets. the threshold is the (1 - target) percentile of the training humans' scores,
%so that share of humans scores above it (the same method exp1 uses for its 1% and 5% thresholds)
targets = [0.01 0.05 0.10];
tFA = prctile(oofH, 100*(1 - targets));
%
%policy 2: cost-based. for every candidate threshold, the expected cost per 1,000 accounts at a 5% bot share is
%   1000 * ( pi0*(share of bots missed)*k  +  (1 - pi0)*(share of humans flagged)*1 )
%and we keep the threshold with the lowest cost
ks = [1 5 10 20];
tGrid = 0:0.001:1;   %candidate thresholds (not called grid: that name is MATLAB's grid on/off command)
missB = zeros(size(tGrid)); flagH = zeros(size(tGrid));
for i = 1:numel(tGrid)
    missB(i) = mean(oofB < tGrid(i));     %bots below the bar are missed
    flagH(i) = mean(oofH >= tGrid(i));    %humans at or above the bar are false alarms
end
tCost = zeros(size(ks));
for i = 1:numel(ks)
    cost = 1000*(pi0*missB*ks(i) + (1 - pi0)*flagH);
    [~, best] = min(cost);
    tCost(i) = tGrid(best);
end
%
%all seven policies in one list
tAll = [tFA, tCost];
%short names, so they fit under the bars: "FA 5%" = the 5% false-alarm target, "k=10" = the cost-based
%threshold when a missed bot costs 10 false alarms
names = ["FA 1%", "FA 5%", "FA 10%", "k=1", "k=5", "k=10", "k=20"];
%
%judge every policy on 500 simulated communities drawn from the real test scores
nB = round(pi0*N); nH = N - nB;
missed = zeros(R, numel(tAll)); falseAl = missed;
for r = 1:R
    rng(seed0 + r);   %same communities for every policy: common random numbers
    sB = S.botScores(randi(numel(S.botScores), nB, 1));
    sH = S.humanScores(randi(numel(S.humanScores), nH, 1));
    for i = 1:numel(tAll)
        missed(r, i) = sum(sB < tAll(i));     %bots that got through
        falseAl(r, i) = sum(sH >= tAll(i));   %humans flagged
    end
end
ci = @(M) 1.96*std(M)/sqrt(R);
T = table(names', tAll', mean(missed)', ci(missed)', mean(falseAl)', ci(falseAl)', ...
    'VariableNames', {'policy', 'threshold', 'missedBotsPer1000', 'missed_ci95', 'falseAlarmsPer1000', 'falseAlarms_ci95'});
%the total cost of each policy under each k, so every policy can be judged by every cost ratio
for i = 1:numel(ks)
    T.(sprintf('cost_k%d', ks(i))) = mean(missed)'*ks(i) + mean(falseAl)';
end
disp(T);
writetable(T, fullfile(outDir, 'exp3_thresholds.csv'));
%
%graph 1: the two mistakes side by side for every policy (grouped bars, as in chapter 14's bar charts)
figure;
bar([mean(missed); mean(falseAl)]');
xticklabels(names); grid on
title(sprintf('Mistakes per 1,000 accounts (%d bots, %d humans)', nB, nH));
ylabel('accounts per 1,000');
legend('missed bots', 'false alarms', 'Location', 'northwest');
saveas(gcf, fullfile(outDir, 'exp3_errors.png'));
%
%graph 2: total cost of each policy when a missed bot costs 10 false alarms
figure;
bar(T.cost_k10);
xticklabels(names); grid on
title('Total cost when a missed bot costs 10 false alarms (lower is better)');
ylabel('cost per 1,000 accounts (in false alarms)');
saveas(gcf, fullfile(outDir, 'exp3_cost.png'));
