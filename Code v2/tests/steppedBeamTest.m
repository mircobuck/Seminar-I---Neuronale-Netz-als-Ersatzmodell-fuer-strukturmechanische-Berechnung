classdef steppedBeamTest < matlab.unittest.TestCase
    methods (TestClassSetup)
        function setupPaths(t)
            root = fileparts(fileparts(mfilename('fullpath')));
            t.applyFixture(matlab.unittest.fixtures.PathFixture(root))
            t.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(root,'workflows','stepped_beam')))
        end
    end

    methods (Test)
        function reproducibleDesignDoesNotChangeGlobalStream(t)
            before = rng;
            X = stepstudy.design();
            t.verifyEqual(rng,before)
            t.verifyEqual(stepstudy.design(),X)
            t.verifySize(unique(X,'rows'),[24 8])
            t.verifyGreaterThan(X(:,4:5),0)
            t.verifyLessThan(X(:,4:5),1)
        end

        function splitOfUniformSectionIsIrrelevant(t)
            x = [.8 .08 .12 1 .2 200e9 .3 7850];
            y = x; y(5) = .75;
            [F,~,modes] = stepstudy.beam([x;y]);
            t.verifyEqual(F(1,:),F(2,:),RelTol=1e-8)
            axial = sqrt(x(6)/x(8))/(4*x(1));
            t.verifyEqual(modes(:,19),[axial;axial],RelTol=1e-9)
        end

        function steppedAxialModeMatchesClosedForm(t)
            x = [.8 .08 .12 .45 .5 200e9 .3 7850];
            [~,~,modes] = stepstudy.beam(x);
            % Equal lengths give A1*cos(kL/2)^2 = A2*sin(kL/2)^2.
            f = sqrt(x(6)/x(8))*atan(1/sqrt(x(4)))/(pi*x(1));
            t.verifyEqual(modes(19),f,RelTol=1e-9)
        end

        function frequenciesScaleWithLengthAndStiffness(t)
            x = [.8 .08 .12 .6 .4 200e9 .3 7850];
            y = x; y(1:3) = 2*x(1:3);
            z = x; z(6) = 4*x(6);
            F = stepstudy.beam([x;y;z]);
            t.verifyEqual(F(2,:),F(1,:)/2,RelTol=1e-9)
            t.verifyEqual(F(3,:),2*F(1,:),RelTol=1e-9)
        end

        function quadraticSolidHasCorrectMassAndScaling(t)
            x = [.5 .08 .1 .5 .4 200e9 .3 7850];
            y = x; y(1:3) = 2*x(1:3);
            [F,info] = stepstudy.solid(x,2);
            volume = x(1)*x(2)*x(3)*(x(5)+(1-x(5))*x(4));
            t.verifyEqual(info.volume,volume,RelTol=1e-10)
            t.verifyLessThan(info.residual,1e-6)
            t.verifyGreaterThan(F,0)
            t.verifyGreaterThanOrEqual(diff(F),0)
            t.verifyEqual(stepstudy.solid(y,2),F/2,RelTol=1e-7)
        end

        function heldOutLabelsCannotAffectPredictions(t)
            X = stepstudy.design();
            B = stepstudy.beam(X);
            F = B.*(1+0.02*X(:,4));
            changed = F; changed(7,:) = 1e4*F(7,:);
            a = stepstudy.predictOne(X,F,B,7,42);
            b = stepstudy.predictOne(X,changed,B,7,42);
            t.verifyEqual(b,a)
        end

        function invalidGeometryIsRejected(t)
            x = [.8 .08 .1 0 .4 200e9 .3 7850];
            t.verifyError(@() stepstudy.beam(x),'stepstudy:Inputs')
            x(4:5) = [.6 1];
            t.verifyError(@() stepstudy.solid(x),'stepstudy:Inputs')
        end
    end
end
