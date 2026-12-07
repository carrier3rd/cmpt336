% finds reddit_accounts.csv
function p = findDataFile(here)
% places to look
cands = {fullfile(here, '..', 'data', 'reddit_accounts.csv'), ...
         fullfile(here, 'data', 'reddit_accounts.csv'), ...
         fullfile(here, 'reddit_accounts.csv'), ...
         fullfile(pwd, 'data', 'reddit_accounts.csv'), ...
         fullfile(pwd, 'reddit_accounts.csv')};
for k = 1:numel(cands)
    if isfile(cands{k})
        p = cands{k};
        return
    end
end
[f, d] = uigetfile('reddit_accounts.csv', 'Find reddit_accounts.csv');   % ask the user
if isequal(f, 0)
    error('reddit_accounts.csv not found: put it in a folder named data next to the code, or in the code folder');
end
p = fullfile(d, f);
end
