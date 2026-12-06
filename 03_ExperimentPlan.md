# Simulation Experiment Plan — Catching Bots Before They Spread

All experiments are run by `matlab/main.m`, and every seed is fixed (listed below), so a rerun reproduces every number. Every experiment after exp1 uses the detector exp1 saves: the logistic regression and its thresholds (`results/detectorScores.mat`).

The expectations below were written before the new experiments were run. Where an expectation can be worked out from exp1's numbers, the calculation is shown.

## Experiment 1: which detector? (real data)
- **Question:** how well do behavioural features separate banned bots from ordinary accounts, and what does each false-alarm target cost in recall?
- **Compared:**
  - logistic regression (`fitglm`);
  - kNN, with k from 1, 3, …, 25 chosen by 5-fold CV (`crossval`, `kfoldLoss`);
  - an account-age rule (no training).
- **Protocol:** thresholds come from 5-fold out-of-fold scores on the training set (`rng(1)`): the 99th and 95th percentiles of the ordinary accounts' scores give the 1% and 5% false-alarm targets. Each detector is then scored once on the held-out test set.
- **Measures:** AUC, recall, false-alarm rate and precision at each target, a confusion chart, and a threshold sweep (0.05 to 0.95).
- **Uncertainty:** 10,000 bootstrap resamples of the test set (`rng(2)`; raised from 2,000 on Dec 3, before the run), bots and ordinary accounts resampled separately, give 95% CIs for AUC and recall.
- **Output:** the logistic model, its test scores by class, its thresholds and its out-of-fold training scores, saved for every later step.

## Verification and validation (`vv_checks.m`, runs right after exp1)
Each check prints PASS or FAIL.
- **V1 (verification):** `metricsAt` on 8 accounts counted by hand: TP 3, FP 2, FN 1, TN 2, so recall 0.75, false-alarm rate 0.5, precision 0.6.
- **V2 (verification):** `aucScore` against brute force: compare every test bot with every test ordinary account (190 × 478 pairs) and count. The two must agree to 12 decimal places.
- **V3 (verification):** extreme thresholds: a threshold of 0 flags everyone (recall 1, false-alarm rate 1); a threshold of 1.1 flags no one (both 0).
- **V4 (verification):** the 5% threshold really lets about 5% of the training ordinary accounts' out-of-fold scores through (within 0.005).
- **V5 (validation):** synthetic data with a known answer. Ordinary accounts ~ Normal(0, 1), bots ~ Normal(1, 1), 2,000 of each; theory says AUC = Φ(1/√2) = 0.7602. Logistic regression is fitted on one sample and scored on a fresh one, 100 times (`rng(6)`). Theory must fall inside the 95% CI of the 100 AUCs.
- **V6 (validation):** the bootstrap is centred on the real value: 2,000 resamples of the test bots (`rng(7)`) must average within 0.01 of the real recall at t5.
- **One more validation in exp2:** simulated precision must follow Bayes' rule.

