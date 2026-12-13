"""Stellt ein transportables Teilprojekt für Lernkurven und Berichte zusammen."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import hashlib

report = Path(__file__).resolve().parent
repo = report.parents[1]
src = repo/'Code v2'
exp = src/'experiments'
files = set()

def collect(folder, *patterns):
    for pat in patterns:
        files.update(p for p in folder.glob(pat) if p.is_file())

collect(report,'*.bib','*.tex','*.bbl','*.csv','*.py','*.md','*.pdf','kapitel/*.tex',
        'abbildungen/*.pdf','abbildungen/*.png')
collect(src/'studies/stepped_beam_experts','*.m')
collect(src,'+surrogate/+study/summarizeErrors.m')
collect(src/'workflows/stepped_beam/+stepstudy',*[s+'.m' for s in (
    'beam','curveDesign','curveReferences','curveSplits','design','fitStandardizedMlp',
    'solid','validateBeams')])
collect(exp/'stepped_beam_expert_curve','*.csv','models.mat','README.md')
collect(exp/'stepped_beam_learningcurve','*.csv','references/block_*.csv')
collect(exp/'stepped_beam_experts','*.csv')
collect(exp/'stepped_beam_24','*.csv')
for name in ['direct_optimizers_384','optimizers_384','kmedoids','sampling']:
    collect(exp/('stepped_beam_'+name),'summary.csv','by_run.csv','by_draw.csv','training_ids.csv')
for name in ['static','modal']:
    collect(exp/'comparison_dual_20261124'/name,'run_results.csv','search_costs.csv',
            'benchmark/summary.csv','benchmark/break_even.csv','pipeline_summary.csv',
            'analytical_comparison.csv','reference_costs_historical.csv')
for name in ('modal_mlp64_depth6_val64_20261206','modal_mlp128_val64_20261206','modal_rbf_grid_20261206'):
    collect(exp/name,'*.csv','REPORT.md')
collect(exp,'POD_MLP_LOSS_STUDY_20261107.md')
for name in ('fresh_validation_128_20261108','optimizer_pilot_20261108_v2',
             'learning_rate_study_20261108','width_study_20261109_with128','rank_study_20261110'):
    collect(exp/('pod_mlp_'+name),'summary*.csv','STUDY_SCOPE.txt')
collect(src/'studies/fem_reference_validation_v1/results','REPORT.md','remaining_static_20261106/REPORT.md')

assert len([p for p in files if p.name.startswith('block_')])==20
for p in (report/'main.pdf',report/'literaturstudie.pdf',report/'kapitel/kurvendaten.tex',
          src/'studies/stepped_beam_experts/runStepExpertCurve.m',
          exp/'stepped_beam_expert_curve/models.mat',src/'+surrogate/+study/summarizeErrors.m',
          exp/'comparison_dual_20261124/static/pipeline_summary.csv',
          exp/'comparison_dual_20261124/modal/run_results.csv'):
    assert p in files,p
target=report/'Gesamtstudie_Quellen_und_Daten.zip'
with ZipFile(target,'w',compression=ZIP_DEFLATED,compresslevel=7) as z:
    digests=[]
    for path in sorted(files):
        name=path.relative_to(repo).as_posix()
        data=path.read_bytes()
        z.writestr(name,data)
        digests.append(hashlib.sha256(data).hexdigest()+'  '+name)
    z.writestr('SHA256SUMS.txt','\n'.join(digests)+'\n')
with ZipFile(target) as z:
    assert z.testzip() is None
    for item in z.read('SHA256SUMS.txt').decode().splitlines():
        checksum,name=item.split('  ',1)
        assert hashlib.sha256(z.read(name)).hexdigest()==checksum
    print(len(files),'Dateien, Archiv und Pruefsummen kontrolliert.',target.stat().st_size,'Bytes.')
