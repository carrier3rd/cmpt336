% runs main and saves the printed output
here = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'results');
if ~exist(outDir, 'dir'), mkdir(outDir); end
logFile = fullfile(outDir, 'main_output.txt');   % output file
if isfile(logFile), delete(logFile); end
diary(logFile);   % start recording
main
diary off
fprintf('\nsaved: results/main_output.txt and the figures in the results folder\n');
