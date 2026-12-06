# Model Design Document — Catching Bots Before They Spread

CMPT 336 Simulation and Modeling · solo project · course idea #24 (Intrusion Detection System Simulation)

## 1. System description
The system is a bot detector watching a Reddit community, set up the way an intrusion detection system is:
- the **events** are accounts, each described by 34 measured habits (features);
- the **intruders** are bot accounts: automated or bought accounts that post spam, scams or coordinated content;
- the **detector** gives every account a score, the estimated chance that it is a bot;
- an account whose score is at or above a **threshold** *t* raises an **alarm** (it is flagged).

Every decision lands in one of four boxes:

| | Flagged | Not flagged |
|---|---|---|
| **Bot** | caught (true positive, TP) | **missed bot** (false negative, FN) |
| **Ordinary user** | **false alarm** (false positive, FP) | correctly passed (true negative, TN) |

The model studies how many of each happen, and how that changes with:
- the **detector** (logistic regression, kNN, an account-age rule);
- the **bot share** of the community (class imbalance);
- the **threshold policy** (a false-alarm target, or a cost-based threshold);
- **time**, when bots change their behaviour to look more like ordinary users (drift).

The detector is trained on real accounts. The simulation part builds many simulated communities from the real test accounts (bootstrap), and simulates bots drifting week by week, with 500 replications per setting (100 for drift).

## 2. Data
- **File:** `data/reddit_accounts.csv`, from our own Reddit collection. There are 3,266 accounts, each identified only by a hashed id.
- **Labels:** 1 for an account banned as a bot by Bot Bouncer, 0 for a random account from the same communities, and -1 for an account still pending at Bot Bouncer.
- **Features:** 34 behavioural features per account, in five groups:
  - **activity and rhythm:** items, comments, longest gap, how irregular the gaps are (`interval_cv`), the share of gaps under 60 s;
  - **where it posts:** subreddits, the share in its top subreddit, how spread out it is, threads revisited, top-level share;
  - **age:** history age and true account age;
  - **text style:** median words, length variation, quoted, markdown and AI-style shares, repeated text, copy-farm share;
  - **change around the study window** (`pw_*`): posting-rate ratio, new-subreddit share, length ratio, link-share change, and others.
- **Removed for leakage:** one feature, `pw_removed_share` (the share of posts already removed by moderation). Removal is partly a result of being caught, so in principle it carries the label. A Python check showed it adds nothing in practice (AUC 0.851 with or without it), but it is left out so the model can't depend on it.
- **Splits** are fixed and come from the collection. They are split by time: the test bots were banned later than the training bots, so the test set checks whether the detector still works on bots it has not seen yet.

| Split | Ordinary accounts | Bots | Total |
|---|---|---|---|
| Train | 2,222 | 114 | 2,336 |
| Test | 478 | 190 | 668 |
| Pending (no label yet) | – | – | 262 |

The training set is 4.9% bots (114 / 2,336); the test set is 28% bots (190 / 668). The 262 pending accounts are only used in the optional forward test (exp5).

## 3. Assumptions
1. **Labels are correct enough:** an account Bot Bouncer banned is a bot, and a random community account is ordinary. (Bots Bot Bouncer never caught may hide among the controls; that makes measured recall and precision conservative.)
2. **The test accounts represent future accounts of their class:** a simulated community is built by drawing real test scores, with replacement, from the right class. The simulated detector therefore has exactly the real detector's error rates, with no fitted score distribution.
3. **Accounts are independent:** whether one account is a bot says nothing about another, and each draw is independent.
4. **The bot share of a community is fixed** within one simulated community (exactly round(π·N) bots).
5. **The detector and its threshold are fixed** in exp2 and exp3 (no retraining); only exp4 retrains.
6. **Thresholds are set on training data only**, from out-of-fold scores, so the test accounts never influence them.
7. **Drift model (exp4):** only bots change; ordinary users stay the same. Each week a bot moves a fixed fraction of the way toward the average ordinary account, at its own random speed, and never past it.
8. **Costs (exp3):** a missed bot costs k false alarms; the costs are the same for every account.

