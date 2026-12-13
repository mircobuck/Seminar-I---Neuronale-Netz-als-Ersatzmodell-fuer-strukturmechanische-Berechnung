function report(root,out)
% The Python analysis independently recomputes every metric from the Hz table.
python=getenv('FREQUENCY_PYTHON');
if isempty(python)
    exe=fullfile(getenv('LOCALAPPDATA'),'Programs','Python','Python312','python.exe');
    if isfile(exe), python=exe; else, python='python'; end
end
script=fullfile(root,'workflows','frequency','report.py');
status=system(sprintf('"%s" -B "%s" "%s"',python,script,out),'-echo');
assert(status==0 && isfile(fullfile(out,'REPORT.md')),'frequency:Report','Report generation failed.')
end
