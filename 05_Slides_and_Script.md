# 7-minute version (Dec 6, 2026; this is what gets presented)

The talk is about 7 minutes, to classmates, so the main deck covers what is unique to this project. Course-method slides are in the backup section at the end of the deck, for questions. The *Say* lines below are the deck's speaker notes. Times are a guide (about 7 minutes with the kNN slide; trim slide 4 or 11 if you run long).

**Slide 1 — Title: Catching Bots Before They Spread (0:00–0:30)**
- *Say:* "We live in a time when the ability to spread misinformation and disinformation is constantly evolving, and a lot of people are worried about it. On platforms like Reddit there's no real way for an ordinary user to find out whether the person they're talking to is even a person. Services like Bot Bouncer only review accounts that someone reports, and even then the verdicts take time. That uncertainty can feed distrust in academic and governmental institutions. This project uses the fundamental building blocks this class gave me to build a detector that can check every account, and to show people where its alarms can be trusted and where they can't."

**Slide 2 — Why This Matters (0:30–0:50)**
- *Say:* "So here's the gap: most accounts are never checked, and the bots keep changing. My question was whether a detector built with this class's tools can check every account automatically, and what it costs when it gets things wrong."

**Slide 3 — My Data: Real Reddit Accounts, Real Bans (0:50–1:10)**
- *Say:* "This is my own data from earlier Reddit research, not a class example. Bot Bouncer's bans are my labels: 304 bots and 2,700 ordinary accounts. The training set is about 5% bots and the later test set 28%."

**Slide 4 — Types of Bots and the Habits That Give Them Away (1:10–1:40)**
- *Say:* "There are a few main kinds of bots on Reddit, and each leaves different traces. Karma farmers copy popular posts to build up karma before the account is sold. AI-written accounts post language-model text. Bought or repurposed accounts are old, quiet accounts that suddenly wake up somewhere new. Political or influence accounts push a line or state media. And spam bots post fast, on a schedule. My 34 features are built to catch each of these. My labels only say bot or not, so this is how bots work, not something the detector sorted. One feature I removed on purpose: the share of posts moderators had already removed, because that's partly a result of being caught."

**Slide 5 — From Class Code: Split by Time, Not at Random (1:40–2:00)**
- *Say:* "I split the training and test data by time, not at random. Bots banned around the same time often behave alike, since they're usually from the same campaign. A random split would put some in training and their near-twins in test, so the detector would be tested on bots it had basically already seen. With the time split it learns from earlier bans and is tested on later ones, which is how it would actually be used."

**Slide 6 — From Class Code: A Threshold Set by a False-Alarm Budget (2:00–2:20)**
- *Say:* "In class the threshold was 0.5. With rare bots that number is arbitrary. I set it the way intrusion detectors are tuned: decide how many false alarms you can afford, here 5% of ordinary users, and take the score only 5% of ordinary training accounts beat. Those scores come from cross-validation, so each account is scored by a model that never saw it, and the test set is never touched. The threshold came out at 0.141, and a check confirms exactly 5% of training humans pass it."

**Slide 7 — Experiment 1: Which Detector Works Best? (2:20–2:55)**
- *Say:* "I tried three detectors. Logistic regression wins: in about 85 of 100 random bot-versus-human pairs, the bot scores higher. kNN gets 0.73; I'll show why on the next slide. The simplest rule, 'new accounts are suspicious', barely beats a coin flip at 0.58. Logistic regression uses account age too, but combined with 33 other habits, so age alone clearly isn't enough, probably because bot operators reuse old accounts. And the honest surprise: the threshold set for 5% false alarms flagged 9.8% of the later ordinary accounts, because ordinary users changed too."

**Slide 8 — Why kNN Lost to Logistic Regression (2:55–3:20)**
- *Say:* "Why did kNN lose? kNN scores an account by how many of its 5 most similar training accounts are bots. Two problems. First, with 34 features every account is far from every other, so the nearest neighbours aren't really that similar, and only about 1 in 20 training accounts is a bot, so a bot's neighbours can easily be mostly humans. Second, with 5 neighbours there are only six possible scores, so it can't rank accounts finely. Logistic regression learns one weight per habit and gives a smooth score, so it ranks much better: AUC 0.85 against 0.73."

