% findDataFile: returns the path to reddit_accounts.csv (here = the folder of the calling file)
function p = findDataFile(here)
% cands = the places to look, in order
cands = {fullfile(here, '..', 'data', 'reddit_accounts.csv'), ...
         fullfile(here, 'data', 'reddit_accounts.csv'), ...
         fullfile(here, 'reddit_accounts.csv'), ...
         fullfile(pwd, 'data', 'reddit_accounts.csv'), ...
         fullfile(pwd, 'reddit_accounts.csv')};
for k = 1:numel(cands)
    if isfile(cands{k})
        p = cands{k};   % p = the first place where the file exists
        return
    end
end
[f, d] = uigetfile('reddit_accounts.csv', 'Find reddit_accounts.csv');   % f, d = file name and folder picked by hand if it was not found
if isequal(f, 0)
    error('reddit_accounts.csv not found: put it in a folder named data next to the code, or in the code folder');
end
p = fullfile(d, f);   % p = the path to the data file
end
