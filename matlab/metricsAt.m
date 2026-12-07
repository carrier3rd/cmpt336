% metricsAt: confusion counts and metrics at threshold t (Ch 5 Part 2, slide 38)
% scores = detector scores, y = true labels (1 = bot), t = threshold
function m = metricsAt(scores, y, t)
yh = scores >= t;   % yh = flagged (score at or above the threshold)
m.TP = sum( yh & y == 1);   % TP = bots flagged (caught)
m.FP = sum( yh & y == 0);   % FP = ordinary users flagged (false alarms)
m.FN = sum(~yh & y == 1);   % FN = bots not flagged (missed)
m.TN = sum(~yh & y == 0);   % TN = ordinary users not flagged
m.accuracy = (m.TP + m.TN) / numel(y);   % accuracy = share of all accounts labelled correctly
if m.TP + m.FP == 0
    m.precision = NaN;   % nothing flagged: precision is undefined
else
    m.precision = m.TP / (m.TP + m.FP);   % precision = share of flagged accounts that are bots
end
m.recall = m.TP / (m.TP + m.FN);   % recall = share of bots that were flagged
m.far = m.FP / (m.FP + m.TN);   % far = false-alarm rate, share of ordinary users flagged
if isnan(m.precision) || m.precision + m.recall == 0
    m.F1 = 0;
else
    m.F1 = 2*m.precision*m.recall / (m.precision + m.recall);   % F1 = one number balancing precision and recall
end
end