**Slide 9 — From Class Code: Real Scores Instead of Coin Flips (3:20–3:40)**
- *Say:* "The class version decides each alarm with a coin flip, using made-up rates: 95% for an attack, 5% for a normal event. My version draws my detector's actual scores on real Reddit accounts, so every alarm in my simulation is a mistake my detector really makes. Here's what that shows."

**Slide 10 — Experiment 2: Class Imbalance & Bayes' Rule (3:40–4:25)**
- *Say:* "I change how rare bots are, from 0.5% to 28%, with 500 communities of 1,000 at each level. Recall and false alarms barely move, but precision, the share of alarms that are real bots, collapses: 70% at 28% bots, under 6% at 1%. At 1% bots only about 1 alarm in 18 is a real bot. My simulated line sits right on the Bayes' rule formula from Chapter 3, within a quarter of a percentage point. And accuracy is a trap: at 1% bots, calling everyone human is 99% accurate and catches nothing."

**Slide 11 — From Class Code: Policies Become Thresholds (4:25–4:45)**
- *Say:* "Chapter 14 compared security policies, like hiring a second analyst, by running each on the same simulated attacks. I did the same, but my policies are thresholds: either 'flag at most 5% of normal users', or 'a missed bot costs as much as k false alarms'. All seven are judged on the same 500 communities."

**Slide 12 — Experiment 3: Where Should the Threshold Go? (4:45–5:20)**
- *Say:* "Going from the strictest policy to the loosest, missed bots drop from 35 to 11 per thousand accounts, but false alarms jump from 18 to 207. That's about eight innocent users flagged for every extra bot caught. There's no right threshold, just a price, and the community has to decide what it's willing to pay."

**Slide 13 — Experiment 4: Bots That Adapt (Concept Drift) (5:20–5:55)**
- *Say:* "Attackers adapt. Each week every bot moves about 8% of the way toward looking like a normal account, at its own random speed. The detector that's never updated drops from catching 57% of bots to 17% by week 8. One retrained every week on last week's bans holds about 20% and keeps a better AUC, but it's always a week behind. At week 0 both are identical, so the comparison is fair."

**Slide 14 — What This Means (5:55–6:45)**
- *Say:* "If I published a list of accounts my detector flagged, the worst mistake would be calling a real person a bot. Even my strictest threshold flags about 18 innocent users per thousand. And it gets harder over time: account age alone barely beats a coin flip, and as bots adapt, the catch rate falls from 57% to 17% in eight weeks. So a flag should be a reason to look closer, never a public verdict. And before trusting any of these numbers, I checked the code against hand counts, brute force and known theory, and all six checks passed."

**Slide 15 — Questions? (6:45–7:00)**
- *Say:* "Thank you. Happy to take questions. (Backup slides after this one: course areas, pipeline, research questions, the bootstrap, the six checks, and the kNN and threshold-sweep charts.)"

**Backup slides (not presented; for questions):** Research Questions; Course Areas Used; Model: The Simulation Pipeline; From Class Code: The Bootstrap, on Real Accounts; Verification & Validation (vv_checks); Backup Slide (Q&A Only): kNN CV & Threshold Sweep.

---

# Full-length version (13–14 minutes; kept for reference, not presented)

# Presentation: slide plan and speaker script (target 13–14 minutes)

Each slide below has its on-screen content and what to say. Times are cumulative. All numbers are from the Dec 6, 2026 MATLAB Online run (`results/main_output.txt`, `results_notes.md`), and all figures are in `results/`.

---
**Slide 1 — Title (0:00–0:30)**
- *Screen:* "Catching Bots Before They Spread: An Intrusion-Detection Simulation of Reddit Bot Detection", your name, CMPT 336, "course idea #24".
- *Say:* "My project is idea 24 from the list, an intrusion detection system, but the intruders are bots on Reddit and the data is real."

