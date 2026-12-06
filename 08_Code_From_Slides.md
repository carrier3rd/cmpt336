# Where every piece of code comes from

Every project file starts from a slide example where one exists. The originals are in `CMPT336/slide_code/`, copied verbatim. Below, each segment shows the slide code, the project version, and what changed and why. Code with no slide source is marked **(new)**.

**Diff marks:**
- `-` a slide line that was replaced;
- `+` a line that was added;
- unmarked lines are kept as they are on the slide.

**Overview:**

| Project file | Slide source | How much is slide code |
|---|---|---|
| `loadRedditData.m` | Ch5 P1 slide 27 | steps 2–3 verbatim; step 1 (the split) replaced by the data's own split |
| `exp1_detectors.m` | Ch5 P2 slides 32, 33, 38, 40, 43 | fitglm, predict, the kNN CV loop and the threshold sweep are verbatim; additions are out-of-fold thresholds and the bootstrap |
| `metricsAt.m` | Ch5 P2 slide 38 + slide 40 | the TP/FP/FN formulas verbatim, wrapped in a function |
| `aucScore.m` | — **(new)**, about 4 lines | AUC is on the slides as a concept, but no code is given |
| `vv_checks.m` | Ch5 P2 slide 38 (V1); Ch 3 normal distribution (V5) | **(new)** checks built from course ideas |
| `exp2_imbalance.m` | Ch3 slide 34 (Bayes); Ch4 P1 Ex 10 (bootstrap); Ch4 P2 Ex 49 (CRN); Ch3 slide 76 (CI) | the same Bayes question as slide 34, answered by simulation |
| `exp3_thresholds.m` | Ch14 slide 36 comparePolicies + Ex 49; Ch 5 P2 cost-based thresholds | the policy loop follows slide 36; the cost search is **(new)** |
| `exp4_drift.m` | Ch5 P2 slides 32–33 (fitglm / predict) | the drift loop is **(new)** |
| `exp5_forward.m` | exp1's metrics and bootstrap | **(new)** glue around existing pieces |
| `main.m`, `findDataFile.m` | — | plain MATLAB (Ch 1–2) |

---

## 1. `loadRedditData.m` ← Ch5 P1 slide 27 (prep pipeline)
**Slide:**
```matlab
% 1) split
c = cvpartition(y, 'HoldOut', 0.3);
Xtr = X(training(c),:);   ytr = y(training(c));
Xte = X(test(c),:);       yte = y(test(c));
% 2) fill missing values with TRAINING medians
med = median(Xtr, 'omitnan');
Xtr = fillmissing(Xtr, 'constant', med);
Xte = fillmissing(Xte, 'constant', med);
% 3) scale with TRAINING mean and std
mu = mean(Xtr);   sd = std(Xtr);
Xtr_s = (Xtr - mu) ./ sd;
Xte_s = (Xte - mu) ./ sd;
```
**Project:**
```diff
+T = readtable(csvFile, 'TextType', 'string');             % load the real data (Ch5 P1 slide 16 readtable)
+names = T.Properties.VariableNames(5:end);  X = T{:, names};  y = T.label;
-c = cvpartition(y, 'HoldOut', 0.3);
-Xtr = X(training(c),:);   ytr = y(training(c));
-Xte = X(test(c),:);       yte = y(test(c));
+tr = T.split == "train";  te = T.split == "test";  pe = T.split == "pending";
+Xtr = X(tr,:);  Xte = X(te,:);  Xpe = X(pe,:);            % the data's own time-based split
 med = median(Xtr, 'omitnan');
 Xtr = fillmissing(Xtr, 'constant', med);
 Xte = fillmissing(Xte, 'constant', med);
+Xpe = fillmissing(Xpe, 'constant', med);                  % same rule for the pending accounts
 mu = mean(Xtr);   sd = std(Xtr);
+sd(sd == 0) = 1;                                          % a constant feature would divide by 0
 Xtr_s = (Xtr - mu) ./ sd;
 Xte_s = (Xte - mu) ./ sd;
```
**Why:**
- A random hold-out would put early and late bans together. A time split tests the detector on bots banned later than the ones it learned from, which is the real situation.
- Steps 2–3 are exactly the slide's.

## 2. `exp1_detectors.m` ← Ch5 P2 slides 32, 33, 38, 40, 43
Unchanged by the Dec 3 scope change.

