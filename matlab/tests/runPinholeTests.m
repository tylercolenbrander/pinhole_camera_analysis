function out = runPinholeTests()
%RUNPINHOLETESTS Run test_pinhole and return a plain summary.
%
%   out = runPinholeTests()
%
%   For callers that cannot handle TestResult objects (the Python tests run
%   it through the MATLAB Engine).  Assumes startup_pinhole has run.
%
%   Output struct out
%     total  - Number of tests run
%     failed - Names of tests that failed or did not complete (cellstr)
%     report - Text summary of each failure (char)
%
%   See also test_pinhole, runtests.

r = runtests('test_pinhole');
bad = r(~[r.Passed]);
out.total  = numel(r);
out.failed = {bad.Name};
out.report = '';
for ii = 1:numel(bad)
    d = bad(ii).Details;
    msg = '';
    if isfield(d, 'DiagnosticRecord') && ~isempty(d.DiagnosticRecord)
        msg = d.DiagnosticRecord(1).Report;
    end
    out.report = sprintf('%s%s\n%s\n', out.report, bad(ii).Name, msg);
end
end