## 4. Inputs (fixed settings in the code)
| Symbol | Name in code | Value | Where |
|---|---|---|---|
| – | `D.Xtr_s`, `D.ytr`, `D.Xte_s`, `D.yte` | real standardized features and labels | `loadRedditData` |
| K | `'KFold', 5` | 5 folds (seed `rng(1)`) | exp1, exp4 |
| k (kNN) | `ks` | 1, 3, 5, …, 25, chosen by CV | exp1 |
| α | `targets` | 1% and 5% false-alarm targets (exp1); 1%, 5%, 10% (exp3) | exp1, exp3 |
| t5 | `thr.t5` | 95th percentile of the training controls' out-of-fold scores (0.141 in the real run) | exp1 |
| B | `B` | 10,000 bootstrap resamples (exp1); 2,000 (exp5, V6) | exp1, exp5, V6 |
| π | `shares` | 0.5, 1, 2, 3, 5, 7.5, 10, 15, 20, 28% (exp2); 5% (exp3) | exp2, exp3 |
| N | `N` | 1,000 accounts per simulated community | exp2, exp3 |
| R | `R`, `Rv` | 500 replications (exp2, exp3); 100 (exp4, V5). Raised from 30 on Dec 3, before the run | exp2, exp3, exp4, V5 |
| k (cost) | `ks` | a missed bot costs 1, 5, 10 or 20 false alarms | exp3 |
| – | `tGrid` | candidate thresholds 0 to 1 in steps of 0.001 | exp3 |
| δ | `delta` | 0.08 (8% of the gap per week) | exp4 |
| w | `weeks` | 0 to 8 | exp4 |

## 5. Random variables and distributions
| Random variable | Distribution | How it is generated |
|---|---|---|
| Which training accounts go in which fold | random stratified split | `cvpartition(D.ytr, 'KFold', 5)` after `rng(1)` |
| A bootstrap test set (exp1, exp5) | resample bots and humans with replacement | `iB(randi(numel(iB), numel(iB), 1))` |
| A simulated account's score (exp2, exp3) | empirical distribution of the real test scores of its class | `S.botScores(randi(numel(S.botScores), nB, 1))` (bootstrap, Ch 4 P1 Ex 10) |
| A bot's drift speed (exp4) | Uniform(0, 2), mean 1 | `2*rand(numel(iBtr), 1)` |
| Synthetic accounts (V5) | humans Normal(0, 1), bots Normal(1, 1) | `randn(2000, 1) + 1` and `randn(2000, 1)` |

## 6. State variables
- **The trained detector:** the logistic regression's weights (`mdl`), and its thresholds `t1` and `t5`.
- **One simulated community** (exp2, exp3): the drawn scores `scores`, their labels `y`, and the four counts TP, FP, FN, TN.
- **Drift** (exp4): the week w; every bot's current features x_w and its speed u; the retrained model `mdlW` and its threshold `tW`, which change each week.

## 7. Equations and algorithms
**Logistic regression** (Ch 5 P2 slides 31–33): P(bot | x) = 1 / (1 + e^−(β₀ + βᵀx)), fitted with `fitglm` on standardized features.

**kNN:** score = the share of bots among the k nearest training accounts; k is the one with the lowest 5-fold cross-validation error.

**Account-age rule:** score = −age (younger is more suspicious). No training.

**Threshold for a false-alarm target α:** t = the (1 − α) percentile of the **out-of-fold** scores of the training controls, so about α of ordinary training accounts score above it.

**Metrics** (Ch 5 P2 slide 38), with flagged = score ≥ t:
- recall = TP / (TP + FN), the share of bots caught;
- false-alarm rate = FP / (FP + TN), the share of ordinary users flagged;
- precision = TP / (TP + FP), the share of flags that are real bots;
- F1 = 2 · precision · recall / (precision + recall);
- accuracy = (TP + TN) / N.

