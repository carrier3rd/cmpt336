# Catching Bots Before They Spread: An Intrusion-Detection Simulation of Reddit Bot Detection

CMPT 336 Simulation and Modeling · Final report · [your name] · solo project · course idea #24

> All numbers below come from the full MATLAB Online run of Dec 6, 2026 (`run_and_save` / `main.m`, fixed seeds; recorded in `results_notes.md` and `results/main_output.txt`).

[Tool-use disclosure: add a line here if the syllabus or the instructor requires one.]

## Abstract
A bot detector works like an intrusion detection system: it watches accounts and raises an alarm on the ones that look like bots. Every detector makes two kinds of mistakes, missed bots and false alarms on ordinary users, and how many of each depends on the threshold, on how rare bots are, and on whether bots change. I trained three detectors in MATLAB on 3,266 real, de-identified Reddit accounts (304 banned as bots by Bot Bouncer), with a time-based split so the test bots were banned later than the training bots. I then used simulation to study the chosen detector's mistakes: communities of 1,000 accounts built from the real test scores (bootstrap) at bot shares from 0.5% to 28% (500 replications each), seven threshold policies (500 replications), and bots that drift toward ordinary behaviour week by week (100 replications), all reported with 95% confidence intervals.

- **Detector:** logistic regression is best, with a held-out AUC of 0.852 (95% CI 0.819–0.882, 10,000 bootstrap resamples), against 0.728 for kNN and 0.578 for an account-age rule. At the 5% false-alarm threshold it catches 57.4% of the test bots (95% CI 0.500–0.642), but it flags 9.8% of the test ordinary accounts, not 5%: a threshold set on training data does not hold exactly on a later group of accounts.
- **Verification and validation:** all six checks PASS; on synthetic data with a known AUC of 0.7602, logistic regression recovers 0.7597 (95% CI [0.7582, 0.7611]).
- **Class imbalance:** recall and the false-alarm rate stay about the same at every bot share (~0.575 and ~0.098), but precision falls from 0.696 at 28% bots to 0.057 at 1% (and 0.029 at 0.5%), following Bayes' rule (largest gap 0.0025). At a 1% bot share, "call everyone human" is 99% accurate and catches no bots.
- **Threshold policies:** moving from the strict 1% false-alarm target (`t = 0.492`) to the aggressive `k = 20` cost policy (`t = 0.050`) cuts missed bots from 35.4 to 11.3 per 1,000 accounts, while false alarms jump from 18.0 to 206.6 per 1,000.
- **Drift:** the static detector's recall falls from 0.574 at week 0 to 0.170 at week 8; weekly retraining reaches 0.196 (AUC 0.713 vs 0.640).

## 1. Introduction
Reddit communities are targeted by automated and bought accounts that post spam, scams and coordinated political content. Bot Bouncer, a community-run service, reviews suspicious accounts and bans confirmed bots across many subreddits. An automatic detector can help by scoring every account and flagging the suspicious ones. This is the same job an intrusion detection system does on a network: the events are accounts instead of network connections, and the intruders are bots.

Detection work is often summed up in one number, such as accuracy or AUC. That number hides what a community actually experiences: how many bots get through, how many ordinary users are wrongly flagged, and what share of the flags are real bots. Those depend on three things the single number doesn't show:
- **the threshold:** a lower bar catches more bots and flags more ordinary users;
- **class imbalance:** bots are rare, so even a small false-alarm rate can produce more false alarms than real catches;
- **drift:** bot makers adapt, so a detector trained on last month's bots can miss this month's.

This project measures each of these on a real detector, using simulation to vary what we can't change in the real data.

**Research questions**
1. How well do behavioural features separate banned bots from ordinary accounts, and what does a false-alarm target cost in recall?
2. As bots get rarer, what happens to precision, recall and accuracy? Does simulated precision follow Bayes' rule?
3. How do false-alarm targets and cost-based thresholds trade missed bots against false alarms?
4. If bots drift toward ordinary behaviour, how fast does a static detector decay, and how much does weekly retraining recover?
5. (Optional) Does the frozen detector work on accounts judged after it was built?