**Slide 2 — The problem: an intrusion detector for bots (0:30–1:30)**
- *Screen:* accounts → detector → score → above the threshold? → alarm / pass. A 2×2 box: caught bot, missed bot, false alarm, correctly passed.
- *Say:* "An intrusion detection system watches events and raises an alarm on the bad ones. Here every account is an event, described by 34 habits, and the bad ones are bots: spam, scams, coordinated accounts. The detector gives each account a score, and if the score is over a threshold, it raises an alarm. It can be wrong two ways: it can miss a bot, or it can flag an ordinary person. Idea 24 asks exactly about those: false alarms, missed attacks, precision, recall and class imbalance. That's what I measure."

**Slide 3 — Research questions (1:30–2:00)**
- *Screen:* 1. which detector? 2. what happens when bots are rare? 3. where should the threshold go? 4. what happens when bots adapt? (5. forward test, optional)
- *Say:* "Four questions: which detector is best; what class imbalance does to the numbers; how to choose the threshold; and what happens when bots change to look normal."

**Slide 4 — Data (2:00–3:00)**
- *Screen:*
  - 3,266 real Reddit accounts, hashed ids;
  - 304 banned by Bot Bouncer, 2,700 ordinary controls;
  - 34 behavioural features;
  - split by time: train 2,336 (114 bots) / test 668 (190 bots);
  - one leaky feature removed.
- *Say:* "This is my own data from earlier Reddit research, so it's not a class example. Bot Bouncer is a community service that bans bots, so its bans are my labels. The test bots were banned later than the training bots, so the test asks whether the detector works on bots it hasn't seen. I removed one feature, the share of posts already removed, because that's partly a result of being caught, so it would hand the model the answer."

**Slide 4b — The 34 features (deck slide 5, added Dec 6; about 30 s)**
- *Screen:* six group boxes: activity & rhythm (5), where it posts (5), account age (2), text style (9), political content & links (3), sudden change around the study window (10); callout: the leaky feature removed and the redundant `items` column.
- *Say:* "Here is what the detector actually sees: 34 measured habits in six groups. How much and how regularly an account posts, where it posts, how old it is, how it writes, what political content and links it pushes, and whether it suddenly changed around the study window, like a dormant account that wakes up and starts posting somewhere new. One feature I removed on purpose: the share of posts moderators had already removed, because that's partly a result of being caught."

**Slide 5 — Course areas (3:00–3:20)**
- *Screen:* a table:

| Area | Use |
|---|---|
| Ch 1–2 MATLAB | the whole pipeline, `main.m` |
| Ch 3 probability and random generation | bootstrap, random draws, normal distribution check, Bayes' rule, CIs |
| Ch 5 machine learning | `fitglm`, kNN, cross-validation, confusion matrix, ROC/AUC, cost-based thresholds |
| Ch 14 cybersecurity | detection as a defense, attackers that adapt |
- *Say:* "Four course areas: MATLAB for everything; probability for the random draws, Bayes' rule and the confidence intervals; machine learning for the detectors; and the Chapter 14 attack-and-defense view, where the bots are attackers that adapt."

**Slide 6 — Model: the pipeline (3:20–4:30)**
- *Screen:* the flowchart: data → standardize → train → out-of-fold threshold → score the test accounts → experiments. Next to it: "one simulated community = 1,000 accounts drawn from the real test scores; 500 replications (100 for drift)".
- *Say:* "First I fill gaps and standardize with training numbers only, the Chapter 5 recipe. Then I train three detectors. The important step is the threshold: I never pick it on the test set. I use cross-validation so every training account gets a score from a model that never saw it, and the 5% threshold is the score only 5% of ordinary training accounts beat. For the simulation, I build communities of 1,000 accounts by drawing real test scores at random, from bots and from ordinary accounts, in whatever mix I want. So the simulated detector makes the real detector's mistakes. Every setting runs 500 times (100 times for drift), with the same seeds for every setting."

