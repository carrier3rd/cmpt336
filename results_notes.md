# Results notes (from the owner's MATLAB runs)

## Run 3, Dec 6, 2026: final #24 scope full run (MATLAB Online, `results/main_output.txt`)
All steps finished from `run_and_save` (`main.m`); the only message was the known "iteration limit reached" warning from `fitglm` in exp1's cross-validation refits (explained below). Step times: exp1 13.5 s, vv_checks 1.3 s, exp2 4.3 s, exp3 2.4 s,
exp4 157.6 s, exp5 0.0 s (skipped: `data/pending_verdicts.csv` not present).

### exp1_detectors (identical point estimates to Nov 30; B raised from 2,000 to 10,000)
- Data: training 2,336 accounts (114 bots), test 668 accounts (190 bots).
- Logistic regression: AUC **0.852** (95% CI **0.819–0.882**), recall at 5% target **0.574** (95% CI **0.500–0.642**),
  FAR **0.098** (47/478 humans), precision **0.699** (109/156 flags); at 1% target: recall **0.289**, FAR **0.019**,
  precision **0.859**. Thresholds: `t1 = 0.492` (`0.49179`), `t5 = 0.141` (`0.14065`).
- kNN (`k = 5`): AUC **0.728**, at 1%: recall 0.205, FAR 0.008, prec 0.907; at 5%: recall 0.342, FAR 0.031, prec 0.813.
- Account-age rule: AUC **0.578**, at 1%: recall 0.253, FAR 0.042, prec 0.706; at 5%: recall 0.321, FAR 0.069, prec 0.649.

### vv_checks (V1–V6): ALL CHECKS PASS
```text
V1 metricsAt on a hand-counted example: TP 3 FP 2 FN 1 TN 2 -> PASS
V2 AUC: brute force 0.852037, aucScore 0.852037 -> PASS
V3 threshold 0: recall 1.00, false alarms 1.00; threshold 1.1: recall 0.00, false alarms 0.00 -> PASS
V4 share of training humans above t5: 0.0500 (target 0.05) -> PASS
V5 synthetic data: AUC 0.7597, 95% CI [0.7582, 0.7611], theory 0.7602 -> PASS
V6 bootstrap mean recall 0.5748 vs real 0.5737 -> PASS

all checks: PASS
```

### exp2_imbalance (500 replications × 1,000 accounts per bot share, common random numbers)
Largest gap between simulated precision and Bayes' rule: **0.0025**.

| Bot share | Precision sim | ±95% CI | Bayes | Recall | FAR | F1 | Accuracy | All-human accuracy |
|---|---|---|---|---|---|---|---|---|
| 0.5% | 0.0287 | 0.0010 | 0.0285 | 0.573 | 0.098 | 0.055 | 0.900 | 0.995 |
| 1% | 0.0568 | 0.0014 | 0.0557 | 0.581 | 0.098 | 0.103 | 0.899 | 0.990 |
| 2% | 0.1076 | 0.0018 | 0.1064 | 0.576 | 0.098 | 0.181 | 0.895 | 0.980 |
| 3% | 0.1551 | 0.0021 | 0.1529 | 0.579 | 0.098 | 0.244 | 0.892 | 0.970 |
| 5% | 0.2374 | 0.0025 | 0.2349 | 0.577 | 0.098 | 0.336 | 0.886 | 0.950 |
| 7.5% | 0.3223 | 0.0027 | 0.3211 | 0.573 | 0.098 | 0.412 | 0.877 | 0.925 |
| 10% | 0.3947 | 0.0029 | 0.3933 | 0.573 | 0.098 | 0.467 | 0.869 | 0.900 |
| 15% | 0.5091 | 0.0028 | 0.5073 | 0.574 | 0.098 | 0.539 | 0.853 | 0.850 |
| 20% | 0.5956 | 0.0026 | 0.5933 | 0.575 | 0.098 | 0.585 | 0.837 | 0.800 |
| 28% | 0.6960 | 0.0023 | 0.6941 | 0.575 | 0.098 | 0.629 | 0.811 | 0.720 |

