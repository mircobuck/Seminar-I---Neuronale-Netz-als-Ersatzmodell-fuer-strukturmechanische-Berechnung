classdef FrequencySweepDeepTest < matlab.unittest.TestCase
    properties (TestParameter)
        activation = struct('tanh',"tanh",'silu',"silu",'softplus',"softplus")
        depth = {2,3,4,5}
    end
    methods (TestClassSetup)
        function prepare(test)
            import matlab.unittest.fixtures.PathFixture
            workflows = fullfile(fileparts(fileparts(mfilename('fullpath'))),'workflows');
            test.applyFixture(PathFixture(fullfile(workflows,'frequency_neural')))
            test.applyFixture(PathFixture(fullfile(workflows,'frequency_sweep')))
        end
    end
    methods (Test)
        function reproducesOriginalOperator(test)
            [w,X,U,T,c] = operatorExample(1,"tanh",8,1e-3);
            [expected,gradient] = freqnet.operatorLoss(w,X,U,T,c.width);
            predicted = freqnet.operator(w,X,U,c.width);
            [value,g,Y] = freqsweep.deeponet(w,X,U,T,c);
            test.verifyEqual(value,expected,'AbsTol',1e-12)
            test.verifyEqual(g,gradient,'AbsTol',1e-12)
            test.verifyEqual(Y,predicted,'AbsTol',1e-12)
        end
        function centralDifferences(test,depth,activation)
            [w,X,U,T,c] = operatorExample(depth,activation,3,2e-2);
            obj = @(z) freqsweep.deeponet(z,X,U,T,c);
            [value,g] = obj(w);
            h = 1e-5;
            offsets = eye(numel(w))*h;
            fd = arrayfun(@(k) (obj(w+offsets(:,k))-obj(w-offsets(:,k)))/(2*h), ...
                (1:numel(w))');
            test.verifyEqual(value,obj(w),'AbsTol',1e-12)
            test.verifyEqual(g,fd,'AbsTol',1e-7)
        end
        function predictsOneBeamWithoutLabels(test,activation)
            [w,X,U,T,c] = operatorExample(5,activation,4,1e-4);
            [~,~,batch] = freqsweep.deeponet(w,X,U,T,c);
            queries = U(2:size(X,1):end,:);
            [loss,g,singleBeam] = freqsweep.deeponet(w,X(2,:),queries,[],c);
            test.verifyEmpty(loss)
            test.verifyEmpty(g)
            test.verifyEqual(singleBeam,batch(2,:),'AbsTol',1e-12)
        end
    end
end

function [w,X,U,T,c] = operatorExample(depth,activation,latent,ridge)
% Keep the network small enough to check every weight, including all biases.
stream = RandStream('mt19937ar','Seed',57);
n = 5;
width = 4;
X = randn(stream,n,3);
U = [randn(stream,6*n,6),ones(6*n,1)];
T = randn(stream,n,6);
c = struct('depth',depth,'width',width,'activation',activation, ...
    'latent',latent,'ridge',ridge);
count = (size(X,2)+1)*width+(depth-1)*(width+1)*width ...
    +(width+1+size(U,2))*latent+1;
w = randn(stream,count,1)/3;
end
