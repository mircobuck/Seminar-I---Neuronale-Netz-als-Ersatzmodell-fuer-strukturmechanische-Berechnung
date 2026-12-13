classdef steppedBeamCurveTest < matlab.unittest.TestCase
    methods (TestClassSetup)
        function paths(t)
            root = fileparts(fileparts(mfilename('fullpath')));
            t.applyFixture(matlab.unittest.fixtures.PathFixture(root))
            t.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(root,'workflows','stepped_beam')))
        end
    end

    methods (Test)
        function designKeepsOriginalAndBalancesHoldout(t)
            D = stepstudy.curveDesign();
            t.verifyEqual(D{1:24,2:9},stepstudy.design())
            t.verifySize(unique(D{:,2:6},'rows'),[480 5])
            t.verifyEqual(nnz(D.split=="train"),384)
            t.verifyEqual(accumarray(D.group(D.split=="test"),1),[32;32;32])
        end

        function splitsAreNestedAndSeparated(t)
            s = stepstudy.curveSplits();
            t.verifyEqual([s.n],repelem([24 48 96 192 384],[4 4 4 4 1]))
            t.verifyEqual(vertcat(s(1:4).train),[1:24 97:120 193:216 289:312]')
            t.verifyEqual(vertcat(s(9:12).train),(1:384)')
            t.verifyEqual(sort(vertcat(s(13:16).train)),repelem((1:384)',2))
            t.verifyEqual(horzcat(s.test),repmat((385:480)',1,17))
            t.verifyEqual(intersect(vertcat(s.train),vertcat(s.test)),zeros(0,1))
            t.verifyTrue(all(arrayfun(@(k) all(ismember(s(k).train,s(k+4).train)),1:12)))
            t.verifyEqual(s(17).train,(1:384)')
        end

        function additionalQueriesDoNotAffectSinglePrediction(t)
            X = stepstudy.design();
            B = stepstudy.beam(X);
            F = B.*(1+0.02*X(:,4));
            single = stepstudy.predictOne(X,F,B,7,42);
            a = [1:6 8:24];
            Q = [X(7,:);X(8,:)];
            batch = stepstudy.predictSplit(X(a,:),F(a,:),B(a,:),Q,B(7:8,:),42);
            t.verifySize(batch.MultiFidelityMLP,[2 6])
            t.verifyEqual(batch.MultiFidelityMLP(1,:),single.MultiFidelityMLP,RelTol=1e-10)
            t.verifyEqual(batch.DirectMLP(1,:),single.DirectMLP,RelTol=1e-10)
            t.verifyEqual(batch.ScaledMLP(1,:),single.ScaledMLP,RelTol=1e-10)
        end

        function metricsTakeAbsoluteErrorBeforeAveraging(t)
            tmp = t.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            pred = steppedBeamCurveTest.fixture();
            summary = stepstudy.curveMetrics(pred,tmp.Folder);
            mf = summary(summary.model=="MultiFidelityMLP",:);
            t.verifyEqual(mf.mapePct,ones(5,1),AbsTol=1e-10)
            t.verifyEqual(mf.beats1D,96*ones(5,1))
            t.verifyEqual(mf.beats1DStrong,32*ones(5,1))
        end

        function swappedReferenceIsRejected(t)
            tmp = t.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            pred = steppedBeamCurveTest.fixture();
            pred.solidHz(end) = 102;
            t.verifyError(@() stepstudy.curveMetrics(pred,tmp.Folder),'stepstudy:Holdout')
        end
    end

    methods (Static, Access=private)
        function pred = fixture()
            s = stepstudy.curveSplits();
            [rank,beam,seed,k] = ndgrid(1:6,385:480,42:44,1:numel(s));
            pred = table([s(k(:)).n]',[s(k(:)).selection]',seed(:),beam(:), ...
                mod(beam(:)-385,3)+1,rank(:),'VariableNames', ...
                {'nTrain','selection','seed','beam','group','rank'});
            pred.solidHz = 100*ones(height(pred),1);
            pred.Beam1DHz = pred.solidHz+2;
            pred.MultiFidelityMLPHz = pred.solidHz+(-1).^pred.seed;
            pred.DirectMLPHz = pred.solidHz;
            pred.ScaledMLPHz = pred.solidHz;
            pred.MeanCorrectionHz = pred.solidHz;
            pred.LinearCorrectionHz = pred.solidHz;
        end
    end
end