## 2. Background
**Intrusion detection** (course idea #24; Ch 14 framing). A detector raises alarms; the defender's problem is to catch attacks without drowning in false alarms. The attacker can adapt, so a defense that works today may not work next month.

**Classification** (Ch 5). Logistic regression models P(bot | x) with the logistic function. kNN scores an account by the share of bots among its nearest neighbours. Cross-validation estimates how a model will do on data it has not seen, and is used to choose k and to set thresholds without touching the test set.

**Measuring mistakes** (Ch 5 Part 2, slide 38). The confusion matrix counts caught bots (TP), false alarms (FP), missed bots (FN) and correctly passed users (TN). Recall, false-alarm rate, precision, F1 and accuracy are built from those four counts. AUC grades the detector across all thresholds at once: it is the chance that a random bot scores higher than a random ordinary account (Fawcett, 2006).

**Class imbalance and Bayes' rule** (Ch 3, slide 34). When positives are rare, most alarms are false even from a good detector:

precision = π·TPR / (π·TPR + (1 − π)·FPR),

where π is the bot share. Accuracy is misleading too: if 1% of accounts are bots, "call everyone human" is 99% accurate.

**Cost-based thresholds** (Ch 5 Part 2). If a missed bot costs k times as much as a false alarm, the best threshold is the one that minimizes the expected total cost.

**Simulation and replications** (Ch 3 slide 76; Ch 4). A simulated community is built by bootstrap: drawing real observations at random with replacement (Ch 4 Part 1, Example 10). Each setting is repeated R times (R = 500 in exp2 and exp3; R = 100 in exp4) with independent seeds and reported as mean ± 1.96·s/√R. Settings share seeds (common random numbers, Ch 4 Part 2, Example 49), so their differences come from the setting, not from luck.

## 3. Data
The data comes from my own Reddit research. There are 3,266 accounts from political and streaming communities, each stored only as a hashed id. Labels come from Bot Bouncer's public ban list:
- 304 banned bots;
- 2,700 random accounts from the same communities as controls;
- 262 accounts still pending when the data was frozen.

Each account has 34 behavioural features in five groups: activity and posting rhythm, where it posts, account age, text style, and change around the study window.

One available feature, the share of an account's posts already removed by moderation, was **excluded**. Removal partly happens *because* an account was caught, so in principle it carries the label. A Python check showed it makes no difference here (test AUC 0.851 with or without it), and it is left out on principle.

**The split is by time:**

| Split | Ordinary accounts | Bots | Bot share |
|---|---|---|---|
| Train | 2,222 | 114 | 4.9% |
| Test | 478 | 190 | 28% |

The test bots were banned later than the training bots, so the test checks whether the detector works on bots it has not seen yet. Missing values are filled with the training medians, and all features are standardized with training statistics (Ch 5 Part 1, slide 27).

## 4. Model
*(Full detail in the Model Design Document. Summary here.)*

**System.** Each account is an event with 34 features. The detector gives it a score; a score at or above the threshold t raises an alarm. The four outcomes are caught bot, missed bot, false alarm and correctly passed user.

**Assumptions** (justified in the design document):
1. Bot Bouncer's bans are correct labels, and random community accounts are ordinary.
2. The real test accounts represent future accounts of their class, so simulated communities draw real test scores, with replacement, from the right class.
3. Accounts are independent of each other.
4. A simulated community has a fixed bot share: exactly round(π·N) bots out of N = 1,000.
5. The detector and its threshold stay fixed in exp2 and exp3.
6. Thresholds are set from training data only.
7. In the drift experiment only bots change; each moves toward the typical ordinary account at its own random speed.
8. In exp3 a missed bot costs k false alarms, the same for every account.

## 5. Formulation
- **Logistic regression:** P(bot | x) = 1 / (1 + e^−(β₀ + βᵀx)).
- **Threshold for a false-alarm target α:** the (1 − α) percentile of the out-of-fold scores of the training ordinary accounts.
- **Metrics:** recall = TP/(TP + FN); false-alarm rate = FP/(FP + TN); precision = TP/(TP + FP); F1 = 2·P·R/(P + R); accuracy = (TP + TN)/N.
- **AUC:** (sum of the bots' ranks − n_B(n_B + 1)/2) / (n_B·n_H).
- **Precision under imbalance:** π·TPR / (π·TPR + (1 − π)·FPR). Accuracy of "call everyone human": 1 − π.
- **Cost of a threshold** (per 1,000 accounts at a 5% bot share): 1000·[0.05·P(bot score < t)·k + 0.95·P(ordinary score ≥ t)].
- **Drift:** x_w = x + min(1, δ·w·u)·(μ_human − x), δ = 0.08, u ~ U(0, 2).
- **Confidence interval:** mean ± 1.96·s/√R (R = 500 in exp2 and exp3; R = 100 in exp4 and V5).

```text
[reddit_accounts.csv]
        │  (time split: train 2,336 / test 668; fill gaps & standardize with training stats)
        ▼
[Train 3 detectors] ──► (5-fold CV on training set) ──► [Out-of-fold thresholds: t1, t5, cost-based]
        │                                                               │
        ▼                                                               ▼
[Score test accounts] ───────────────────────────────────────► [results/detectorScores.mat]
                                                                        │
        ┌───────────────────┬───────────────────┬───────────────────────┴───────────────┐
        ▼                   ▼                   ▼                                       ▼
  [vv_checks]        [exp2_imbalance]    [exp3_thresholds]                        [exp4_drift]
  (V1–V6 PASS)       (0.5%–28% bots)     (7 policies @ 5% bots)                  (8%/wk, wk 0–8)
```

## 6. MATLAB implementation
`main.m` runs every step in order, each in its own workspace, with fixed seeds. Every file has an "IN PLAIN WORDS" block at the top. Each file builds on a course example where one exists (`08_Code_From_Slides.md` has the line-by-line record):

| File(s) | What it does | Built on |
|---|---|---|
| `loadRedditData`, `findDataFile` | read, fill gaps, standardize | Ch 5 P1 slide 27 |
| `exp1_detectors` | three detectors, out-of-fold thresholds, bootstrap CIs | Ch 5 P2 slides 31–33, 38, 40, 43; Ch 3 slide 76 |
| `metricsAt` | confusion counts and metrics | Ch 5 P2 slides 38, 40 |
| `aucScore` | AUC from ranks | new |
| `vv_checks` | V1–V6 | Ch 5 P2 slide 38; Ch 3 normal distribution; new checks |
| `exp2_imbalance` | communities at 1–28% bots, Bayes check | Ch 4 P1 Ex 10; Ch 4 P2 Ex 49; Ch 3 slides 34, 76 |
| `exp3_thresholds` | seven threshold policies | Ch 5 P2 cost-based thresholds; Ch 14 bar charts; Ex 49 |
| `exp4_drift` | static vs weekly retrained detector | Ch 5 P2 slides 32–33 |
| `exp5_forward` | optional forward test | exp1's metrics and bootstrap |

Graphs use only the basic chart types from the course slides: `plot`, `bar`, `histogram`, `confusionchart`. Confidence intervals are drawn as dashed lines around the mean.

**Run notes.**
- The first full run (Nov 30) stopped after Experiment 1 with "Reference to a cleared variable name": each script's `clear` wiped `main`'s own loop variables. Now `main.m` clears once at the start and runs each step inside its own function workspace (`runIsolated`).
- `fitglm` prints a "rank deficient" warning. In the data, `items` = `pw_earlier_items` + `pw_window_items` exactly, so one of the three columns carries no new information; `fitglm` drops it and the predictions do not change. `main.m` silences that one warning, with a comment saying why. A cleaner version would drop `items` before fitting.
- In some cross-validation refits `fitglm` also says "iteration limit reached": a few features separate bots from ordinary accounts almost perfectly in those folds, so the coefficients keep growing. The scores are still usable; regularized logistic regression (`lassoglm`) is the textbook fix.
- Step times for the Dec 6 run: `exp1_detectors` 13.5 s, `vv_checks` 1.3 s, `exp2_imbalance` 4.3 s, `exp3_thresholds` 2.4 s, `exp4_drift` 157.6 s, `exp5_forward` 0.0 s (skipped). Total: ~3 minutes.

## 7. Experimental design
*(Full detail in the Experiment Plan.)*

| # | Question | Factors | Replications |
|---|---|---|---|
| 1 | which detector | logistic, kNN (k by 5-fold CV), age rule; 1% / 5% false-alarm targets | 10,000 bootstrap resamples |
| 2 | class imbalance | π ∈ {0.5, 1, 2, 3, 5, 7.5, 10, 15, 20, 28}%, N = 1,000 | 500, seeds 2001–2500, common random numbers |
| 3 | threshold policies | false-alarm targets 1/5/10%; cost ratios k = 1/5/10/20; π = 5%, N = 1,000 | 500, seeds 3001–3500, common random numbers |
| 4 | drift | 8% per week, weeks 0–8, static vs weekly retraining | 100, seeds 4001–4100 |
| 5 | forward test (optional) | frozen exp1 detector on later-judged accounts | skipped (verdict file not present) |

**Thresholds** are always set before the test accounts are looked at, from out-of-fold training scores.

**Why 500 / 100 replications and N = 1,000.** A community of 1,000 accounts reads directly as "per 1,000 accounts" (5 bots even at the rare 0.5% level, 50 at 5%). Raising replications from 30 to 500 (500,000 simulated accounts per setting in exp2 and exp3) and 100 in exp4 makes the confidence intervals very tight. The 95% CI half-widths from the run are **±0.0010 to ±0.0029** for precision in exp2, **±0.20 to ±0.30** missed bots and **±0.24 to ±1.13** false alarms per 1,000 in exp3, and **±0.002 to ±0.005** for recall in exp4.

## 8. Results
### 8.1 Detector (Experiment 1)
Training: 2,336 accounts (114 bots). Test: 668 accounts (190 bots).

| Detector | AUC | Recall @ 1% target | False alarms @ 1% | Precision @ 1% | Recall @ 5% target | False alarms @ 5% | Precision @ 5% |
|---|---|---|---|---|---|---|---|
| logistic regression | 0.852 | 0.289 | 0.019 | 0.859 | 0.574 | 0.098 | 0.699 |
| kNN (k = 5) | 0.728 | 0.205 | 0.008 | 0.907 | 0.342 | 0.031 | 0.813 |
| account-age rule | 0.578 | 0.253 | 0.042 | 0.706 | 0.321 | 0.069 | 0.649 |

(Table: `results/exp1_detectors.csv`.)

- **Uncertainty:** the logistic AUC has a 95% bootstrap CI of 0.819–0.882 (10,000 resamples). Its recall at the 5% target is 0.574, with a CI of 0.500–0.642.
- **Confusion at the 5% threshold** (t = 0.141): 109 of the 190 test bots are caught and 81 are missed; 47 of the 478 test ordinary accounts are flagged and 431 pass. (Figure: `exp1_confusion.png`.)
- **kNN:** the 5-fold CV error is lowest at k = 5 (about 0.042) and highest at k = 1 (about 0.068); above k = 9 it is flat at about 0.045–0.049. (Figure: `exp1_knn_cv.png`.)
- **Threshold sweep** (`exp1_threshold_sweep.png`): as the threshold rises from 0.05 to 0.95, recall falls from about 0.77 to about 0.04, and precision rises from about 0.59 to a plateau around 0.85 between 0.5 and 0.85. This is the trade-off between missed bots and false alarms in one picture.
- **Interpretation:** logistic regression clearly beats kNN (0.852 against 0.728). Account age alone is barely better than chance (0.578), so the bots here are not just new accounts. With 34 dimensions and only 114 training bots, most of any account's nearest neighbours are ordinary accounts, which hurts kNN.

**The false-alarm target did not hold on the test set.** The 5% threshold gave 9.8% false alarms on the test ordinary accounts (47 of 478; a true 5% would flag about 24), and the 1% threshold gave 1.9%. The false-alarm rate is counted on ordinary accounts only, so the test set's 28% bot share cannot move it. What moved it is that the later ordinary accounts score higher under the model than the training controls did: the ordinary accounts drifted too. I report the miss instead of re-tuning on the test set.

**Precision depends on the bot share.** The test set is 28% bots, so its precision (0.699) is much higher than what the same detector gives in a community with fewer bots. Experiment 2 measures exactly that.

### 8.2 Class imbalance (Experiment 2)
The logistic detector at `t5 = 0.141`, on 500 simulated communities of 1,000 accounts per bot share. Table: `results/exp2_imbalance.csv`; plots: `exp2_precision.png`, `exp2_accuracy.png`.

| Bot share | Precision, simulated (± 95% CI) | Precision, Bayes' rule | Recall | False-alarm rate | F1 | Accuracy | Accuracy, "everyone human" |
|---|---|---|---|---|---|---|---|
| 0.5% | 0.029 ± 0.001 | 0.028 | 0.573 | 0.098 | 0.055 | 0.900 | 0.995 |
| 1% | 0.057 ± 0.001 | 0.056 | 0.581 | 0.098 | 0.103 | 0.899 | 0.990 |
| 2% | 0.108 ± 0.002 | 0.106 | 0.576 | 0.098 | 0.181 | 0.895 | 0.980 |
| 3% | 0.155 ± 0.002 | 0.153 | 0.579 | 0.098 | 0.244 | 0.892 | 0.970 |
| 5% | 0.237 ± 0.002 | 0.235 | 0.577 | 0.098 | 0.336 | 0.886 | 0.950 |
| 7.5% | 0.322 ± 0.003 | 0.321 | 0.573 | 0.098 | 0.412 | 0.877 | 0.925 |
| 10% | 0.395 ± 0.003 | 0.393 | 0.573 | 0.098 | 0.467 | 0.869 | 0.900 |
| 15% | 0.509 ± 0.003 | 0.507 | 0.574 | 0.098 | 0.539 | 0.853 | 0.850 |
| 20% | 0.596 ± 0.003 | 0.593 | 0.575 | 0.098 | 0.585 | 0.837 | 0.800 |
| 28% | 0.696 ± 0.002 | 0.694 | 0.575 | 0.098 | 0.629 | 0.811 | 0.720 |

(The Bayes column is computed from exp1's rates: 109/190 bots and 47/478 ordinary accounts flagged.)

- **Precision follows Bayes' rule:** the largest gap between simulated precision and Bayes is **0.0025**. This is a validation of the simulation.
- **Recall and the false-alarm rate stay about the same** at every share (**0.573–0.581** and **0.098**), because each is counted inside one class.
- **When bots are rare, most flags are false alarms:** at a 1% bot share, only **5.7%** (`0.0568`) of flags are real bots — about **1 in 18** (and at 0.5% bots, only 2.9%, about 1 in 35).
- **Accuracy misleads:** at 1% bots the detector's accuracy is **0.899**, well below the 0.990 of "call everyone human", which catches no bots at all. The detector's accuracy only beats "call everyone human" once bots reach ~15%. Accuracy is the wrong grade for a rare-intruder problem.

### 8.3 Threshold policies (Experiment 3)
Seven policies, all thresholds chosen on training out-of-fold scores, each judged on the same 500 communities of 1,000 accounts at a 5% bot share (50 bots, 950 ordinary). Table: `results/exp3_thresholds.csv`; plots: `exp3_errors.png`, `exp3_cost.png`.

| Policy | Threshold | Missed bots per 1,000 (± CI) | False alarms per 1,000 (± CI) | Cost if k = 10 |
|---|---|---|---|---|
| FA 1% | 0.492 | 35.43 ± 0.29 | 18.03 ± 0.37 | 372.3 |
| FA 5% | 0.141 | 21.15 ± 0.30 | 93.68 ± 0.85 | 305.2 |
| FA 10% | 0.075 | 15.50 ± 0.29 | 159.04 ± 1.05 | 314.0 |
| k = 1 | 0.682 | 44.23 ± 0.20 | 7.98 ± 0.24 | 450.3 |
| k = 5 | 0.145 | 21.15 ± 0.30 | 91.80 ± 0.84 | 303.3 |
| k = 10 | 0.083 | 17.03 ± 0.30 | 141.33 ± 0.99 | 311.6 |
| k = 20 | 0.050 | 11.34 ± 0.26 | 206.61 ± 1.13 | 320.0 |

- **The trade-off:** as the threshold falls from the FA 1% policy (`0.492`) to the `k = 20` policy (`0.050`), missed bots drop from **35.4** to **11.3** per 1,000 accounts (24.1 more bots caught), while false alarms rise from **18.0** to **206.6** per 1,000 (nearly 8 extra false alarms per extra bot caught).
- **Cost-based thresholds:** a higher `k` does give a lower threshold, as expected (`0.682 → 0.145 → 0.083 → 0.050`). Interestingly, when evaluated on the test set at `k = 10`, the `k = 5` policy (`t = 0.145`, cost **303.3**) and `FA 5%` (`t = 0.141`, cost **305.2**) slightly beat the training-chosen `k = 10` policy (`t = 0.083`, cost **311.6**). That happens for the same reason the 5% target overshot in exp1: test ordinary accounts score higher than training ones, so a lower threshold triggers more extra false alarms on test than training predicted. Under `k = 1`, `k = 1` wins (cost 52.2); under `k = 20`, `k = 20` wins clearly (cost 433.5).
- **The false-alarm targets overshoot on the test accounts**, as in exp1: the FA 5% policy raises **93.7** false alarms per 1,000 instead of the 47.5 a true 5% of 950 would give (and FA 1% raises 18.0 instead of 9.5).

### 8.4 Drift (Experiment 4)
Each week, every bot moves on average 8% of the way toward the typical ordinary account. 100 replications. Table: `results/exp4_drift.csv`; plot: `exp4_drift.png`.

| Week | Recall, static (± CI) | Recall, retrained (± CI) | AUC, static | AUC, retrained | False alarms, static | False alarms, retrained |
|---|---|---|---|---|---|---|
| 0 | 0.574 ± 0.000 | 0.574 ± 0.000 | 0.852 | 0.852 | 0.098 | 0.098 |
| 2 | 0.494 ± 0.002 | 0.511 ± 0.003 | 0.827 | 0.832 | 0.098 | 0.100 |
| 4 | 0.340 ± 0.004 | 0.390 ± 0.004 | 0.787 | 0.809 | 0.098 | 0.104 |
| 6 | 0.228 ± 0.005 | 0.268 ± 0.005 | 0.717 | 0.768 | 0.098 | 0.100 |
| 8 | 0.170 ± 0.004 | 0.196 ± 0.005 | 0.640 | 0.713 | 0.098 | 0.099 |

- **Week 0:** confirmed — the two detectors are identical (same fit, same out-of-fold threshold), and both match exp1 exactly: recall **0.574**, false-alarm rate **0.098**, AUC **0.852**.
- **Static:** recall falls to **0.170** (± 0.004) and AUC to **0.640** by week 8. Its false-alarm rate stays at **0.098** every week, because only the bots drift.
- **Retrained:** by week 8 its recall is **0.196** (± 0.005) and its AUC **0.713** (false-alarm rate stays near 0.099–0.104). It slows the decay — especially in AUC (+0.073 at week 8) — but because it learns from last week's banned bots, it is always a week behind and cannot stop recall from falling as bots look more like humans.

### 8.5 Forward test (Experiment 5, optional)
The verdict file (`data/pending_verdicts.csv`) was not available, so this optional step was skipped by `main.m`.

## 9. Verification and validation
`vv_checks.m` runs right after exp1. Overall: **all checks: PASS** (6 of 6).

**Verification** (the code does what the model says):
- **V1 hand-counted confusion matrix:** 8 accounts at threshold 0.5 counted on paper: TP 3, FP 2, FN 1, TN 2, so recall 0.75, false-alarm rate 0.5, precision 0.6. `metricsAt` gives **TP 3, FP 2, FN 1, TN 2 -> PASS**.
- **V2 AUC by brute force:** comparing every one of the 190 test bots with every one of the 478 test ordinary accounts (90,820 pairs) and counting gives **0.852037**; `aucScore` gives **0.852037** (agree to 12 decimal places) -> **PASS**.
- **V3 extreme thresholds:** a threshold of 0 flags everyone (recall **1.00**, false-alarm rate **1.00**); 1.1 flags no one (both **0.00**) -> **PASS**.
- **V4 the threshold hits its target:** the share of training ordinary accounts' out-of-fold scores above t5 is **0.0500** (target 0.05, allowed ± 0.005) -> **PASS**.

**Validation** (the behaviour matches theory):
- **V5 synthetic data with a known answer:** two normal classes one standard deviation apart have AUC Φ(1/√2) = 0.7602. Over 100 fits on fresh samples of 2,000 per class, logistic regression gets **0.7597** (95% CI **[0.7582, 0.7611]**), **theory inside -> PASS**.
- **V6 the bootstrap is centred:** the average resampled recall is **0.5748** against the real **0.5737** (gap 0.0011, allowed 0.01) -> **PASS**.
- **Bayes' rule (exp2):** simulated precision is within **0.0025** of Bayes' rule at every bot share.
- **Detector strength:** a stronger model outside the course (gradient boosting, Python check) reaches 0.87 on the same time split, so logistic regression's 0.852 is close to what these features allow.

## 10. Discussion
**One number is not enough.** An AUC of 0.852 sounds good, and it is the best of the three detectors. But what a community sees depends on the threshold and on how many bots there are.

**Class imbalance decides how useful an alarm is.** The detector's recall and false-alarm rate don't change with the bot share, but precision does, exactly as Bayes' rule says. At the test set's 28% bots, about 7 in 10 flags are real (**0.696** simulated). At a realistic 1–2%, only **5.7% to 10.8%** of flags are real bots (about 9 out of 10 alarms are innocent users). Accuracy hides this completely: at 1% bots, doing nothing scores 99% while the detector scores 89.9%.

**The threshold is a policy choice, not a technical one.** Moving from the 1% false-alarm target (`t = 0.492`) to `k = 20` (`t = 0.050`) saves 24.1 missed bots per 1,000 accounts, at the price of 188.6 extra false alarms (about 7.8 false alarms per extra bot caught). The right threshold depends on how much worse a missed bot is than a false alarm, and that is for the community to decide; the simulation shows what each choice costs.

**Thresholds don't transfer exactly.** The 5% target became 9.8% on later accounts, because ordinary accounts changed too. That also caused the `k = 5` threshold (`0.145`) to edge out the training-chosen `k = 10` threshold (`0.083`) on the test set under `k = 10` cost. A deployed detector has to re-check its false-alarm rate on current accounts.

**Adapting bots.** By week 8, static recall falls from 0.574 to **0.170** (AUC 0.640), while weekly retraining holds recall at **0.196** (AUC 0.713). Retraining on last week's bans helps — especially in preserving ranking quality (AUC) — but is always a step behind, which is the attacker-defender pattern from Ch 14.

## 11. Limitations
- **Labels come from Bot Bouncer:** bots it never caught can sit among the controls, which makes the measured recall and precision conservative.
- **Scores are resampled** from 668 test accounts, so simulated communities cannot show mistakes that this one test set doesn't contain, and rare score values repeat.
- **Fixed bot share per community:** real communities vary; the bot share is a factor here, not a random variable.
- **The drift model is simple:** a straight-line move toward the average ordinary account. Real adaptive bots may change some features and not others, and ordinary accounts drift too (as exp1's 9.8% shows).
- **Equal costs per account:** exp3 treats every missed bot and every false alarm the same.
- **The logistic fit is unregularized:** `fitglm` hits its iteration limit in some folds, and one column (`items`) is redundant. Neither changes the predictions much, but `lassoglm` and dropping `items` would be cleaner.
- **The forward test** depends on verdicts that arrived after the data was frozen; `data/pending_verdicts.csv` was not available, so exp5 was skipped.

## 12. Conclusions and future work
I trained bot detectors on real Reddit accounts and used simulation to measure their mistakes the way an intrusion detection system is judged. Logistic regression is the best of the three detectors (AUC 0.852). Its usefulness depends on things AUC doesn't show: when bots are rare most flags are false alarms (**5.7%** precision at 1% bots), the threshold trades missed bots against false alarms (**35.4 → 11.3** missed bots vs **18.0 → 206.6** false alarms per 1,000 across policies), and bots that adapt wear the detector down (static recall **0.574 → 0.170** by week 8; weekly retraining **0.196**).

**Future work:**
- regularized logistic regression (`lassoglm`) and features that drifting bots can't easily fake;
- bots that adapt in response to the threshold, not just at a fixed speed;
- re-checking the false-alarm rate on current ordinary accounts, since they drift too;
- a natural extension is simulating the moderators' review queue.

## References
1. Course slides, CMPT 336: Ch 3 (probability, Bayes' rule, confidence intervals), Ch 4 Parts 1–2 (bootstrap resampling, replications, common random numbers), Ch 5 Parts 1–2 (data preparation, logistic regression, kNN, cross-validation, metrics, cost-based thresholds), Ch 14 (cybersecurity simulation).
2. Law, A. M. *Simulation Modeling and Analysis*, 5th ed. McGraw-Hill, 2015.
3. Fawcett, T. "An introduction to ROC analysis." *Pattern Recognition Letters* 27(8), 2006.
4. Efron, B., Tibshirani, R. *An Introduction to the Bootstrap*. Chapman & Hall, 1993.
5. Bot Bouncer, Reddit community bot-review service (public ban list), accessed 2026.
6. MathWorks documentation: `fitglm`, `fitcknn`, `crossval`, `cvpartition`, `confusionchart`.

## Appendix
- A. Fixed settings (design document §4).
- B. Full `vv_checks` output (Dec 6, 2026 MATLAB Online run):
```text
V1 metricsAt on a hand-counted example: TP 3 FP 2 FN 1 TN 2 -> PASS
V2 AUC: brute force 0.852037, aucScore 0.852037 -> PASS
V3 threshold 0: recall 1.00, false alarms 1.00; threshold 1.1: recall 0.00, false alarms 0.00 -> PASS
V4 share of training humans above t5: 0.0500 (target 0.05) -> PASS
V5 synthetic data: AUC 0.7597, 95% CI [0.7582, 0.7611], theory 0.7602 -> PASS
V6 bootstrap mean recall 0.5748 vs real 0.5737 -> PASS

all checks: PASS
```
- C. The full tables: `results/exp2_imbalance.csv`, `results/exp3_thresholds.csv` (with the cost columns for every k), `results/exp4_drift.csv` (all weeks 0–8).
- D. File list and run instructions (`matlab/main.m` / `matlab/run_and_save.m`).
