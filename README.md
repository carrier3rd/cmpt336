# Catching Bots Before They Spread — CMPT 336 project

An intrusion-detection-style project (course idea #24) on real data: bot detectors trained in MATLAB on 3,266 real, de-identified Reddit accounts, then tested on false alarms, missed bots, precision, recall and class imbalance, with simulated communities, threshold policies and bots that change over time.

## How to run
1. MATLAB R2021a or later with the Statistics and Machine Learning Toolbox (`fitglm`, `fitcknn`, `cvpartition`, `crossval`, `confusionchart`, `prctile`, `tiedrank`, `normcdf`).
2. **The data is not in this repository** (see Data below). With a copy of `reddit_accounts.csv`, put it in a folder named `data` next to the `matlab` folder. `findDataFile.m` also looks in a few other places, and opens a file picker if it can't find it.
3. Open MATLAB in the `matlab/` folder and type `main`. It runs every step in order and writes tables (`.csv`) and figures (`.png`) to `results/`.
4. To run one step on its own, run `exp1_detectors` first (it saves `results/detectorScores.mat`, which every later step loads), then any of the others.

Every random step has a fixed seed, so a rerun reproduces every number.

## What runs, in order
1. `exp1_detectors`: trains and compares three detectors; saves the chosen one.
2. `vv_checks`: verification and validation checks V1–V6; each prints PASS or FAIL.
3. `exp2_imbalance`: class imbalance, bot share 0.5% to 28%.
4. `exp3_thresholds`: where to put the threshold (false-alarm targets and cost-based thresholds).
5. `exp4_drift`: bots that change over time; a static detector against one retrained every week.
6. `exp5_forward`: optional forward test on accounts judged later. It skips itself (no error) if `data/pending_verdicts.csv` is missing.

## Documents
`01_Proposal.md`, `02_ModelDesign.md` (assumptions, inputs, random variables, equations, flowchart), `03_ExperimentPlan.md` (experiments, seeds, why 500 replications), `04_Report_draft.md`, `05_Slides_and_Script.md` (the 7-minute talk first, then the full-length version), `06_Contribution.md`, `08_Code_From_Slides.md` (which slide each piece of code comes from, and what changed), `11_Findings.html`, `results_notes.md` (numbers from the MATLAB runs), and the presentation deck `Catching_Bots_CMPT336.pptx`.

`results/` holds the output of the Dec 6, 2026 run: `main_output.txt` (everything MATLAB printed), the four result tables (`.csv`) and the eight figures (`.png`). `detectorScores.mat` is not included; `exp1_detectors` recreates it.

## Files
| File | What it does | Built on (course material) |
|---|---|---|
| `data/reddit_accounts.csv` (not included) | 3,266 accounts: hashed id, split (train/test/pending), label (1 = banned bot, 0 = control, -1 = pending), 34 behavioural features | our own data collection |
| `matlab/findDataFile.m` | finds the data file wherever the project folder is | plain MATLAB (Ch 1–2) |
| `matlab/loadRedditData.m` | median imputation and standardization with training statistics only | Ch 5 Part 1, slide 27 |
| `matlab/metricsAt.m` | confusion counts, accuracy, precision, recall, F1, false-alarm rate at a threshold | Ch 5 Part 2, slides 38 and 40 |
| `matlab/aucScore.m` | AUC from ranks | new (AUC is on the slides as an idea only) |
| `matlab/exp1_detectors.m` | logistic regression, kNN (k by 5-fold CV), age rule; thresholds from out-of-fold training scores; bootstrap CIs; saves the model and scores | Ch 5 Part 2, slides 31–33, 38, 40, 43; Ch 3 slide 76 |
| `matlab/vv_checks.m` | V1 hand-counted confusion matrix, V2 brute-force AUC, V3 extreme thresholds, V4 threshold hits its target, V5 synthetic data with a known AUC, V6 bootstrap centred on the real value | Ch 5 Part 2 slide 38; Ch 3 (normal distribution) |
| `matlab/exp2_imbalance.m` | bot share 0.5–28%; 500 bootstrap communities of 1,000 accounts; precision against Bayes' rule; accuracy against "call everyone human" | Ch 4 Part 1 Ex 10 (bootstrap); Ch 4 Part 2 Ex 49 (common random numbers); Ch 3 slides 34 and 76 |
| `matlab/exp3_thresholds.m` | false-alarm targets 1/5/10% and cost-based thresholds k = 1/5/10/20; missed bots and false alarms per 1,000 accounts | Ch 5 Part 2 (cost-based thresholds); Ch 14 bar charts; Ex 49 |
| `matlab/exp4_drift.m` | bots drift toward ordinary behaviour week by week; static against weekly-retrained detector | Ch 5 Part 2, slides 32–33 (`fitglm`, `predict`) |
| `matlab/exp5_forward.m` | optional: the frozen exp1 detector on accounts whose verdicts came later | Ch 5 Part 2 metrics; exp1's bootstrap |
| `matlab/main.m` | runs everything in order, each step in its own workspace | plain MATLAB (Ch 1–2) |

## Settings that stay fixed
- Detector used after exp1: logistic regression, threshold set for a 5% false-alarm target on out-of-fold training scores.
- Simulated communities (exp2, exp3): 1,000 accounts each, 500 replications per setting, the same seeds for every setting.
- exp2 bot shares: 0.5, 1, 2, 3, 5, 7.5, 10, 15, 20 and 28%. exp3 bot share: 5%.
- exp4: 8% drift per week, weeks 0–8, 100 replications.
- Bootstraps: 10,000 resamples in exp1; 2,000 in exp5 and V6. V5: 100 synthetic fits.

## Data
The account data is not published here. Its ids are hashed usernames, and a public list of accounts labelled as bots could point at real people, including ordinary users wrongly flagged. Available on request for grading. Labels come from Bot Bouncer's public ban list, and only aggregates are reported.
