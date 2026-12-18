classdef FrequencySweepSavedTest < matlab.unittest.TestCase
    %FrequencySweepSavedTest Integration checks after the default run exists.
    properties
        Base
        Output
    end
    methods (TestClassSetup)
        function prepare(test)
            import matlab.unittest.fixtures.PathFixture
            root = string(fileparts(fileparts(mfilename('fullpath'))));
            test.applyFixture(PathFixture(root))
            for name = ["frequency","frequency_neural","frequency_sweep","stepped_beam"]
                test.applyFixture(PathFixture(fullfile(root,'workflows',name)))
            end
            test.Base = fullfile(root,"experiments","frequency_v1");
            test.Output = fullfile(root,"experiments","frequency_sweep_v1");
            test.assumeTrue(isfile(fullfile(test.Output,'freeze.csv')),'Train the sweep first.')
        end
    end
    methods (Test)
        function manifestMatches(test)
            freqsweep.freeze(test.Base,test.Output,true)
            manifest = readtable(fullfile(test.Output,"freeze.csv"),'TextType','string','Delimiter',',');
            test.verifyEqual(nnz(startsWith(manifest.file,"models/")),68)
            test.verifyEqual(height(manifest),73)
        end
        function predictFromSavedModels(test)
            file = fullfile(test.Output,"confirmation_predictions.csv");
            test.assumeTrue(isfile(file),'Run confirmation first.')
            design = readtable(fullfile(test.Output,"confirmation_design.csv"),'TextType','string');
            pred = readtable(file,'TextType','string');
            labels = ["mlp","pod_mlp","gpr","pod_gpr","rbf","deeponet","pinn","control"];
            for g = ["uniform","stepped"]
                ix = find(design.geometry==g,1);
                [f,lambda] = compareSweepSpectrum(design{ix,4:11},false,44);
                test.verifyEqual(lambda{:,:},(2*pi*f{:,:}).^2,'RelTol',1e-14)
                block = pred(pred.pair==design.pair(ix) & pred.geometry==g & ismember(pred.seed,[0 44]),:);
                [ok,indices] = ismember(labels,block.method);
                test.assertTrue(all(ok))
                test.verifyEqual(f{:,2:end},block{indices,"predHz"+(1:6)}','RelTol',1e-6)
            end
        end
    end
end