**2a. Logistic regression, slides 32–33.** Slide:
```matlab
mdl = fitglm(Xtr_s, ytr, 'Distribution', 'binomial', 'VarNames', {'temp','vib','age','fail'})
pte  = predict(mdl, Xte_s);
yhat = double(pte >= 0.5);
```
Project:
```diff
-mdl = fitglm(Xtr_s, ytr, 'Distribution', 'binomial', 'VarNames', {...});
+mdl = fitglm(D.Xtr_s, D.ytr, 'Distribution', 'binomial');  % 34 features, so default names
-pte  = predict(mdl, Xte_s);
+pLR  = predict(mdl, D.Xte_s);
-yhat = double(pte >= 0.5);
+% no 0.5 cut: with 5% bots almost nothing passes 0.5, so the threshold is
+% set from out-of-fold training scores instead (2c)
```

**2b. kNN with k by CV, slide 43.** The loop is verbatim:
```diff
 ks = 1:2:25;
 cvErr = zeros(size(ks));
 for i = 1:numel(ks)
     m  = fitcknn(Xtr_s, ytr, 'NumNeighbors', ks(i));
+    rng(1);                                   % same folds for every k, so reruns repeat
     cv = crossval(m, 'KFold', 5);
     cvErr(i) = kfoldLoss(cv);
 end
 plot(ks, cvErr, 'o-'), xlabel('k'), ylabel('CV error')
 [~, best] = min(cvErr);
 bestK = ks(best)
+knn = fitcknn(Xtr_s, ytr, 'NumNeighbors', bestK);   % slide's step 5: refit with bestK
+[~, sc] = predict(knn, Xte_s);  pKNN = sc(:, 2);    % share of neighbours that are bots, a score
```

**2c. (new) Thresholds from out-of-fold scores.** Built from the slide's `cvpartition` (Ch5 P1 slide 21) and `fitglm`:
```matlab
cvp = cvpartition(D.ytr, 'KFold', 5);
for f = 1:5
    m = fitglm(D.Xtr_s(training(cvp,f),:), D.ytr(training(cvp,f)), 'Distribution','binomial');
    oofLR(test(cvp,f)) = predict(m, D.Xtr_s(test(cvp,f),:));
end
t5 = prctile(oofLR(D.ytr == 0), 95);     % only 5% of training controls score above it
```
**Why:** picking the threshold on the test set would be cheating. This sets "5% false alarms" before the test set is touched.

**2d. Threshold sweep, slide 40.** Verbatim, except the four count lines now call `metricsAt`:
```diff
 t = 0.05:0.05:0.95;
 for i = 1:numel(t)
-    yh = pte >= t(i);
-    TP = sum( yh & yte==1);  FP = sum( yh & yte==0);  FN = sum(~yh & yte==1);
-    prec(i) = TP/(TP+FP);   rec(i) = TP/(TP+FN);
+    mt = metricsAt(pLR, D.yte, t(i));
+    prec(i) = mt.precision; rec(i) = mt.recall;
 end
 plot(t,rec,'o-', t,prec,'s-')
 legend('recall','precision')
```

**2e. (new) Bootstrap CI for AUC and recall.** This is the Ch3 slide 76 replication-CI idea, with resampling instead of new random draws:
```matlab
for b = 1:B
    s = [iB(randi(numel(iB), numel(iB), 1)); iH(randi(numel(iH), numel(iH), 1))];  % resample with replacement
    bootAUC(b) = aucScore(pLR(s), D.yte(s));
end
ciAUC = prctile(bootAUC, [2.5 97.5]);
```

**2f. Saved for the later steps.** At the end, exp1 also saves the out-of-fold training scores and the training labels (`oofLR`, `ytr`), so `vv_checks` (V4) and `exp3` can work with training scores without touching the test set.

## 3. `metricsAt.m` ← Ch5 P2 slide 38 + slide 40
**Slide 38:**
```matlab
TN = C(1,1);  FP = C(1,2);  FN = C(2,1);  TP = C(2,2);
accuracy  = (TP + TN) / sum(C(:))
precision = TP / (TP + FP)
recall    = TP / (TP + FN)
F1 = 2*precision*recall / (precision + recall)
```
**Project:**
```diff
+function m = metricsAt(scores, y, t)
+yh = scores >= t;
-TN = C(1,1);  FP = C(1,2);  FN = C(2,1);  TP = C(2,2);
+m.TP = sum( yh & y == 1);  m.FP = sum( yh & y == 0);     % counted as on slide 40
+m.FN = sum(~yh & y == 1);  m.TN = sum(~yh & y == 0);
 accuracy  = (TP + TN) / numel(y)
 precision = TP / (TP + FP)          % NaN if nothing is flagged (0/0)
 recall    = TP / (TP + FN)
+far       = FP / (FP + TN)          % false-alarm rate: the target the thresholds aim for
 F1 = 2*precision*recall / (precision + recall)
```
**Why:** the same formulas get used at many thresholds, so they live in a function. The false-alarm rate is added because it is the rate the threshold targets.

