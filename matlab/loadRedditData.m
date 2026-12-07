% loads and prepares the account data (Ch 5 P1, slide 27)
function D = loadRedditData(csvFile)
T = readtable(csvFile, 'TextType', 'string');
names = T.Properties.VariableNames(5:end);   % 34 feature names
X = T{:, names};   % features
y = T.label;   % labels, 1 = bot
tr = T.split == "train";   % training rows
te = T.split == "test";   % test rows
pe = T.split == "pending";   % pending rows
Xtr = X(tr, :); Xte = X(te, :); Xpe = X(pe, :);
med = median(Xtr, 'omitnan');   % training medians
Xtr = fillmissing(Xtr, 'constant', med);
Xte = fillmissing(Xte, 'constant', med);
Xpe = fillmissing(Xpe, 'constant', med);
mu = mean(Xtr); sd = std(Xtr);   % training mean and std
sd(sd == 0) = 1;
D.Xtr_s = (Xtr - mu) ./ sd;   % standardized
D.Xte_s = (Xte - mu) ./ sd;
D.Xpend_s = (Xpe - mu) ./ sd;
D.ytr = y(tr);
D.yte = y(te);
D.names = names;
D.mu = mu; D.sd = sd;
D.ageCol = find(strcmp(names, 'true_age'));   % account age column
D.trueAgeTr = Xtr(:, D.ageCol);
D.trueAgeTe = Xte(:, D.ageCol);
end
