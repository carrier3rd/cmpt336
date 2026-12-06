function A = aucScore(scores, y)
%the aucScore function uses 2 parameters: the detector scores (scores) and the
%true labels (y, 1 = bot)
%it returns the area under the ROC curve (A): the chance that a random bot gets
%a higher score than a random ordinary account (ties count as half). it is
%computed from the ranks (the mann-whitney formula) so it needs no toolbox:
%   A = ( sum of the bots' ranks - nB(nB+1)/2 ) / (nB * nH)
%
% IN PLAIN WORDS
%AUC grades a detector without picking any threshold. pick one bot and one
%ordinary account at random: AUC is how often the bot gets the higher score
%1.0 = perfect ordering, 0.5 = no better than a coin flip
%the logistic regression in exp1 gets 0.852: in about 85 of 100 such pairs the
%bot scores higher. exp1, vv_checks, exp4 and exp5 call this file
%there is no AUC code on the course slides (only the idea), so this is new code
%how the formula works: sort all accounts by score and number them 1, 2, 3 ...
%(the "rank"). if bots tend to score high, their ranks add up to a big number;
%subtracting the smallest possible total and dividing by the number of
%bot-human pairs turns that into a share between 0 and 1

r = tiedrank(scores(:)); %rank 1 = lowest score, tied scores share the average rank
%how many bots (nB) and how many ordinary accounts (nH)
nB = sum(y == 1);
nH = sum(y == 0);
A = (sum(r(y == 1)) - nB*(nB + 1)/2) / (nB * nH);
end
