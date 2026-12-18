classdef FrequencySweepPinnTest < matlab.unittest.TestCase
    %FrequencySweepPinnTest Check scale derivatives separately from training.
    properties (TestParameter)
        activation = {'tanh','silu','softplus'}
        depth = {2,3,4,5}
    end
    methods (TestClassSetup)
        function prepare(test)
            import matlab.unittest.fixtures.PathFixture
            root = fileparts(fileparts(mfilename('fullpath')));
            test.applyFixture(PathFixture(fullfile(root,'workflows','frequency_neural')))
            test.applyFixture(PathFixture(fullfile(root,'workflows','frequency_sweep')))
        end
    end
    methods (Test)
        function singleLayerMatchesOriginal(test)
            [w,X,T,c] = fixtureData("tanh",1);
            for beta = [0 10]
                c.beta = beta;
                [loss,g] = freqsweep.pinn(w,X,T,c);
                [ref,refGrad] = freqnet.pinnLoss(w,X,T,c.width,beta);
                test.verifyEqual(loss,ref,'AbsTol',1e-12)
                test.verifyEqual(g,refGrad,'AbsTol',1e-12)
            end
        end

        function scaleDerivatives(test,activation,depth)
            [w,X,T,c] = fixtureData(string(activation),depth);
            [loss,~,Y] = freqsweep.pinn(w,X,T,c);
            [noLoss,noGrad,pred] = freqsweep.pinn(w,X,[],c);
            test.verifyEmpty(noLoss)
            test.verifyEmpty(noGrad)
            test.verifyEqual(pred,Y,'AbsTol',1e-12)
            h = 1e-5;
            normSq = 0;
            for j = size(X,2)-2:size(X,2)
                delta = zeros(size(X));
                delta(:,j) = h;
                [~,~,upper] = freqsweep.pinn(w,X+delta,[],c);
                [~,~,lower] = freqsweep.pinn(w,X-delta,[],c);
                normSq = normSq+sum(((upper-lower)/(2*h)).^2,'all');
            end
            penalty = 0.5*c.beta*normSq/size(X,1);
            c.beta = 0;
            base = freqsweep.pinn(w,X,T,c);
            test.verifyGreaterThan(penalty,0)
            test.verifyEqual(loss-base,penalty,'AbsTol',1e-8)
        end

        function weightDerivatives(test,activation,depth)
            [w,X,T,c] = fixtureData(string(activation),depth);
            s = RandStream('mt19937ar','Seed',101);
            dirs = randn(s,numel(w),6);
            dirs = dirs./vecnorm(dirs);
            h = 1e-5;
            for beta = [0 10]
                c.beta = beta;
                obj = @(v) freqsweep.pinn(v,X,T,c);
                [loss,g] = obj(w);
                fd = arrayfun(@(k) (obj(w+h*dirs(:,k))-obj(w-h*dirs(:,k)))/(2*h),1:6);
                test.verifyEqual(loss,obj(w),'AbsTol',1e-12)
                test.verifyEqual(g'*dirs,fd,'AbsTol',1e-7)
            end
        end
    end
end

function [w,X,T,c] = fixtureData(activation,depth)
s = RandStream('mt19937ar','Seed',73);
X = randn(s,11,7);
T = randn(s,11,6);
m = 5;
c = struct('width',m,'depth',depth,'activation',activation,'ridge',1e-3,'beta',10);
count = (size(X,2)+1)*m+(depth-1)*(m+1)*m+(m+1)*6;
w = randn(s,count,1)/sqrt(m+1);
end
