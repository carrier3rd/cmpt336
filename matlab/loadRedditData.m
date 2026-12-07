% loadRedditData: reads the account table and prepares it (Ch 5 Part 1, slide 27)
% returns D, a struct with the training and test features and labels
function D = loadRedditData(csvFile)
T = readtable(csvFile, 'TextType', 'string');   % T = the account table, one row per account
names = T.Properties.VariableNames(5:end);   % names = the 34 feature names (columns 1-4 are id, split, label, aged)
X = T{:, names};   % X = the feature values (accounts down, features across)
y = T.label;   % y = the labels (1 = bot, 0 = ordinary, -1 = pending)
tr = T.split == "train";   % tr = which rows are training accounts
te = T.split == "test";   % te = which rows are test accounts
pe = T.split == "pending";   % pe = which rows are pending accounts
Xtr = X(tr, :); Xte = X(te, :); Xpe = X(pe, :);   % Xtr, Xte, Xpe = the features of each group
med = median(Xtr, 'omitnan');   % med = each feature's median in the TRAINING set
Xtr = fillmissing(Xtr, 'constant', med);   % fill blanks with the training medians
Xte = fillmissing(Xte, 'constant', med);
Xpe = fillmissing(Xpe, 'constant', med);
mu = mean(Xtr); sd = std(Xtr);   % mu, sd = each feature's training mean and standard deviation
sd(sd == 0) = 1;   % avoid dividing by zero for a feature that never varies
D.Xtr_s = (Xtr - mu) ./ sd;   % Xtr_s = standardized training features
D.Xte_s = (Xte - mu) ./ sd;   % Xte_s = test features, standardized with the training mean and sd
D.Xpend_s = (Xpe - mu) ./ sd;   % Xpend_s = pending features, standardized the same way
D.ytr = y(tr);   % ytr = training labels
D.yte = y(te);   % yte = test labels
D.names = names;
D.mu = mu; D.sd = sd;
D.ageCol = find(strcmp(names, 'true_age'));   % ageCol = which column holds the account age
D.trueAgeTr = Xtr(:, D.ageCol);   % trueAgeTr = raw training ages in days (for the age rule)
D.trueAgeTe = Xte(:, D.ageCol);   % trueAgeTe = raw test ages in days
end