## 4. `aucScore.m` (new)
There is no AUC code on the slides. It is 4 lines of the rank formula, so it works without `perfcurve`:
```matlab
r = tiedrank(scores(:));
A = (sum(r(y == 1)) - nB*(nB + 1)/2) / (nB * nH);
```
If you'd rather stay closer to the toolbox, `[~,~,~,A] = perfcurve(y, scores, 1)` gives the same number. V2 in `vv_checks` checks it against counting every pair.

## 5. `vv_checks.m` (new, built from course ideas)
The Dec 3 version replaces the old checks completely. Six checks, each printing PASS or FAIL:
- **V1:** `metricsAt` on 8 accounts whose four boxes were counted by hand. The four boxes are slide 38's confusion matrix.
- **V2 (new):** brute-force AUC, the definition itself: compare every bot with every human and count wins (ties count half).
  ```matlab
  for i = 1:numel(b)
      wins = wins + sum(b(i) > h) + 0.5*sum(b(i) == h);
  end
  aucBrute = wins / (numel(b)*numel(h));
  ```
- **V3 (new):** extreme thresholds 0 and 1.1.
- **V4 (new):** the share of training ordinary accounts' out-of-fold scores above t5 must be within 0.005 of 0.05.
- **V5:** synthetic data from the normal distribution (Ch 3), where theory gives the answer, `normcdf(1/sqrt(2))`:
  ```matlab
  xTr = [randn(2000, 1) + 1; randn(2000, 1)];   % bots ~ N(1,1), humans ~ N(0,1)
  mdlS = fitglm(xTr, yTr, 'Distribution', 'binomial');   % slide 32's fitglm
  aucSyn(r) = aucScore(predict(mdlS, xTe), yTr);
  ```
  The 100 repetitions (`Rv = 100`) and the CI line `mean ± 1.96*std/sqrt(R)` are Ch3 slide 76.
- **V6 (new):** a bootstrap of the test bots' recall must average within 0.01 of the real recall.

## 6. `exp2_imbalance.m` ← Ch3 slide 34 (P(attack | alert)) + Ch4 P1 Ex 10 + Ex 49
**Slide 34:**
```matlab
pAttack = 0.01;  tpr = 0.95;  fpr = 0.05;
attack = rand(N,1) < pAttack;
alert = (attack & rand(N,1)<tpr) | (~attack & rand(N,1)<fpr);
pAttackGivenAlert = mean(attack(alert));
```
**Project:** the same question, P(bot | flagged), with the real detector instead of made-up rates:
```diff
-pAttack = 0.01;  tpr = 0.95;  fpr = 0.05;
+shares = [0.005 0.01 0.02 0.03 0.05 0.075 0.10 0.15 0.20 0.28];
+N = 1000;  R = 500;  seed0 = 2000;
+TPR = mean(S.botScores >= t);  FPR = mean(S.humanScores >= t);   % the real detector's rates
-attack = rand(N,1) < pAttack;
+nB = round(shares(j)*N);  nH = N - nB;                    % fixed bot share in each community
+rng(seed0 + r);                                           % same seeds for every share (Ex 49)
-alert = (attack & rand(N,1)<tpr) | (~attack & rand(N,1)<fpr);
+sB = S.botScores(randi(numel(S.botScores), nB, 1));       % real scores, resampled (Ch4 P1 Ex 10)
+sH = S.humanScores(randi(numel(S.humanScores), nH, 1));
+m = metricsAt([sB; sH], [ones(nB,1); zeros(nH,1)], t);    % flag and count
-pAttackGivenAlert = mean(attack(alert));
+prec(r, j) = m.precision;                                 % the slide's P(attack | alert)
+bayes = shares*TPR ./ (shares*TPR + (1 - shares)*FPR);    % the slide's answer in closed form
```
**Why:** the slide draws alerts with made-up rates (0.95 and 0.05). The project draws real detector scores, so its rates are the real detector's, and it repeats the question at ten bot shares, 500 times each. The CI is Ch3 slide 76. The accuracy comparison with "call everyone human" (`1 - shares`) is **(new)**.

