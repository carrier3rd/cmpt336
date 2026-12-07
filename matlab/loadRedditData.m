function D = loadRedditData(csvFile)
%the loadRedditData function uses 1 parameter: the path to the account table
%(csvFile, data/reddit_accounts.csv)
%it returns a struct (D) with the feature matrices ready for the detectors:
%   D.Xtr_s, D.ytr   training accounts, standardized
%   D.Xte_s, D.yte   test accounts, standardized with the TRAINING mean and std
%   D.Xpend_s        accounts Bot Bouncer had not decided on yet (no label)
%   D.names          the 34 feature names, D.mu and D.sd for scaling new data
%
%this is the data-prep pipeline from chapter 5 part 1 (slide 27): fill the gaps
%with the training medians, then standardize with the training mean and std.
%the one change is the split: the data already comes split (training = bots
%studied in earlier rounds of the research, test = fresh bans never examined,
%ordinary accounts divided at random), so cvpartition is not needed here
%(comment corrected Dec 7, 2026: it used to say the split was by ban date)
%
% IN PLAIN WORDS
%this file reads the spreadsheet of real Reddit accounts and gets it ready for
%the detectors. each row is one account; each column is one measured habit (a
%"feature"), like how many comments it made or how old it is. the label says
%1 = banned as a bot, 0 = ordinary account
%"training" accounts are the ones the detector learns from; "test" accounts are
%kept aside to check it honestly (2,336 training with 114 bots, 668 test with 190)
%it fills in blanks and puts every feature on the same scale, then hands the
%result back to exp1 and exp4

%read the CSV file into a table (one row per account, one column per field)
T = readtable(csvFile, 'TextType', 'string');
names = T.Properties.VariableNames(5:end); %columns 1-4 are id, split, label
%and aged, everything after that is a feature
%X = the numbers only (a matrix: accounts down, features across); y = the labels
X = T{:, names};
y = T.label;

%true/false lists saying which rows belong to each group (the split column)
tr = T.split == "train";
te = T.split == "test";
pe = T.split == "pending";

%cut X into the three groups using those lists
Xtr = X(tr, :); Xte = X(te, :); Xpe = X(pe, :);

% chapter 5 slide 27: the medians come from the training rows only, and the
% same medians fill the gaps in every other set, so nothing about the test
% accounts leaks into the preparation
% (the median is the middle value when a column is sorted; 'omitnan' skips
% blanks while computing it. "leak" = test information sneaking into training)
med = median(Xtr, 'omitnan');
Xtr = fillmissing(Xtr, 'constant', med);
Xte = fillmissing(Xte, 'constant', med);
Xpe = fillmissing(Xpe, 'constant', med);

% standardize with the training mean and std (slide 27, step 4 of slide 31)
% standardizing = for every feature, subtract its average and divide by its
% standard deviation (its typical spread). afterwards 0 means "average" and
% 1 means "one typical spread above average", so a feature counted in days
% and one counted in posts can be compared fairly
mu = mean(Xtr); sd = std(Xtr);
sd(sd == 0) = 1; %a feature that never changes in training would divide by 0
D.Xtr_s = (Xtr - mu) ./ sd;
D.Xte_s = (Xte - mu) ./ sd;
D.Xpend_s = (Xpe - mu) ./ sd;
% pack everything the experiments need into the output struct D
D.ytr = y(tr);
D.yte = y(te);
D.names = names;
D.mu = mu; D.sd = sd;
D.ageCol = find(strcmp(names, 'true_age')); %used by the simple age rule
% the raw (not standardized) account ages in days, for the age rule in exp1
D.trueAgeTr = Xtr(:, D.ageCol);
D.trueAgeTe = Xte(:, D.ageCol);
end
