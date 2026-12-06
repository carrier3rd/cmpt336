# Project Proposal — CMPT 336 Simulation and Modeling

**Title:** Catching Bots Before They Spread: An Intrusion-Detection Simulation of Reddit Bot Detection

**Team members:** [your name] — [add teammates if any]

**Course project idea:** #24, Intrusion Detection System Simulation ("generate or use network-event features, train detection models in MATLAB, and analyze false alarms, missed attacks, precision, recall, and class imbalance"), applied to bots on Reddit.

## 1. Problem statement
Online communities such as Reddit are targeted by automated and bought accounts that post spam, scams and coordinated political content. A community-run service, Bot Bouncer, reviews suspicious accounts and bans confirmed bots. This is an intrusion-detection problem: the "intruders" are bot accounts, the "events" are each account's posting behaviour, and the detector has to raise an alarm on bots without raising too many alarms on ordinary users.

Every detector makes two kinds of mistakes: a **missed bot** (it gets through) and a **false alarm** (an ordinary user is flagged). Where the threshold sits decides how many of each. And because bots are rare, even a good detector can produce mostly false alarms. This project trains bot detectors in MATLAB on real accounts and then uses simulation to measure those mistakes under different bot shares, threshold policies and bots that change over time.

## 2. Motivation
Detection results are often reported as a single accuracy or AUC number. That hides the questions a real community cares about: how many bots slip through, how many innocent users get flagged, and what share of flags are real. Those numbers depend on how common bots are (class imbalance), on where the threshold is put, and on whether bots change their behaviour after the detector is built. A simulation lets us vary each of these safely, on a real detector, and measure the uncertainty with repeated runs.

## 3. Originality statement
The system, dataset and questions are our own. The data is a real, de-identified dataset from our independent Reddit research: 3,266 accounts from political and streaming communities, each described by 34 behavioural features (posting rhythm, subreddit spread, account age, text style and others), with 304 accounts banned as bots by Bot Bouncer and 2,700 random community accounts as controls. The train/test split is by time: the test bots were banned later than the training bots. No lecture, lab or homework example uses this dataset or these questions. Course methods (logistic regression, kNN, cross-validation, the confusion matrix, bootstrap resampling, Bayes' rule, common random numbers) are used as building blocks.

## 4. Research questions
1. How well can a classifier trained on behavioural features separate banned bots from ordinary accounts, and what does each false-alarm target cost in missed bots?
2. **Class imbalance:** as bots get rarer, what happens to precision (the share of flags that are real bots), recall and accuracy? Does simulated precision follow Bayes' rule?
3. **Threshold policy:** how do false-alarm targets and cost-based thresholds trade missed bots against false alarms per 1,000 accounts?
4. **Drift:** if bots change their behaviour toward that of ordinary users, how fast does a static detector get worse, and how much does retraining every week help?
5. (Optional) **Forward test:** does the frozen detector work on accounts whose verdicts came in after it was built?

## 5. Proposed model
- **Data:** each account is one row of 34 features and a label (1 = banned bot, 0 = ordinary). Gaps are filled with training medians and features are standardized with training statistics.
- **Detectors:** logistic regression, kNN (k chosen by 5-fold cross-validation) and a simple account-age rule. Each gives an account a score; higher means more likely a bot.
- **Threshold:** an account is flagged when its score is at or above a threshold *t*. Thresholds are set from out-of-fold scores on the training accounts, never from the test accounts.
- **Simulated communities:** a community of N accounts with a chosen bot share π is built by drawing real test accounts' scores at random, with replacement, from the right class (bootstrap). The simulated detector therefore makes the real detector's mistakes.
- **Drift:** each week, each bot's features move part of the way toward those of a typical ordinary account; each bot has its own random speed.
- **Outputs:** the confusion matrix (caught bots, missed bots, false alarms, correctly passed users), recall, false-alarm rate, precision, F1, accuracy, AUC, and missed bots and false alarms per 1,000 accounts.

## 6. MATLAB methods (course areas)
| Course area | Use in the project |
|---|---|
| MATLAB programming (Ch 1–2) | scripts and functions, structs, tables, basic plots (`plot`, `bar`, `histogram`, `confusionchart`), a reproducible `main.m` with a README |
| Probability and random generation (Ch 3) | bootstrap resampling, random draws with fixed seeds, the normal distribution (a synthetic check with a known answer), Bayes' rule for precision, 95% confidence intervals |
| Machine learning (Ch 5) | standardization, logistic regression (`fitglm`), kNN (`fitcknn`), k-fold cross-validation, confusion matrix, precision/recall/F1, ROC/AUC, cost-based thresholds |
| Cybersecurity simulation (Ch 14) | detection as a defense; attackers (bots) that adapt over time; comparison of defensive policies with the same random draws |

Machine learning and cybersecurity are from the later half of the course.

## 7. Planned experiments and metrics (every simulated experiment is replicated, 500 times in exp2 and exp3 and 100 times in exp4, with 95% confidence intervals; the plan started at 30 and was raised on Dec 3, before the run)
1. **Detector comparison on real data:** logistic regression vs kNN vs the account-age rule. Metrics: AUC, recall, false-alarm rate and precision at 1% and 5% false-alarm targets, confusion matrix, with bootstrap CIs.
2. **Class imbalance:** bot share 1%, 2%, 5%, 10%, 20% and 28%, communities of 1,000 accounts. Metrics: precision (against Bayes' rule), recall, false-alarm rate, F1, accuracy (against "call everyone human").
3. **Threshold policies:** false-alarm targets of 1%, 5% and 10%, and cost-based thresholds where a missed bot costs k = 1, 5, 10 or 20 false alarms. Metrics: missed bots and false alarms per 1,000 accounts, total cost.
4. **Drift:** bots move 8% of the way toward a typical ordinary account per week, weeks 0–8. Static detector vs weekly retrained. Metrics: recall, false-alarm rate and AUC per week.
5. **Forward test (optional):** the frozen detector on accounts judged after the data was frozen.

## 8. Verification and validation plan
- **Verification:** the metric code gives the right counts on a tiny example worked out by hand; the AUC code matches counting every bot-human pair; extreme thresholds flag everyone or no one; a threshold set for 5% false alarms really passes about 5% of training humans.
- **Validation:** on made-up data where the right AUC is known from theory (two normal classes one standard deviation apart), logistic regression recovers it; the bootstrap is centred on the real value; simulated precision follows Bayes' rule.

## 9. Responsibilities
[If solo: all parts by [name]. If a team: split as data and ML / simulation and V&V / experiments and report, with everyone presenting.]

## 10. Data ethics
The dataset holds no usernames: accounts are hashed identifiers, and only aggregate results are reported. Bot labels come from Bot Bouncer's public ban list. No account is named.