## 7. `exp3_thresholds.m` ← Ch14 slide 36 comparePolicies + Ex 49
**Slide 36 (comparePolicies):**
```matlab
policies = ["Baseline","2 analysts","Detect in 1 h", ...];
for j = 1:numel(policies)
  Pj = P;                                 % copy baseline
  switch policies(j)
    case "2 analysts",     Pj.analysts   = 2;
    ...
  end
  for r = 1:R
    rng(r);                               % common random numbers
    S = simulateSOC(Pj);
    loss(r,j) = ...;
  end
end
bar(mean(loss)); xticklabels(policies)
```
**Project:**
```diff
-policies = ["Baseline","2 analysts","Detect in 1 h", ...];
+names = ["FA 1%", "FA 5%", "FA 10%", "k=1", "k=5", "k=10", "k=20"];   % each policy is a threshold
+tAll = [tFA, tCost];                                        % chosen on training scores (below)
-for j = 1:numel(policies)
-  for r = 1:R
-    rng(r);  S = simulateSOC(Pj);
+for r = 1:R
+    rng(seed0 + r);                                          % same communities for every policy
+    sB = S.botScores(randi(numel(S.botScores), nB, 1));
+    sH = S.humanScores(randi(numel(S.humanScores), nH, 1));
+    for i = 1:numel(tAll)
-    loss(r,j) = ...;
+        missed(r, i) = sum(sB < tAll(i));                    % the two "losses": missed bots
+        falseAl(r, i) = sum(sH >= tAll(i));                  % and false alarms
+    end
 end
-bar(mean(loss)); xticklabels(policies)
+bar([mean(missed); mean(falseAl)]');  xticklabels(names)    % grouped bars, as in Ch 14
```
The loops are swapped (communities outside, policies inside) so each community is drawn once and every policy sees it.

**(new) The cost-based threshold search** (Ch 5 Part 2's cost-based threshold idea, no slide code):
```matlab
for i = 1:numel(tGrid)
    missB(i) = mean(oofB < tGrid(i));     % training bots below the bar are missed
    flagH(i) = mean(oofH >= tGrid(i));    % training humans at or above it are false alarms
end
cost = 1000*(pi0*missB*ks(i) + (1 - pi0)*flagH);
[~, best] = min(cost);  tCost(i) = tGrid(best);
```
The false-alarm-target thresholds use the same `prctile` line as exp1 (2c).

## 8. `exp4_drift.m` ← Ch5 P2 slides 32–33 (fitglm / predict) + `metricsAt`
- **From the slides:** `fitglm` and `predict` are used exactly as on slides 32–33.
- **(new) The weekly drift loop:**
  ```matlab
  Xte(iBte,:) = drift(D.Xte_s(iBte,:), muH, min(1, delta*w*uTe));   % bots move toward the average human
  pS = predict(mdl0, Xte);                                          % static model (slide 33)
  mdlW = fitglm(Xtr, D.ytr, 'Distribution', 'binomial');            % retrained model (slide 32)
  ```
- **Changed Dec 3: a fair threshold for the retrained model.** It used to take the 95th percentile of scores on the same accounts it was fitted on, which sit a little low and gave it an unfair recall edge. Now it uses out-of-fold scores, with exp1's own 5 folds (`rng(1)` before `cvpartition`), the same method as 2c:
  ```diff
  -tW = prctile(predict(mdlW, Xtr(D.ytr == 0, :)), 95);
  +for f = 1:5
  +    mf = fitglm(Xtr(training(cvp, f), :), D.ytr(training(cvp, f)), 'Distribution', 'binomial');
  +    oofW(test(cvp, f)) = predict(mf, Xtr(test(cvp, f), :));
  +end
  +tW = prctile(oofW(D.ytr == 0), 95);
  ```
  (The `-` line is the old version's exact line; the old file is `archive_queue_version/matlab_full_before_pure24/exp4_drift.m`.)
- **Replications:** 100 runs, with the mean ± 1.96·s/√R from Ch3 slide 76; the CI is drawn as dashed lines with `plot`, not `errorbar`.

## 9. `exp5_forward.m` (new)
No new method: it loads exp1's saved model and thresholds, scores the later-judged accounts with `predict` (slide 33), and reuses `aucScore`, `metricsAt` and exp1's bootstrap (2e). The matching of accounts to verdicts uses `ismember`, and the picture uses `histogram` and `xline`.

## 10. Glue (no slide source)
- `main.m` runs the steps in order, each in its own function workspace.
- `findDataFile.m` looks for the data file in a few likely folders.
- Both are plain MATLAB from Ch 1–2.
