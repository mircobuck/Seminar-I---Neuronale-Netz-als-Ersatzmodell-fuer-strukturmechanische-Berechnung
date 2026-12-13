classdef FrequencyStudyTest < matlab.unittest.TestCase
    properties
        Root
        D
        F
    end
    properties (TestParameter)
        method = {'mlp','rbf','pod_mlp','pod_gpr','gpr'}
        variant = {'direct','scaled','mf','modes'}
    end
    methods(TestClassSetup)
        function setup(test)
            import matlab.unittest.fixtures.PathFixture
            test.Root=fileparts(fileparts(mfilename('fullpath')));
            test.applyFixture(PathFixture(test.Root))
            test.applyFixture(PathFixture(fullfile(test.Root,'workflows','frequency')))
            test.applyFixture(PathFixture(fullfile(test.Root,'workflows','stepped_beam')))
            ref=readtable(fullfile(test.Root,'experiments','stepped_beam_learningcurve', ...
                'references','block_01.csv'));
            test.D=freqstudy.features(ref{:,2:9});
            test.F=ref{:,"solidHz"+(1:6)};
        end
    end
    methods(Test)
        function allMatrixModelsProduceSixRawFrequencies(test,method,variant)
            train=freqstudy.rows(test.D,1:18);
            x=test.D.X(19:24,:);
            candidates=freqstudy.candidates(method);
            net=freqstudy.fit(train,test.F(1:18,:),method,variant,candidates(1),42);
            actual=freqstudy.query(net,x);
            test.verifySize(actual,[6,6])
            test.verifyTrue(all(isfinite(actual),'all'))
            test.verifyEqual(freqstudy.query(net,x(2,:)),actual(2,:),'AbsTol',1e-5)
        end
        function foldGridIsPairedAndStratified(test)
            g=repmat((1:3)',128);
            a=freqstudy.folds(g);
            t=a(a.nTrain==24 & a.selection==1,:);
            test.verifySize(a,[1824,4])
            test.verifyEqual(accumarray([t.fold,g(t.pair)],1),2*ones(4,3))
            test.verifyEqual(numel(unique(a.pair(a.nTrain==96))),384)
            test.verifyEqual(numel(unique(a.fold(a.pair==20))),1)
        end
        function uniformInvariantFeatures(test)
            x=test.D.X; x(:,4:5)=repmat([1,.5],24,1);
            d=freqstudy.features(x);
            net=freqstudy.fit(d,test.F,"rbf","mf",firstRbf(),0);
            test.verifyEqual(net.keep,[true true false false true])
            test.verifyTrue(all(isfinite(freqstudy.predict(net,d)),'all'))
        end
        function splitLocationDoesNotAffectUniformPhysics(test)
            x=test.D.X(1,:); x(4)=1; x(5)=.5;
            y=x; y(5)=.35;
            test.verifyEqual(stepstudy.beam(x),stepstudy.beam(y),'RelTol',1e-6)
        end
        function logCorrectionBackToHz(test)
            net=freqstudy.fit(test.D,1.025*test.D.B,"mean","mf",freqstudy.candidates("mean"),0);
            test.verifyEqual(freqstudy.predict(net,test.D),1.025*test.D.B,'RelTol',1e-12)
        end
        function scaleBackToHz(test)
            net=freqstudy.fit(test.D,test.D.scale.*(1:6),"mean","scaled",freqstudy.candidates("mean"),0);
            test.verifyEqual(freqstudy.predict(net,test.D),test.D.scale.*(1:6),'RelTol',1e-12)
        end
        function podUsesTrainingRowsOnly(test)
            d=freqstudy.rows(test.D,1:18);
            cfg=freqstudy.candidates("pod_mlp");
            net=freqstudy.fit(d,test.F(1:18,:),"pod_mlp","direct",cfg(end),42);
            test.verifyEqual(net.offset,mean(test.F(1:18,:),1),'AbsTol',1e-10)
            test.verifyEqual(net.basis'*net.basis,eye(6),'AbsTol',1e-10)
        end
        function seedPolicyAndCardinality(test)
            j=freqstudy.jobs();
            test.verifyEqual(numel(unique(j.id)),850)
            test.verifyEqual(nnz(j.tune),680)
            test.verifyEqual(sum(1+2*j.stochastic),1530)
        end
        function savedControlsMatchIndividualQueries(test)
            fixture=test.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            path=fullfile(fixture.Folder,'control.mat');
            j=freqstudy.jobs(); j=j(~j.tune,:);
            train=freqstudy.rows(test.D,1:18);
            x=test.D.X(19:24,:);
            for k=1:5
                r=freqstudy.oneJob(train,test.F(1:18,:),[],j.method(k),j.variant(k),true,1);
                save(path,'r')
                s=load(path,'r');
                test.verifyEqual(s.r.seeds,r.seeds)
                for b=1:numel(r.nets)
                    pred=freqstudy.query(s.r.nets{b},x);
                    test.verifyEqual(freqstudy.query(r.nets{b},x(1,:)),pred(1,:),'AbsTol',1e-5)
                end
            end
        end
        function kernelDerivativesAgreeWithDifferences(test)
            X=test.D.base(1:8,:);
            theta=linspace(-1,1,size(X,2)+1)';
            for kernel=["ardmatern52","ardsquaredexponential"]
                [K,factor,Z]=freqstudy.gpKernel(X,[],theta,kernel);
                for j=1:numel(theta)
                    h=zeros(size(theta)); h(j)=1e-5;
                    slope=(freqstudy.gpKernel(X,[],theta+h,kernel)- ...
                        freqstudy.gpKernel(X,[],theta-h,kernel))/(2*h(j));
                    analytic=2*K;
                    if j<numel(theta), analytic=factor.*(Z(:,j)-Z(:,j)').^2; end
                    test.verifyEqual(slope,analytic,'AbsTol',1e-7)
                end
            end
        end
        function smallFoldValidation(test)
            r=freqstudy.select(test.D,test.F,repmat((1:4)',6,1),"rbf","mf");
            test.verifySize(r.records,[24 7])
            test.verifyEqual(r.cvMapePct,mean(r.records(r.records(:,1)==r.candidate,4)))
            test.verifyTrue(all(r.failures==""))
        end
        function detectsNonpositiveAndInverted(test)
            f=ones(2,6); p=f; p(1,3)=-1;
            m=freqstudy.measure(p,f);
            test.verifyEqual(m,[200/12 0 200 200 2/12 1 1 1],'AbsTol',1e-12)
        end
        function lockedBeforeFreeze(test)
            test.verifyError(@()freqstudy.generate(tempname,true,0),'frequency:TestLocked')
            test.verifyError(@()freqstudy.data(tempname,"test"),'frequency:TestLocked')
        end
        function unsupportedExpertFallsBackToBeam(test)
            d=test.D; d.family(:)="By"; d.order(:)=1;
            w=freqstudy.fit(d,test.F,"experts","modes",freqstudy.candidates("experts"),42);
            d.family(:)="A";
            test.verifyEqual(freqstudy.predict(w,d),d.B)
        end
        function noTestLabelInDesign(test)
            fixture=test.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            freqstudy.initialize(test.Root,fixture.Folder);
            s=load(fullfile(fixture.Folder,'design.mat'));
            a=s.design(s.design.geometry=="uniform",:);
            b=s.design(s.design.geometry=="stepped",:);
            test.verifyEqual(a{:,[1,4:6,9:11]},b{:,[1,4:6,9:11]})
            test.verifyEqual(sum(a.split=="main"),384)
            test.verifyEqual(sum(a.split=="gap"),48)
            test.verifyEqual(sum(a.split=="extra"),48)
            test.verifyEqual(accumarray(b.group(b.split=="main"),1),[128;128;128])
            test.verifyEqual(size(unique(b{:,4:6},'rows'),1),864)
            lo=[.60 .060 .080 .30 .10 70e9 .25 2700];
            hi=[1.2 .100 .140 .95 .90 210e9 .35 8900];
            unit=(b{b.split=="extra",4:11}-lo)./(hi-lo);
            test.verifyEqual(sum(unit<0 | unit>1,2),ones(48,1))
            test.verifyEqual(sum(unit<0,1),[4 4 4 0 0 4 4 4])
            test.verifyEqual(sum(unit>1,1),[4 4 4 0 0 4 4 4])
            test.verifyFalse(any(startsWith(string(a.Properties.VariableNames),"solidHz")))
            test.verifyEqual(s.source.beam,(1:384)')
        end
    end
end

function c=firstRbf()
v=freqstudy.candidates("rbf"); c=v(1);
end
