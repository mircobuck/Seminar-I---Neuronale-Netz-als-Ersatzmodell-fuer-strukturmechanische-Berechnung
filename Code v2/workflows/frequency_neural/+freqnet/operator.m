function [Y,state] = operator(w,X,U,width)
%operator DeepONet with an eight-component learned basis and shared bias.
% X contains standardized beam profiles. U includes the trunk bias column.
n = size(X,1);
p = 8;
i = (size(X,2)+1)*width;
j = i+(width+1)*p;
W = reshape(w(1:i),[],width);
V = reshape(w(i+1:j),[],p);
R = reshape(w(j+1:end-1),[],p);
A = [X,ones(n,1)];
H = tanh(A*W);
B = [H,ones(n,1)]*V;
Q = tanh(U*R);
Y = reshape(sum(reshape(Q,n,6,p).*reshape(B,n,1,p),3),n,6)+w(end);
if nargout>1
    state = struct('A',A,'H',H,'V',V,'B',B,'Q',Q);
end
end
