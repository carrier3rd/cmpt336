% confusion counts and metrics at threshold t (Ch 5 P2, slide 38)
function m = metricsAt(scores, y, t)
yh = scores >= t;   % flagged
m.TP = sum( yh & y == 1);   % bots caught
m.FP = sum( yh & y == 0);   % false alarms
m.FN = sum(~yh & y == 1);   % bots missed
m.TN = sum(~yh & y == 0);   % humans passed
m.accuracy = (m.TP + m.TN) / numel(y);
if m.TP + m.FP == 0
    m.precision = NaN;
else
    m.precision = m.TP / (m.TP + m.FP);
end
m.recall = m.TP / (m.TP + m.FN);
m.far = m.FP / (m.FP + m.TN);   % false-alarm rate
if isnan(m.precision) || m.precision + m.recall == 0
    m.F1 = 0;
else
    m.F1 = 2*m.precision*m.recall / (m.precision + m.recall);
end
end
