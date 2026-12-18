classdef FrequencyNeuralStudyTest < matlab.unittest.TestCase
    properties
        D
        F
    end
    properties (TestParameter)
        method = {'deeponet','pinn','control'}
    end
    methods (TestClassSetup)
        function prepare(test)
            import matlab.unittest.fixtures.PathFixture
            root = fileparts(fileparts(mfilename('fullpath')));
            test.applyFixture(PathFixture(root))
            test.applyFixture(PathFixture(fullfile(root,'workflows','frequency_neural')))
            test.applyFixture(PathFixture(fullfile(root,'workflows','frequency')))
            test.applyFixture(PathFixture(fullfile(root,'workflows','stepped_beam')))
            data = load(fullfile(root,'experiments','frequency_v1','training.mat'),'T');
            rows = find(data.T.geometry=="stepped",24);
            test.D = freqstudy.features(data.T{rows,4:11});
            test.F = data.T{rows,"solidHz"+(1:6)};
        end
    end
    methods (Test)
        function checkGradients(test,method)
            net = freqnet.fit(test.D,test.F,method,6,42);
            [X,U] = freqnet.inputs(test.D,string(method));
            X = (X(:,net.keep)-net.mu)./net.sd;
            T = (log(test.F./test.D.B)-net.offset)./net.scale;
            % Use nonoptimal weights to test the physics derivative too.
            s = RandStream('mt19937ar','Seed',58);
            w = randn(s,numel(net.w),1)/4;
            obj = objective(net,X,U,T);
            [value,grad] = obj(w);
            dirs = randn(s,numel(w),6);
            dirs = dirs./vecnorm(dirs);
            h = 1e-5;
            fd = arrayfun(@(k) (obj(w+h*dirs(:,k))-obj(w-h*dirs(:,k)))/(2*h),1:6);
            test.verifyEqual(grad'*dirs,fd,'AbsTol',1e-7)
            test.verifyEqual(value,obj(w),'AbsTol',1e-10)
            test.verifyEqual(obj(net.w),net.loss,'AbsTol',1e-8)
        end
        function predictAfterLoad(test,method)
            fixture = test.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            file = fullfile(fixture.Folder,'model.mat');
            A = freqstudy.rows(test.D,1:18);
            net = freqnet.fit(A,test.F(1:18,:),method,12,42);
            save(file,'net')
            saved = load(file,'net');
            batch = freqnet.predict(net,freqstudy.rows(test.D,19:24));
            one = freqnet.predict(saved.net,freqstudy.features(test.D.X(21,:)));
            test.verifySize(batch,[6 6])
            test.verifyTrue(all(isfinite(batch) & batch>0,'all'))
            test.verifyEqual(batch(3,:),one,'RelTol',1e-10)
            test.verifyEqual(net.offset,mean(log(test.F(1:18,:)./A.B),1),'AbsTol',1e-12)
        end
        function physicsLossIsActive(test)
            X = reshape(sin(1:40),8,5);
            T = zeros(8,6);
            w = cos((1:54)')/3;
            data = freqnet.pinnLoss(w,X,T,4,0);
            physics = freqnet.pinnLoss(w,X,T,4,10);
            w(reshape((3:5)'+(0:3)*6,[],1)) = 0;
            test.verifyGreaterThan(physics,data)
            test.verifyEqual(freqnet.pinnLoss(w,X,T,4,10),freqnet.pinnLoss(w,X,T,4,0))
        end
        function operatorRespectsSimilarity(test)
            x = [.90 .08 .10 .60 .40 140e9 .30 6000];
            q = freqstudy.features([x;x.*[1.1 1.1 1.1 1 1 1.21 1 1]]);
            net = freqnet.fit(test.D,test.F,"deeponet",12,42);
            y = freqnet.predict(net,q);
            test.verifyEqual(y(1,:),y(2,:),'RelTol',1e-7)
        end
        function badLabelsFail(test)
            test.verifyError(@()freqnet.fit(test.D,test.F(2:end,:),"pinn",12,42),'freqnet:Rows')
        end
    end
end

function obj = objective(net,X,U,T)
if net.method=="deeponet"
    obj = @(w) freqnet.operatorLoss(w,X,U,T,net.width);
else
    obj = @(w) freqnet.pinnLoss(w,X,T,net.width,net.beta);
end
end
