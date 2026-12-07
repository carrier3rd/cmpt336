% AUC: chance a random bot outscores a random human
function A = aucScore(scores, y)
r = tiedrank(scores(:));   % ranks
nB = sum(y == 1);   % number of bots
nH = sum(y == 0);   % number of humans
A = (sum(r(y == 1)) - nB*(nB + 1)/2) / (nB * nH);
end