**AUC** (rank formula): A = (sum of the bots' ranks − n_B(n_B + 1)/2) / (n_B · n_H), the chance a random bot outscores a random ordinary account.

**Bayes' rule for precision** (Ch 3 slide 34), with TPR = recall and FPR = false-alarm rate:

precision(π) = π·TPR / (π·TPR + (1 − π)·FPR).

TPR and FPR don't depend on π, but precision does. That is the class-imbalance effect.

**Accuracy of "call everyone human"** = 1 − π. The detector's expected accuracy is π·TPR + (1 − π)·(1 − FPR).

**Cost-based threshold** (exp3), at bot share π₀ = 5% and for each cost ratio k:

cost(t) = 1000 · [ π₀ · P(bot score < t) · k + (1 − π₀) · P(human score ≥ t) ],

computed on the training out-of-fold scores; the threshold is the t in the grid with the lowest cost.

**Drift** (exp4): a bot's standardized features after w weeks are

x_w = x + min(1, δ·w·u)·(μ_human − x), with u ~ U(0, 2),

so each bot closes an average of δ of the gap to the typical ordinary account each week.

**Confidence intervals** (Ch 3 slide 76): mean ± 1.96·s/√R over R replications (R = 500 in exp2 and exp3, 100 in exp4 and V5). Bootstrap intervals use the 2.5th and 97.5th percentiles of the resampled values (10,000 in exp1, 2,000 in exp5 and V6).

## 8. Flowchart (the whole pipeline, `main.m`)
```
 ┌───────────────────────────────┐
 │ data: reddit_accounts.csv     │
 │ 3,266 accounts, 34 features   │
 └───────────────┬───────────────┘
                 ▼
 ┌───────────────────────────────┐
 │ prepare (loadRedditData)      │
 │ fill gaps with training       │
 │ medians, standardize with     │
 │ training mean and std         │
 └───────────────┬───────────────┘
                 ▼
 ┌───────────────────────────────┐
 │ train (exp1)                  │
 │ logistic regression, kNN      │
 │ (k by 5-fold CV), age rule    │
 └───────────────┬───────────────┘
                 ▼
 ┌───────────────────────────────┐
 │ out-of-fold threshold (exp1)  │
 │ score each training account   │
 │ with a model that never saw   │
 │ it; t5 = 95th percentile of   │
 │ the ordinary accounts' scores │
 └───────────────┬───────────────┘
                 ▼
 ┌───────────────────────────────┐
 │ score the test accounts once  │
 │ AUC, recall, false alarms,    │
 │ precision, bootstrap CIs;     │
 │ save model + scores           │
 └───────────────┬───────────────┘
                 ▼
 ┌───────────────────────────────┐
 │ vv_checks V1-V6: PASS/FAIL    │
 └───────────────┬───────────────┘
                 ▼
 ┌─────────────────────────────────────────────────────────────┐
 │ experiments (500 replications, 100 for drift; same seeds)   │
 │ exp2 class imbalance: communities of 1,000 at 0.5-28% bots  │
 │ exp3 threshold policies: 1/5/10% targets, cost k=1/5/10/20  │
 │ exp4 drift: bots move toward ordinary, static vs retrained  │
 │ exp5 forward test (only if pending_verdicts.csv exists)     │
 └─────────────────────────────────────────────────────────────┘
```

**One simulated community** (inside exp2 and exp3):
```
 set seed (same seeds for every setting)
   → nB = round(π·N) bots, nH = N − nB ordinary accounts
   → draw nB real bot test scores and nH real ordinary test scores, with replacement
   → flag every score ≥ t
   → count TP, FP, FN, TN → precision, recall, false-alarm rate, F1, accuracy
 repeat R = 500 times → mean and 95% CI
```

## 9. Outputs and performance measures
- **Detector (exp1):** AUC, recall, false-alarm rate and precision at the 1% and 5% targets, with 95% bootstrap CIs (B = 10,000); confusion chart; kNN CV curve; precision and recall against the threshold.
- **Class imbalance (exp2):** precision (simulated, with CI, and Bayes' rule), recall, false-alarm rate, F1, accuracy, accuracy of "call everyone human".
- **Threshold policies (exp3):** each policy's threshold, missed bots and false alarms per 1,000 accounts (with CIs), total cost for each k.
- **Drift (exp4):** recall (with CI), false-alarm rate and AUC for each week, static and retrained.
- **Forward test (exp5):** the same grades as exp1, on the later-judged accounts.

## 10. Experimental factors
| Factor | Levels | Experiment |
|---|---|---|
| Detector | logistic, kNN (CV-chosen k), age rule | 1 |
| False-alarm target | 1%, 5% (exp1); 1%, 5%, 10% (exp3) | 1, 3 |
| Bot share π | 1, 2, 5, 10, 20, 28% | 2 |
| Cost ratio k | 1, 5, 10, 20 | 3 |
| Week w and defense | weeks 0–8; static vs weekly retrained | 4 |

## 11. Changes since the first version
- **Scope (Dec 3, 2026):** the project is now focused on course idea #24, intrusion detection. Everything is about the detector's two kinds of mistakes, class imbalance and drift.
- **No fitted score distribution:** simulated communities draw real test scores, so they keep the real detector's mistakes, including its skew, with no distributional assumption.
- **Fair thresholds in exp4:** the retrained detector now sets its threshold from out-of-fold scores, the same way as the static one, so at week 0 the two are identical.
- **The earlier AUC is not used as a benchmark:** an earlier analysis with a different model and pipeline is not comparable. On this project's data, logistic regression gets a held-out AUC of 0.852. A gradient-boosted model, outside the course, gets 0.87 on the same time split (Python check), so the features, not the model, set the limit.
