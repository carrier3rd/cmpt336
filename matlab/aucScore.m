% aucScore: AUC, the chance a random bot scores higher than a random ordinary account
% scores = detector scores, y = true labels (1 = bot)
function A = aucScore(scores, y)
r = tiedrank(scores(:));   % r = each score's rank (1 = lowest; ties share the average rank)
nB = sum(y == 1);   % nB = number of bots
nH = sum(y == 0);   % nH = number of ordinary accounts
A = (sum(r(y == 1)) - nB*(nB + 1)/2) / (nB * nH);   % A = AUC from the bots' ranks
end
