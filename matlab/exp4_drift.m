% Experiment 4: bots that adapt over time (concept drift)
%every week each bot moves its behaviour part of the way toward a typical
%ordinary account: its standardized features become
%   x_w = x + min(1, delta * w * u) * (muHuman - x),   u ~ Uniform(0, 2) per bot
%so on average a bot closes delta of the gap per week, some faster, some slower
%two defenses:
%   static     the week-0 logistic regression and threshold, never updated
%   retrained  every week, refit on the training accounts with the training bots
%              moved to LAST week's behaviour (the bots banned last week are the
%              new labels), threshold = 95th percentile of its training controls
%both are scored on the test accounts with the test bots at THIS week's
%behaviour. 100 replications (new random u each time) give the 95% CIs
%no clear/clc/close all here: main.m clears once at the start, so every step's output and figures stay
%
% IN PLAIN WORDS
%bot makers learn. "drift" (concept drift) means the thing we are detecting
%slowly changes, so a detector trained on old bots gets worse on new ones
%here, each week every bot copies a bit more of an ordinary user's habits: on
%average 8% of the remaining difference per week, over 8 weeks
%we compare a detector that is never updated ("static") with one that is
%retrained every week on the bots banned the week before
%the real result: both get worse; retraining slows the fall but does not stop it
%(Dec 6 run: recall in week 8 0.170 static, 0.196 retrained; AUC 0.640 vs 0.713.
%the retrained threshold is set from out-of-fold scores like the static one, see
%below, so at week 0 the two detectors are identical)
%this step uses real accounts and the logistic regression (fitglm and predict,
%chapter 5 part 2 slides 32-33)
%main runs this after exp3
%
%load and prepare the data again, and the thresholds exp1 saved
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'results');
D = loadRedditData(findDataFile(here));
S = load(fullfile(outDir, 'detectorScores.mat'));

%delta = drift per week (8%), weeks 0 to 8, 100 replications (raised from 30 on Dec 3; this is the slowest
%step, a few minutes, because it refits the detector 6 times per week per replication)
delta = 0.08; weeks = 0:8; R = 100;
muH = mean(D.Xtr_s(D.ytr == 0, :)); %the typical ordinary account
%the week-0 model (the same fit as exp1) and its 5% threshold (t5 = 0.141)
mdl0 = fitglm(D.Xtr_s, D.ytr, 'Distribution', 'binomial');
t0 = S.thr.t5;
%row numbers of the bots in the training and in the test accounts
iBtr = find(D.ytr == 1); iBte = find(D.yte == 1);
%the 5 folds used to set the retrained detector's threshold, made with the same seed as exp1 (rng(1)), so
%they are exactly exp1's folds. changed Dec 3: the retrained threshold used to come from scores on the same
%accounts the model was fitted on, which sit a little low and gave it an unfair recall edge. now both
%detectors set their bar the same way, from out-of-fold scores, and at week 0 they are identical
rng(1);
cvp = cvpartition(D.ytr, 'KFold', 5);
%empty tables (runs x weeks) for recall, false-alarm rate and AUC, for the
%static (S) and the retrained (T) detector
recS = zeros(R, numel(weeks)); recT = recS; farS = recS; farT = recS; aucS = recS; aucT = recS;

%silence two fitting warnings that the weekly refits trigger over and over
%(some features separate bots from humans almost perfectly; predictions are fine)
warning('off', 'stats:glmfit:IterationLimit'); warning('off', 'stats:glmfit:PerfectSeparation');
for r = 1:R
    %a new seed per replication, and a new random speed u (between 0 and 2,
    %average 1) for every bot: some bots adapt fast, some slowly
    rng(4000 + r);
    uTr = 2*rand(numel(iBtr), 1); uTe = 2*rand(numel(iBte), 1); %each bot's own drift speed
    for k = 1:numel(weeks)
        w = weeks(k);
        %this week's test accounts: humans unchanged, bots moved w weeks toward
        %the typical human (min(1, ...) stops a bot at the human average)
        Xte = D.Xte_s;
        Xte(iBte, :) = drift(D.Xte_s(iBte, :), muH, min(1, delta*w*uTe));
        % static detector
        pS = predict(mdl0, Xte);
        mS = metricsAt(pS, D.yte, t0);
        recS(r, k) = mS.recall; farS(r, k) = mS.far; aucS(r, k) = aucScore(pS, D.yte);
        % retrained on last week's bots
        % (training bots moved w - 1 weeks, never below week 0; then a new fit,
        % and a new threshold that 5% of the training humans' scores pass)
        Xtr = D.Xtr_s;
        Xtr(iBtr, :) = drift(D.Xtr_s(iBtr, :), muH, min(1, delta*max(w - 1, 0)*uTr));
        mdlW = fitglm(Xtr, D.ytr, 'Distribution', 'binomial');
        %its threshold: out-of-fold scores (each training account scored by a model fitted without it),
        %then the 95th percentile of the humans' scores = a 5% false-alarm target, the same method as exp1
        oofW = zeros(size(D.ytr));
        for f = 1:5
            mf = fitglm(Xtr(training(cvp, f), :), D.ytr(training(cvp, f)), 'Distribution', 'binomial');
            oofW(test(cvp, f)) = predict(mf, Xtr(test(cvp, f), :));
        end
        tW = prctile(oofW(D.ytr == 0), 95);
        pT = predict(mdlW, Xte);
        mT = metricsAt(pT, D.yte, tW);
        recT(r, k) = mT.recall; farT(r, k) = mT.far; aucT(r, k) = aucScore(pT, D.yte);
    end
end
%turn the warnings back on
warning('on', 'stats:glmfit:IterationLimit'); warning('on', 'stats:glmfit:PerfectSeparation');

%ci(M) = the 95% interval half-width of each column (each week) of M
ci = @(M) 1.96*std(M)/sqrt(R);
%one row per week: the averages over the 100 runs, and the intervals for recall
T = table(weeks', mean(recS)', ci(recS)', mean(recT)', ci(recT)', mean(farS)', mean(farT)', mean(aucS)', mean(aucT)', ...
    'VariableNames', {'week', 'recallStatic', 'recallStatic_ci95', 'recallRetrained', 'recallRetrained_ci95', ...
    'farStatic', 'farRetrained', 'aucStatic', 'aucRetrained'});
disp(T);
writetable(T, fullfile(outDir, 'exp4_drift.csv'));

% the mean of the 100 replications as a line, and its 95% confidence interval
% (mean +- 1.96*s/sqrt(R), chapter 3 slide 76) as two dashed lines around it
mS = mean(recS); mT = mean(recT);
figure;
plot(weeks, mS, 'o-'); hold on
plot(weeks, mT, 's-');
% each interval is ONE line: lower bound, a NaN (a gap), then the upper bound, so the
% legend gets one entry per interval
plot([weeks NaN weeks], [mS - ci(recS) NaN mS + ci(recS)], '--');
plot([weeks NaN weeks], [mT - ci(recT) NaN mT + ci(recT)], ':');
title(sprintf('Recall as bots adapt (%.0f%% of the gap per week)', 100*delta));
xlabel('week'); ylabel('recall (share of bots flagged)'); grid on
legend('static detector', 'retrained weekly', 'static 95% CI', 'retrained 95% CI', 'Location', 'southwest');
saveas(gcf, fullfile(outDir, 'exp4_drift.png'));

function Xd = drift(X, target, frac)
%moves every row of X the fraction frac (one value per row) of the way to target
%(frac = 0: no change; frac = 1: the row becomes exactly the target)
Xd = X + frac .* (target - X);
end