**Slides 6b–6f — From class code (deck slides 8–12, added Dec 6; about 30 s each, one block you can cut or move)**
Each slide shows the class slide's code on top, the project's code below, and three short "why" points. Talking points are in each slide's speaker notes.
- 6b (deck 8) Split by time, not at random: Ch 5 P1 slide 27 `cvpartition(y, 'HoldOut', 0.3)` → `T.split == "train"` (loadRedditData).
- 6c (deck 9) Threshold set by a false-alarm budget: Ch 5 P2 slide 33 `pte >= 0.5` → `prctile(oofLR(D.ytr == 0), 95)` (exp1).
- 6d (deck 10) The bootstrap on real accounts: Ch 4 P1 Example 10 → resample test bots and humans separately, 10,000 times (exp1).
- 6e (deck 11) Real scores instead of coin flips: Ch 3 slide 34 `rand(N,1)<tpr` → `S.botScores(randi(...))` (exp2).
- 6f (deck 12) Policies become thresholds: Ch 14 slide 36 `policies = [...]` → `names = ["FA 1%", ..., "k=20"]; tAll = [tFA, tCost]` (exp3).

**Slide 7 — Experiment 1: which detector? (4:30–5:45)**
- *Screen:* the detector table and the confusion chart (`exp1_confusion.png`).

| Detector | AUC | Recall @ 5% | False alarms @ 5% | Precision @ 5% |
|---|---|---|---|---|
| Logistic regression | 0.852 | 0.574 | 0.098 | 0.699 |
| kNN (k = 5) | 0.728 | 0.342 | 0.031 | 0.813 |
| Account-age rule | 0.578 | 0.321 | 0.069 | 0.649 |

- *Say:* "Logistic regression wins: AUC 0.85, with a bootstrap interval from 0.82 to 0.88. That means in 85 of 100 random bot-versus-human pairs, the bot scores higher. kNN, with k = 5 chosen by cross-validation, gets 0.73, and the 'young account' rule is barely better than a coin flip. At the 5% threshold it catches 109 of 190 test bots, 57%. One honest miss: on the test set that threshold flags 9.8% of ordinary accounts, not 5%. The later ordinary accounts score higher than the training ones did, so a threshold set on one period doesn't hold exactly on the next."

**Slide 8 — Verification and validation (5:45–7:00)**
- *Screen:* the six checks — **all 6 PASS**:
  - V1 confusion matrix on 8 accounts counted by hand (TP 3, FP 2, FN 1, TN 2) -> **PASS**;
  - V2 AUC equals counting all 90,820 bot-human pairs (0.852037 vs 0.852037) -> **PASS**;
  - V3 threshold 0 flags everyone (1.00 / 1.00), 1.1 flags no one (0.00 / 0.00) -> **PASS**;
  - V4 the 5% threshold passes **0.0500** of training ordinary accounts -> **PASS**;
  - V5 synthetic data: theory 0.7602, logistic regression **0.7597** (95% CI [0.7582, 0.7611]) -> **PASS**;
  - V6 bootstrap mean **0.5748** vs real 0.5737 -> **PASS**.
- *Say:* "Before trusting any number I tested the tools — all six checks passed. Verification means I built it right: the metric code matches a tiny example I counted on paper, the fast AUC formula matches counting every bot-human pair to six decimal places, the extreme thresholds do the obvious thing, and the 5% threshold lets 5.00% of training ordinary accounts through, right on target. Validation means it behaves the way theory says: I made fake data, two normal bell curves one standard deviation apart, where math says the AUC must be 0.7602, and logistic regression gets 0.7597 with theory inside the 95% confidence interval. And in the next experiment, the simulated precision has to match Bayes' rule."

