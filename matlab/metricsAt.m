function m = metricsAt(scores, y, t)
%the metricsAt function uses 3 parameters: the detector scores (scores), the
%true labels (y, 1 = bot) and the decision threshold (t)
%it returns a struct (m) with the confusion counts and the metrics from
%chapter 5 part 2 (slide 38): accuracy, precision, recall, F1, and the false
%alarm rate (share of ordinary accounts that get flagged)
%
% IN PLAIN WORDS
%"how good is the detector if we flag every account scoring at least t?"
%it sorts every account into one of four boxes (the "confusion matrix"):
%   TP true positive  = a bot that was flagged (caught)
%   FP false positive = an ordinary user that was flagged (a false alarm)
%   FN false negative = a bot that was not flagged (missed)
%   TN true negative  = an ordinary user left alone (correct)
%then turns the four counts into rates. exp1, vv_checks, exp2, exp4 and exp5 call it, at many
%thresholds. example from exp1 at the 5% threshold: 109 bots caught, 81 missed,
%47 humans flagged, 431 humans passed

yh = scores >= t; %flagged = score at or above the threshold
%count the four boxes. & means "and", ~ means "not"; sum counts the trues
m.TP = sum( yh & y == 1);
m.FP = sum( yh & y == 0);
m.FN = sum(~yh & y == 1);
m.TN = sum(~yh & y == 0);
%accuracy: share of all accounts put in the right box. not very useful when
%bots are rare (flagging nobody would already be about 95% "accurate")
m.accuracy = (m.TP + m.TN) / numel(y);
%precision: of the accounts flagged, the share that really are bots
%(at the 5% threshold on exp1's test accounts: 0.699)
if m.TP + m.FP == 0
    m.precision = NaN; %nothing was flagged so precision is 0/0, undefined
else
    m.precision = m.TP / (m.TP + m.FP);
end
%recall: of all the bots, the share that got flagged (exp1: 0.574 at 5%)
m.recall = m.TP / (m.TP + m.FN);
m.far = m.FP / (m.FP + m.TN); %false alarm rate
%(false alarm rate = of all ordinary users, the share wrongly flagged)
%F1: one number that balances precision and recall (their "harmonic mean");
%it is set to 0 when it cannot be computed
if isnan(m.precision) || m.precision + m.recall == 0
    m.F1 = 0;
else
    m.F1 = 2*m.precision*m.recall / (m.precision + m.recall);
end
end
