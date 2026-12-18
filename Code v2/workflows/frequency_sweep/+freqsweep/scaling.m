function results = scaling(net,D)
%scaling Relative drift in percent from the exact frequency scaling law.
% Preserve dimensionless features and mode identities. Scale the 1D baseline
% analytically to measure the learned correction without eigensolver noise.
arguments
    net (1,1) struct
    D (1,1) struct
end
change = ["length";"young";"density";"combined"];
% Columns multiply all lengths, Young's modulus and mass density.
scales = [1.1 1 1;1 1.21 1;1 1 1.21;1.1 1.21 1];
original = freqsweep.predict(net,D);
drift = zeros(4,3);
for k = 1:4
    factor = sqrt(scales(k,2)/scales(k,3))/scales(k,1);
    scaled = D;
    scaled.X(:,[1:3 6 8]) = D.X(:,[1:3 6 8]).*scales(k,[1 1 1 2 3]);
    scaled.scale = D.scale*factor;
    scaled.B = D.B*factor;
    metrics = freqstudy.measure(freqsweep.predict(net,scaled),original*factor);
    drift(k,:) = metrics([1 3 4]);
end
results = [table(change),array2table(drift,'VariableNames',{'mapePct','p95Pct','maxPct'})];
end