**Slide 9 — Experiment 2: class imbalance (7:00–8:45)**
- *Screen:* `exp2_precision.png` (simulated precision with CI lines and Bayes' rule, 0.5% to 28% bots) and `exp2_accuracy.png`.
- *Say:* "Now I change how rare bots are, from 0.5% to 28%, with 500 communities of 1,000 at each level. Recall and the false-alarm rate barely move — about 0.575 and 0.098 — because they're counted inside each class. But precision, the share of alarms that are real bots, collapses as bots get rarer: 69.6% at 28%, 23.7% at 5%, down to 5.7% at 1% (and 2.9% at 0.5%). The simulated line sits right on Bayes' rule, within 0.0025 everywhere, which is the Chapter 3 base-rate slide in a new setting. And accuracy is a trap: at 1% bots, a 'detector' that calls everyone human is 99% accurate and catches nothing, while mine scores 89.9%. That's why intrusion detection doesn't use accuracy."

**Slide 10 — Experiment 3: where to put the threshold (8:45–10:15)**
- *Screen:* `exp3_errors.png` (missed bots and false alarms per 1,000 for the 7 policies) and `exp3_cost.png` (total cost when a missed bot costs 10 false alarms).
- *Say:* "Every threshold trades the two mistakes. I tried two ways of choosing it, both on training data only. One: 'flag at most 1, 5 or 10% of ordinary users.' Two: 'a missed bot costs k false alarms, pick the cheapest threshold', for k = 1, 5, 10 and 20. Then I ran each one on the same 500 communities at 5% bots. Going from the 1% false-alarm target to k = 20, missed bots drop from 35.4 to 11.3 per 1,000, but false alarms jump from 18.0 to 206.6 per 1,000. At k = 10, the lowest test cost is around 303–305 for the k = 5 and FA 5% thresholds, slightly beating the training-chosen k = 10 threshold (311.6) because of human score drift. So there's no single right threshold: it depends on how much a missed bot costs compared with bothering an innocent user, and that's a decision for the community."

**Slide 11 — Experiment 4: bots adapt (10:15–11:30)**
- *Screen:* `exp4_drift.png` (recall by week, static vs retrained, with CI lines); a small table of weeks 0 and 8 (static: 0.574 → 0.170, AUC 0.852 → 0.640; retrained: 0.574 → 0.196, AUC 0.852 → 0.713).
- *Say:* "Attackers adapt. Each week, every bot moves about 8% of the way toward looking like a normal account, each at its own random speed. At week 0 both detectors are the same model with the same threshold. The static one is never updated: its recall falls from 57.4% to 17.0% by week 8 (AUC 0.640). The retrained one learns every week from the bots banned the week before: it falls to 19.6% (AUC 0.713). Retraining helps — especially in preserving AUC — but it's always a week behind. I made the comparison fair: both detectors set their threshold the same way, from out-of-fold scores."

**Slide 12 — Experiment 5: forward test (DROPPED — `pending_verdicts.csv` not present)**
- *Note:* Drop this slide from the deck (give its 30 seconds to Slides 9–10 or Conclusions). If asked in Q&A, explain that the 262 pending accounts' later verdicts weren't available before the deadline, so `exp5_forward` cleanly skipped itself.

**Slide 13 — Conclusions and limitations (12:00–13:00)**
- *Screen:*
  - one AUC number hides the two mistakes that matter;
  - when bots are rare, most alarms are false (Bayes' rule) and accuracy misleads;
  - the threshold is a cost decision;
  - retraining slows the decay from adapting bots but doesn't stop it;
  - limitations: labels from Bot Bouncer, resampling one test set, simple drift, thresholds don't transfer exactly.
- *Say:* "The takeaway: judge a bot detector the way you'd judge an intrusion detector, by its missed attacks and false alarms at a realistic base rate, not by one accuracy number. Next I'd add regularization and features that adapting bots can't easily fake."

**Slide 14 — Demo / questions (13:00–14:00)**
- *Demo (recorded, or live if allowed):* run `vv_checks` and show the six PASS lines, or run `exp2_imbalance` and show the table and the precision plot appearing.
- *Say:* "Happy to take questions."

**Backup slide 15 (not presented, for Q&A only)**
- *Screen:* the kNN CV curve (`exp1_knn_cv.png`) and the precision/recall threshold sweep (`exp1_threshold_sweep.png`).