### exp3_thresholds (500 replications × 1,000 accounts at 5% bot share = 50 bots, 950 humans)
| Policy | Threshold | Missed bots / 1,000 | ±95% CI | False alarms / 1,000 | ±95% CI | Cost (k=1) | Cost (k=5) | Cost (k=10) | Cost (k=20) |
|---|---|---|---|---|---|---|---|---|---|
| FA 1% | 0.492 | 35.43 | 0.29 | 18.03 | 0.37 | 53.5 | 195.2 | 372.3 | 726.6 |
| FA 5% | 0.141 | 21.15 | 0.30 | 93.68 | 0.85 | 114.8 | 199.4 | 305.2 | 516.6 |
| FA 10% | 0.075 | 15.50 | 0.29 | 159.04 | 1.05 | 174.5 | 236.5 | 314.0 | 469.0 |
| k=1 | 0.682 | 44.23 | 0.20 | 7.98 | 0.24 | **52.2** | 229.1 | 450.3 | 892.5 |
| k=5 | 0.145 | 21.15 | 0.30 | 91.80 | 0.84 | 113.0 | **197.5** | **303.3** | 514.8 |
| k=10 | 0.083 | 17.03 | 0.30 | 141.33 | 0.99 | 158.4 | 226.5 | 311.6 | 481.9 |
| k=20 | 0.050 | 11.34 | 0.26 | 206.61 | 1.13 | 218.0 | 263.3 | 320.0 | **433.5** |

*(Note: under k=10 on the test set, `k=5` (`t = 0.145`, cost 303.3) and `FA 5%` (`t = 0.141`, cost 305.2) actually beat the training-chosen `k=10` threshold (`t = 0.083`, cost 311.6) because of human score drift between training and test — the 950 test humans score slightly higher than training humans, so a lower threshold incurs more extra false alarms on test than training predicted! Under `k=1`, `k=1` wins at 52.2; under `k=5`, `FA 1%` is 195.2 vs `k=5` at 197.5; under `k=20`, `k=20` wins clearly at 433.5.)*

### exp4_drift (100 replications, 8% drift per week, weeks 0–8, out-of-fold retrained threshold)
| Week | Recall static | ±95% CI | Recall retrained | ±95% CI | FAR static | FAR retrained | AUC static | AUC retrained |
|---|---|---|---|---|---|---|---|---|
| 0 | 0.574 | 0.000 | 0.574 | 0.000 | 0.098 | 0.098 | 0.852 | 0.852 |
| 1 | 0.541 | 0.002 | 0.541 | 0.002 | 0.098 | 0.098 | 0.841 | 0.841 |
| 2 | 0.494 | 0.002 | 0.511 | 0.003 | 0.098 | 0.100 | 0.827 | 0.832 |
| 3 | 0.421 | 0.004 | 0.461 | 0.003 | 0.098 | 0.104 | 0.809 | 0.822 |
| 4 | 0.340 | 0.004 | 0.390 | 0.004 | 0.098 | 0.104 | 0.787 | 0.809 |
| 5 | 0.276 | 0.005 | 0.321 | 0.005 | 0.098 | 0.101 | 0.757 | 0.792 |
| 6 | 0.228 | 0.005 | 0.268 | 0.005 | 0.098 | 0.100 | 0.717 | 0.768 |
| 7 | 0.193 | 0.005 | 0.228 | 0.005 | 0.098 | 0.100 | 0.673 | 0.737 |
| 8 | 0.170 | 0.004 | 0.196 | 0.005 | 0.098 | 0.099 | 0.640 | 0.713 |

### exp5_forward
- Skipped (`data/pending_verdicts.csv` not present).

---

## Dec 3 2026: scope change ("pure 24") - read this first
The project is now an intrusion-detection-style project (course idea #24) applied to Reddit bot detection. The
moderation-queue simulation (modQueue and everything built on it) is dropped and kept in `archive_queue_version/`.
The new experiments have not been run in MATLAB yet. Which old numbers below still apply:
- **exp1 (detector comparison): all numbers still apply exactly.** The code and seeds are unchanged.
- **Old exp5 (base rate):** only its precision columns carry over, as a preview of the new exp2. The Bayes values
  (0.0557, 0.1064, 0.2349, 0.3933, 0.5933 at 1/2/5/10/20% bots) come straight from exp1's rates (109/190 bots and
  47/478 humans flagged), so the new exp2's simulated precision should land on them. Its other columns are archived.
- **Old exp4 (drift):** the static detector's numbers should repeat; the retrained recall and false-alarm rate will
  change a little, because its threshold now comes from out-of-fold scores (at week 0 the two detectors are now
  identical). Treat the old exp4 table as a preview only.
- **Everything else** (old vv_checks V0-V3/T1/T2, old exp2, old exp3) belongs to the archived queue version and is
  not part of the project any more. It is kept below as history only.
