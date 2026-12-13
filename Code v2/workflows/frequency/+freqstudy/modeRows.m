function [U,group,order] = modeRows(X,D)
% Single-output controls match the original coding. For a fixed rank
% the rows run over the beams, just as in MATLAB's Z(:).
group = D.family(:);
order = D.order(:);
U = [repmat(X,6,1),order==2,order==3,group=="Bz",group=="T",group=="A"];
end
