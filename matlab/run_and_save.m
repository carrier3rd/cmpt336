% run_and_save: runs main and saves everything it prints to results/main_output.txt
here = fileparts(mfilename('fullpath'));   % here = the folder this file is in
outDir = fullfile(here, '..', 'results');   % outDir = the results folder
if ~exist(outDir, 'dir'), mkdir(outDir); end
logFile = fullfile(outDir, 'main_output.txt');   % logFile = where the printed output is saved
if isfile(logFile), delete(logFile); end
diary(logFile);   % diary = record everything printed from here on
main
diary off   % stop recording
fprintf('\nsaved: results/main_output.txt and the figures in the results folder\n');