- New step list: exp1 detectors, vv_checks V1-V6, exp2 class imbalance, exp3 threshold policies, exp4 drift,
  exp5 forward test (skipped without `data/pending_verdicts.csv`). Add their numbers here after the next run.

---

## Run 1, Nov 30 2026: exp1 finished, main stopped after it
- main.m bug: each experiment's `clear` wiped runStep's `name`/`t0` ("Reference to a cleared variable name"). Fixed
  the same day: scripts now run inside `runIsolated`. exp1's numbers below are unaffected.
- Data: training 2,336 accounts (114 bots), test 668 accounts (190 bots); 262 pending (not used for scoring).

| Detector | AUC | Recall at 1% target | False alarms at 1% | Precision at 1% | Recall at 5% target | False alarms at 5% | Precision at 5% |
|---|---|---|---|---|---|---|---|
| Logistic regression | 0.852 | 0.289 | 0.019 | 0.859 | 0.574 | 0.098 | 0.699 |
| kNN (k = 5) | 0.728 | 0.205 | 0.008 | 0.907 | 0.342 | 0.031 | 0.813 |
| Account-age rule | 0.578 | 0.253 | 0.042 | 0.706 | 0.321 | 0.069 | 0.649 |

- Logistic regression: AUC 0.852 (95% CI 0.818-0.881); recall at the 5% target 0.574 (95% CI 0.500-0.642).
- Confusion at the 5% threshold (t = 0.141): 431 humans passed, 47 flagged; 109 bots caught, 81 missed.
- kNN: 5-fold CV error lowest at k = 5 (about 0.042); k = 1 worst (about 0.068); flat-ish 0.045-0.049 above k = 9.
- Precision/recall vs threshold plot: recall falls from about 0.77 at t = 0.05 to about 0.04 at 0.95; precision rises
  from about 0.59 to a plateau around 0.85 between 0.5 and 0.85.
- Saved 190 bot and 478 human test scores for the simulator.

### Things to explain (report / Q&A)
- **Thresholds set on training do not hold on test:** the 5% false-alarm threshold gave 9.8% false alarms on the test
  accounts (and 1.9% at the 1% target). CORRECTED Nov 30: the false-alarm rate counts only the 478 test humans,
  so the test group's 28% bot share cannot move it. The later ordinary accounts simply score higher than the
  training controls did (47 flagged where a true 5% would flag about 24): drift in the humans. The 28% bot share
  explains a different number: test precision 0.699 vs the simulator's 0.234 at a 5% bot share.
- **"Rank deficient" warnings:** in the training data `items` = `pw_earlier_items` + `pw_window_items` exactly, so
  one of the three columns carries no new information. fitglm drops it (coefficient fixed at 0); predictions are
  unchanged. A cleaner version drops `items` before fitting.
- **"Iteration limit reached":** in some cross-validation refits a few features separate bots from humans almost
  perfectly, so the logistic coefficients keep growing. Predictions are still usable; regularization (lassoglm)
  would be the textbook fix.

## Run 2, Nov 30 2026: full run, all six steps finished (owner's PDF output1.pdf)
exp1 identical to run 1 (same seeds). Step times: exp1 2.7 s, vv 4.9 s, exp2 25.9 s, exp3 10.0 s, exp4 6.3 s, exp5 4.9 s.

### V&V (vv_checks): all checks passed
- V0 trace: 19 arrivals, 4 flagged, 1 review done (event log printed).
- V1 extreme inputs: no bots -> 0 bot posts; threshold > 1 -> 0 flagged (507 bots x 96 posts each).
- V2 conservation: 1,227 flagged = 286 bots banned + 937 users cleared + 2 waiting + 2 in review.
- V3 monotonicity: mean wait for c = 1..4: 828.45, 5.15, 0.71, 0.13 min.
- T1/T2 simulation (30 reps, 95% CI) vs M/M/c (Erlang C), flags 7.326/h:

| c | Wq sim (min) [95% CI] | Wq theory | util sim | util theory | Little's law Lq/(lambda_F*Wq) |
|---|---|---|---|---|---|
| 2 | 5.875 [5.446, 6.304] | 5.941 | 0.6125 | 0.6105 | 1.008 |
| 3 | 0.897 [0.779, 1.016] | 0.827 | 0.4114 | 0.4070 | 1.018 |
| 4 | 0.150 [0.126, 0.173] | 0.141 | 0.3084 | 0.3052 | 1.013 |
Theory falls inside every CI.

