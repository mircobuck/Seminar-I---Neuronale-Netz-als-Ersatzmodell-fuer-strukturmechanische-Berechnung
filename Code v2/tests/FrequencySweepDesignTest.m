classdef FrequencySweepDesignTest < matlab.unittest.TestCase
    %FrequencySweepDesignTest Check candidate selection and small paired fits.
    properties (TestParameter)
        method = {'pinn','deeponet'}
        geometry = {'uniform','stepped'}
    end
    methods (TestClassSetup)
        function prepare(test)
            import matlab.unittest.fixtures.PathFixture
            root = fileparts(fileparts(mfilename('fullpath')));
            for name = ["frequency","frequency_neural","frequency_sweep","stepped_beam"]
                test.applyFixture(PathFixture(fullfile(root,'workflows',name)))
            end
        end
    end
    methods (Test)
        function gridAndRefinement(test,method,geometry)
            C = freqsweep.design(method,geometry);
            test.assertEqual(C.id,(1:114)')
            grid = C(25:end,{'depth','width','activation','optimizer'});
            test.verifyEqual(height(unique(grid)),90)
            test.verifyEqual(unique(grid.depth),(1:5)')
            test.verifyEqual(unique(grid.width),[32;64])
            test.verifyEqual(unique(grid.activation),["silu";"softplus";"tanh"])
            test.verifyEqual(unique(grid.optimizer),["adam";"hybrid";"lbfgs"])

            % Make the best deep and shallow candidates use distinct widths.
            R = C([114;25;setdiff(C.id,[114;25])],:);
            extra = freqsweep.refine(C,R);
            test.verifyEqual(unique(extra.depth),[1;5])
            test.verifyTrue(all(extra.latent==0 | extra.beta==0))
            allRows = [C;extra];
            test.verifyEqual(allRows.id,(1:height(allRows))')
            test.verifyEqual(height(unique(allRows(:,2:end))),height(allRows))
        end

        function rankingAndFinalists(test)
            C = freqsweep.design("pinn","uniform");
            % First five deliberately omit every deep model and the baseline.
            candidate = repelem(C.id,8);
            seed = repmat(repelem([42;43],4),height(C),1);
            fold = repmat((1:4)',2*height(C),1);
            runs = table(candidate,seed,fold);
            runs.budget = 600+zeros(height(runs),1);
            runs.mapePct = double(candidate>6 | candidate==1)+(seed-42);
            runs.p95Pct = 2+double(candidate==2);
            runs.lambdaMapePct = 2*runs.mapePct;
            runs.seconds = ones(height(runs),1);
            runs.parameters = 10*ones(height(runs),1);
            runs.flag = zeros(height(runs),1);
            R = freqsweep.order(C,runs(end:-1:1,:));
            test.verifyEqual(R.id(1:5),[3;4;5;6;2])
            test.verifyEqual(R.cvMapePct(1),.5)
            ids = freqsweep.finalists(R);
            test.verifyEqual(ids(1:5),R.id(1:5))
            test.verifyEqual(ids,unique(ids,'stable'))
            test.verifyTrue(ismember(1,ids) && any(C.depth(ids)>1))
            test.verifyEqual(unique(C.optimizer(ids)),unique(C.optimizer))
            test.verifyEqual(unique(C.activation(ids)),unique(C.activation))
        end

        function pairedFit(test,method)
            root = fileparts(fileparts(mfilename('fullpath')));
            data = load(fullfile(root,'experiments','frequency_v1','training.mat'),'T');
            ix = find(data.T.geometry=="stepped",10);
            D = freqstudy.features(data.T{ix,4:11});
            A = freqstudy.rows(D,1:8);
            F = data.T{ix(1:8),"solidHz"+(1:6)};
            C = freqsweep.design(method,"stepped");
            c = table2struct(C(44,:)); % 2 x 32, tanh, Adam
            net = freqsweep.fit(A,F,c,42,5);
            repeat = freqsweep.fit(A,F,c,42,5);
            other = freqsweep.fit(A,F,c,43,5);
            test.verifyEqual(net.w,repeat.w,'AbsTol',1e-12)
            test.verifyNotEqual(net.w,other.w)
            test.verifyEqual(net.offset,mean(log(F./A.B),1),'AbsTol',1e-12)
            P = freqsweep.predict(net,freqstudy.rows(D,9:10));
            test.verifySize(P,[2 6])
            test.verifyTrue(all(isfinite(P) & P>0,'all'))
            test.verifyEqual(P(1,:),freqsweep.predict(net,freqstudy.rows(D,9)),'RelTol',1e-10)
            if c.latent==0
                c.beta = 0;
                control = freqsweep.fit(A,F,c,42,5);
                test.verifyEqual(control.keep,net.keep)
                test.verifyEqual(control.seed,net.seed)
                test.verifyNotEqual(control.w,net.w)
            end
        end
    end
end
