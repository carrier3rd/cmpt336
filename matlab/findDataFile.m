function p = findDataFile(here)
%the findDataFile function uses 1 parameter: the folder the calling script is in
%(here). it returns the full path of reddit_accounts.csv, looking where the
%file usually ends up: data/ next to the code folder (the project layout),
%data/ inside it, the code folder itself, and the current folder. if none of
%those has it, a file picker opens so the file can be chosen by hand
%
% IN PLAIN WORDS
%a small helper that answers one question: "where is the data file on this
%computer?" so the project runs no matter which folder it was unzipped into
%exp1, exp4 and exp5 call it, then hand the path it returns to loadRedditData
%it does no maths at all; it only checks a few likely places in order and
%stops at the first one where the file exists
%
%the candidate places, in the order they are tried (fullfile joins folder names
%with the right slash for Windows or Mac; '..' means "one folder up")
cands = {fullfile(here, '..', 'data', 'reddit_accounts.csv'), ...
         fullfile(here, 'data', 'reddit_accounts.csv'), ...
         fullfile(here, 'reddit_accounts.csv'), ...
         fullfile(pwd, 'data', 'reddit_accounts.csv'), ...
         fullfile(pwd, 'reddit_accounts.csv')};
%try each place; the first one that exists is the answer, and return stops here
for k = 1:numel(cands)
    if isfile(cands{k})
        p = cands{k};
        return
    end
end
%none of them had it: open a "choose a file" window. if the user presses Cancel,
%f comes back as 0 and the program stops with a clear message
[f, d] = uigetfile('reddit_accounts.csv', 'Find reddit_accounts.csv');
if isequal(f, 0)
    error('reddit_accounts.csv not found: put it in a folder named data next to the code, or in the code folder');
end
p = fullfile(d, f);
end
