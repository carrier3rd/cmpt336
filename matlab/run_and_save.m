% run_and_save: runs main.m and keeps a copy of everything it prints
% type run_and_save in this folder. the printed output goes to ../results/main_output.txt and
% main.m itself saves every figure as a .png in ../results
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'results');
if ~exist(outDir, 'dir'), mkdir(outDir); end
logFile = fullfile(outDir, 'main_output.txt');
if isfile(logFile), delete(logFile); end
diary(logFile);
main
diary off
%(main.m starts with clear, so nothing from above can be used after it)
fprintf('\nsaved: results/main_output.txt and the figures in the results folder\n');