### exp2 threshold x moderators (30 reps each)
- Unstable (queue grows without bound): c = 1 at t <= 0.15; c = 2 at t = 0.05.
- Flag rates: t 0.05 -> 14.7 flags/h (77% of bots, 21.8% of humans); 0.10 -> 9.78/h (64%, 13.8%); 0.15 -> 7.19/h
  (57%, 9.6%); 0.20 -> 5.93/h (51%, 7.7%); 0.30 -> 3.78/h (43%, 4.4%); 0.50 -> 1.79/h (28%, 1.7%).
- Bot posts per bot by threshold (flat in c once stable): 0.05 ~22; 0.10 ~35.6; 0.15 ~41.8; 0.20 ~47.7; 0.30 ~55;
  0.50 ~69.4. Waits: c=1 t=0.20 264.8 min (util 0.96; Erlang C says 822 -> near saturation, sim not at steady state);
  c=2 t=0.10 19.2 min; c=3 t=0.05 13.5 min; c=4 t=0.05 2.0 min.
- False flags per day: ~298 (t 0.05), ~190 (0.10), ~132 (0.15), ~106 (0.20), ~60 (0.30), ~23 (0.50).
- Summary printed: fewest moderators with wait < 30 min: c = 1 at t = 0.30 (55.8 posts/bot, 16.1 min, 60 false
  flags/day). Best per c: c=2 t=0.10 (36.2, 19.2 min, 189 FF/day); c=3 t=0.05 (22.5, 13.5 min, 298); c=4 t=0.05
  (22.2, 2.0 min, 298); c=5 (21.8, 0.5 min); c=6 (21.9, 0.1 min).
- Key point: staffing past stability barely changes bot posts; the threshold drives exposure, staffing drives wait,
  and the cost of a low threshold is false flags (humans reviewed).

### exp3 coordinated attack (paired, common random numbers)
| policy | bot posts | wait (min) | posts saved vs baseline |
|---|---|---|---|
| baseline (5% threshold, 2 mods) | 39,789 +- 684 | 169.2 | 0 |
| +1 moderator (3) | 37,602 +- 684 | 57.7 | 2,187 +- 701 |
| lower threshold (0.10) | 38,545 +- 866 | 387.9 | 1,244 +- 1,055 |
| lower threshold + 1 moderator | 33,184 +- 579 | 77.4 | 6,605 +- 803 |
| stricter threshold (0.30) | 49,690 +- 826 | 76.0 | -9,901 +- 999 |
One baseline run: 1,444 flagged, longest-waiting review 903 min. Lowering the threshold alone is not significantly
better (CI includes 0) because the queue clogs; it only pays with an extra moderator (interaction effect).

### exp4 drift (weeks 0-8; static vs weekly-retrained)
| week | recall static | recall retrained | AUC static | AUC retrained | FAR static | FAR retrained |
|---|---|---|---|---|---|---|
| 0 | 0.574 | 0.605 | 0.852 | 0.852 | 0.098 | 0.107 |
| 2 | 0.496 | 0.538 | 0.827 | 0.832 | 0.098 | 0.105 |
| 4 | 0.345 | 0.418 | 0.788 | 0.810 | 0.098 | 0.109 |
| 6 | 0.226 | 0.290 | 0.719 | 0.769 | 0.098 | 0.108 |
| 8 | 0.168 | 0.209 | 0.643 | 0.714 | 0.098 | 0.107 |
Retraining slows the decay (week 8 AUC 0.714 vs 0.643) but does not stop it. Note week 0 recall differs (0.574 vs
0.605) though AUC is equal: the retrained threshold is re-set each week (FAR ~0.107 vs 0.098).

### exp5 base rate (simulated review precision vs Bayes' rule)
| bot share | review precision sim | Bayes | wait (min) | utilization | false flags/day |
|---|---|---|---|---|---|
| 1% | 0.056 | 0.0557 | 3.85 | 0.52 | 140 |
| 2% | 0.107 | 0.1064 | 4.37 | 0.55 | 139 |
| 5% | 0.234 | 0.2349 | 6.05 | 0.61 | 134 |
| 10% | 0.392 | 0.3933 | 10.72 | 0.73 | 128 |
| 20% | 0.596 | 0.5933 | 105.41 | 0.96 | 111 |
Sim matches Bayes to within 0.003 everywhere (another validation). At a realistic 1-2% bot share, 89-94% of
reviews are humans; at 20% the queue nears saturation (wait jumps to 105 min).

### Warning flood
exp4 refits fitglm weekly per replication, so the rank-deficiency warning (items = pw_earlier_items +
pw_window_items) prints hundreds of times. Harmless; main.m now silences that one warning ID with a comment.