## Experiment 2: class imbalance
- **Question:** when bots are rarer or more common, what happens to precision, recall, the false-alarm rate, F1 and accuracy?
- **Factor:** bot share π ∈ {0.5%, 1%, 2%, 3%, 5%, 7.5%, 10%, 15%, 20%, 28%} (0.5%, 3%, 7.5% and 15% added on Dec 3, before the run). 28% is the share in the real test set, so it connects back to exp1.
- **Fixed:** the logistic detector and its 5% threshold t5.
- **One replication:** a community of N = 1,000 accounts: round(π·1,000) bots and the rest ordinary, each with a real test score drawn at random with replacement from its class.
- **Replications:** 500 per bot share, seeds 2001–2500, the same seeds for every share (common random numbers, Ch 4 P2 Ex 49).
- **Measures:** precision with its 95% CI, next to Bayes' rule; recall; false-alarm rate; F1; accuracy, next to the accuracy of "call everyone human" (1 − π). The largest gap between simulated precision and Bayes is printed.
- **Expectation:** recall and the false-alarm rate should stay about the same at every share (about 0.574 and 0.098, exp1's rates), because they are counted within each class. Precision should fall as bots get rarer, along Bayes' rule. From exp1's rates (109 of 190 bots and 47 of 478 ordinary accounts flagged), Bayes' rule predicts:

| Bot share | 1% | 2% | 5% | 10% | 20% | 28% |
|---|---|---|---|---|---|---|
| Precision, Bayes' rule | 0.056 | 0.106 | 0.235 | 0.393 | 0.593 | 0.694 |
| Accuracy of "call everyone human" | 0.99 | 0.98 | 0.95 | 0.90 | 0.80 | 0.72 |

  At low bot shares, "call everyone human" should beat the detector on accuracy, while catching no bots at all.

## Experiment 3: threshold policies
- **Question:** where should the threshold go? Every threshold trades missed bots against false alarms.
- **Policies (7):**
  - three false-alarm targets: 1%, 5% and 10% of ordinary training accounts flagged (the 99th, 95th and 90th percentiles of their out-of-fold scores);
  - four cost-based thresholds: a missed bot costs k = 1, 5, 10 or 20 false alarms; the threshold is the one in the grid 0, 0.001, …, 1 with the lowest expected cost on the training out-of-fold scores at a 5% bot share.
- **All thresholds are chosen on training data only.** The test accounts are used only to judge them.
- **One replication:** a community of 1,000 accounts at a 5% bot share (50 bots, 950 ordinary), drawn from the real test scores as in exp2.
- **Replications:** 500, seeds 3001–3500, the same 500 communities for every policy (common random numbers).
- **Measures:** each policy's threshold; missed bots and false alarms per 1,000 accounts, with 95% CIs; total cost under each k.
- **Expectation:** the 5% target is exp1's t5 (0.141), so from exp1's rates it should miss about 50 × 0.426 ≈ 21 bots and raise about 950 × 0.098 ≈ 93 false alarms per 1,000. A larger k should give a lower threshold: fewer missed bots, more false alarms.

## Experiment 4: bots that adapt (drift)
- **Scenario:** each week every bot moves, on average, δ = 8% of the way toward the typical ordinary account (design document §7). Each bot has its own speed, u ~ U(0, 2). Weeks 0–8.
- **Defenses:**
  - **static:** the week-0 model and threshold t5, never updated;
  - **retrained weekly:** refit every week on the training accounts with the training bots moved to last week's behaviour; its threshold is the 95th percentile of its own out-of-fold ordinary scores, using exp1's same 5 folds.
- **Both are judged** on the test accounts with the test bots at this week's behaviour.
- **Replications:** 100 independent draws of the drift speeds, seeds 4001–4100.
- **Measures:** recall (with 95% CI), false-alarm rate and AUC per week.
- **Expectation:** at week 0 the two detectors are identical (exp1's AUC 0.852, recall 0.574, false-alarm rate 0.098). The static false-alarm rate should stay at 0.098 every week, because only bots drift. Both should lose recall and AUC as bots drift; retraining should lose less.

## Experiment 5: forward test (optional)
- **Scenario:** the 262 accounts that were pending when the data was frozen got their verdicts later. The exact exp1 model and thresholds score the accounts that now have a verdict; nothing is refitted.
- **Needs:** `data/pending_verdicts.csv`. Without it, the step prints a note and skips itself.
- **Measures:** the same as exp1 (AUC, recall, false alarms, precision at 1% and 5%), with a 2,000-resample bootstrap (`rng(3)`) if there are at least 5 bots and 5 cleared accounts; a histogram of scores for banned and cleared accounts.

## Why 500 replications (100 for drift) and N = 1,000
The plan started at 30 replications, with the reasoning below. On Dec 3, before the run, they were raised to 500 in exp2 and exp3 and 100 in exp4 and V5, because the runs are fast and more replications give tighter intervals.
- **N = 1,000 accounts per community** is big enough that every bot share has some bots (5 at 0.5%, 10 at 1%, 50 at 5%, 280 at 28%) and a stable number of flags, and the results read directly as "per 1,000 accounts". It is a round size for a mid-size community.
- **Rough check before running** (from exp1's rates): at a 5% bot share, a community of 1,000 has about 50 × 0.574 + 950 × 0.098 ≈ 122 flagged accounts. If precision is about 0.235, one community's precision has a standard error of about √(0.235 × 0.765 / 122) ≈ 0.038. With 30 replications the 95% CI half-width is about 1.96 × 0.038 / √30 ≈ 0.014. The same calculation gives about 0.008 to 0.015 at every bot share from 1% to 28%. That is small next to the differences between bot shares (0.056 up to 0.694), so even 30 replications would be enough to see the effect clearly. With 500 the same calculation gives about 1.96 × 0.038 / √500 ≈ 0.003, or about 0.002 to 0.004 across the bot shares.
- **Thirty is a common rule-of-thumb minimum** for the 95% interval mean ± 1.96·s/√R (Ch 3 slide 76) to work well, because the average of 30 runs is close to normally distributed. 500 and 100 are well above it.
- **Common random numbers** (the same seeds for every setting) make the differences between settings even more precise than the separate intervals suggest.
- After the run (Dec 6, 2026): the precision CI half-widths in exp2 were 0.0010 to 0.0029, a little smaller than the rough estimate for 500 replications (`results_notes.md`). The estimate was deliberately rough, so the real intervals are, if anything, tighter than planned.
