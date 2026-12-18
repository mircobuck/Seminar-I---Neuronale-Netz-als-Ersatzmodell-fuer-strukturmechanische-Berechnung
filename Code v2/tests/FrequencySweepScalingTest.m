classdef FrequencySweepScalingTest < matlab.unittest.TestCase
    %FrequencySweepScalingTest Verify the similarity diagnostic on fixed nets.
    properties
        D
    end
    methods (TestClassSetup)
        function prepare(test)
            import matlab.unittest.fixtures.PathFixture
            root = fileparts(fileparts(mfilename('fullpath')));
            for name = ["frequency","frequency_neural","frequency_sweep","stepped_beam"]
                test.applyFixture(PathFixture(fullfile(root,'workflows',name)))
            end
            test.D = freqstudy.features([.90 .08 .10 .60 .40 140e9 .30 6000]);
        end
    end
    methods (Test)
        function knownScaleResponse(test)
            % At the reference beam all centered inputs are zero. The only
            % neuron weights log L, log E, log rho with coefficients 1,2,-3.
            net = fixtureNet(test.D,0);
            W = zeros(numel(net.mu)+1,1);
            W(end-3:end-1) = [1;2;-3];
            V = [1:6;zeros(1,6)];
            net.w = [W;V(:)];
            drift = freqsweep.scaling(net,test.D);
            test.verifyEqual(drift.change,["length";"young";"density";"combined"])
            y = tanh(log(1.1)*[1;4;-6;5])*(1:6);
            expected = 100*abs(exp(net.scale.*y)-1);
            test.verifyEqual(drift.mapePct,mean(expected,2),'AbsTol',1e-10)
            test.verifyEqual(drift.p95Pct,max(expected,[],2),'AbsTol',1e-10)
            test.verifyEqual(drift.maxPct,max(expected,[],2),'AbsTol',1e-10)
        end

        function operatorIsInvariant(test)
            net = fixtureNet(test.D,2);
            [X,U] = freqsweep.inputs(test.D,net.config);
            count = size(X,2)+1+(2+size(U,2))*net.config.latent+1;
            net.w = sin((1:count)');
            drift = freqsweep.scaling(net,test.D);
            test.verifyEqual(drift{:,2:4},zeros(4,3),'AbsTol',1e-11)
        end
    end
end

function net = fixtureNet(D,latent)
net.config = struct('latent',latent,'width',1,'depth',1,'activation',"tanh",'query',"local");
net.mu = freqsweep.inputs(D,net.config);
net.keep = true(size(net.mu));
net.sd = ones(size(net.mu));
net.offset = zeros(1,6);
net.scale = .01*ones(1,6);
end
