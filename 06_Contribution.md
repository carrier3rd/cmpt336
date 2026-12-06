# Individual Contribution Statement

**Name:** [your name] · **Project:** Catching Bots Before They Spread · **Team:** solo (approved by the instructor)

I completed every part of this project myself:
- **Problem and proposal:** chose the system (bot detection on Reddit, set up as an intrusion-detection problem), wrote the research questions and the originality statement.
- **Data:** collected and labelled the Reddit account data in my earlier independent research. For this project I prepared it: removed a leakage feature, used the time-based train/test split, and applied median imputation and standardization with training statistics only.
- **Machine learning:** trained and compared logistic regression, kNN (k by cross-validation) and an account-age rule, set thresholds from out-of-fold training scores, and computed bootstrap confidence intervals.
- **Simulation:** built simulated communities from the real test scores (bootstrap) at different bot shares, compared threshold policies on them, and simulated bots that drift week by week.
- **Verification and validation:** hand-counted confusion matrix, brute-force AUC, extreme-threshold and threshold-target checks; synthetic data with a known AUC; a bootstrap check; precision against Bayes' rule.
- **Experiments:** designed and ran the experiments, with 500 replications each in exp2 and exp3 (100 in exp4) and common random numbers.
- **Report and presentation:** wrote the report, made the figures and slides, and gave the presentation.

[If you want to disclose tool use, add a line here, as the syllabus or your instructor requires.]
