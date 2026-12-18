"""One spreadsheet-friendly table with exact package and test bindings."""
import csv,io,json
from pathlib import Path
from project import ROOT,sha,write


def read(path):return json.loads(path.read_text())


def main():
    base=ROOT/'src/gyruss-nova/build';rows=[];cases=[];builds=[]
    for pool in ('13-10','12-10','13-9','12-9','11-8'):
        root=ROOT if pool=='13-10'else ROOT/'build/pool-scan-trials'/pool
        out=root/'src/gyruss-nova/build';v=read(out/'verification.json')
        assert v['status']=='passed' and sha(Path(v['archive']).read_bytes())==v['archive_sha256']
        builds.append(dict(pool=pool,verification=v,
            pool_trial=read(root/'POOL_TRIAL.json')if pool!='13-10'else None,
            bounds_fixture=read(out/'pool-scan-fixture.json')if pool!='13-10'else None))
        for speed in (125,150):
            count='13-10'if pool=='13-10'else'None-None'
            path=out/f'budget-73-{count}-entry{speed}-enemy{speed}-bonus100/report.json'
            r=read(path)
            assert(r['source_sha256'],r['archive_sha256'])==(v['source_sha256'],v['archive_sha256'])
            c=r['timing']['completed'];regular=c['regular_single'];chance=c['chance_single']
            row=dict(moving_slots=int(pool.split('-')[0]),bullet_slots=int(pool.split('-')[1]),
                entry_percent=speed,enemy_percent=speed,bonus_percent=100,
                regular_peak_ms_no_nesting=round(regular['peak_us']/1000,6),
                chance_peak_ms_no_nesting=round(chance['peak_us']/1000,6),
                regular_full_outer_peak_ms=round(c['regular']['peak_us']/1000,6),
                regular_deadline_misses=c['regular']['over'],chance_deadline_misses=c['chance']['over'],
                nested_entries=r['timing']['nested'],unexpected_resets=r['scenario']['unexpected_resets'],
                budget_pass=c['regular']['over']==0 and c['chance']['over']==0 and r['timing']['nested']==0,
                source_sha256=r['source_sha256'],archive_sha256=r['archive_sha256'])
            rows.append(row);cases.append(dict(pool=pool,report=r))
    diagnostic=[]
    for center,bullets,speed in ((12,10,125),(13,9,125),(12,9,125),(8,6,125),(0,0,125),(12,9,150)):
        diagnostic.append(read(base/f'budget-73-{center}-{bullets}-entry{speed}-enemy{speed}-bonus100/report.json'))
    bench=read(ROOT/'build/pool-cost-benchmark.json')
    report=dict(budget_us=16500.0165,hardware_timing_passed=False,rows=rows,builds=builds,
        controlled_cost_benchmark=bench,live_cases=cases,admission_only_diagnostics=diagnostic,
        preparation_script_sha256=sha((ROOT/'tools/prepare_pool_scan_trial.py').read_bytes()),
        active_source_unchanged=True,workbook_unchanged=True,package_checks_skipped=True,deployed=False,
        limits='Original-clock15k-frame live scenarios per candidate, same start board73 and difficulty8; outcomes diverge with native RNG and CPU timing. Peaks are observations, not controlled per-slot marginal costs or hardware approval. Compiled private pools shrink; native ten entry/orb/asteroid records remain. Speed uses declared DATA overrides and Bonus100%, so125/150% are not multiplied twice. Full outer latency and nested counts retained. No passing complete configuration found.')
    write(ROOT/'docs/POOL_SPEED_BUDGET_RESULTS.json',report)
    f=io.StringIO(newline='');w=csv.DictWriter(f,fieldnames=list(rows[0]),lineterminator='\n');w.writeheader();w.writerows(rows)
    write(ROOT/'docs/POOL_SPEED_BUDGET.csv',f.getvalue())
    text='''# Moving slots, bullets and the frame budget

Removing slots helps, but none of these configurations meets the16.5000165ms
budget at125% or150%. These are actual shortened processing pools, not just
lower spreadsheet admission limits. The active source/workbook and installed
ROM are unchanged; four experimental builds live under`build/pool-scan-trials/`.

## Actual compiled pool results

Each candidate runs15000 original-clock frames starting at board73, difficulty8.
Entry and Enemy use the listed speed. Bonus is100%, making chance movement
the same125/150% combined rate. Other tuning values remain as in the workbook,
clamped only to the smaller physical pool. Both regular and chance gameplay
were reached. All ten runs had zero unexpected resets.

| Moving slots | Bullet slots | Combat peak at125% | Combat peak at150% |
| ---: | ---: | ---: | ---: |
'''
    for pool in ('13-10','12-10','13-9','12-9','11-8'):
        m,b=map(int,pool.split('-'));r=[r for r in rows if(r['moving_slots'],r['bullet_slots'])==(m,b)]
        text+=f"| {m} | {b} | {r[0]['regular_peak_ms_no_nesting']:.3f}ms | {r[1]['regular_peak_ms_no_nesting']:.3f}ms |\n"
    text+='''
Peaks above exclude nested interrupts to compare routine workloads. All fail
even on that basis; full outer peaks, missed deadlines and nesting are retained
in the CSV/JSON. Live outcomes differ because the native refresh-register RNG,
collisions and subsequent formation choices change with CPU timing. Small
differences are not per-slot prices, and150% is not established as cheaper
than125% by a smaller peak in one run.

## Controlled cost of one slot

The fixed-workload benchmark seeds the same actor states, positions and32 clock
phases in each actual compiled image. Its actor timings exclude collisions,
copies, ship/obstacle work and the rest of the NMI. Bullet timings cover only
their update routine, and bullet travel speed is unchanged by Entry/Enemy%.

Removing one busy private actor (13 to12) saves about0.77ms on average at125%,
or0.88ms at150%, in this seeded entry-state workload. On the expensive two-tick
frames it saves1.05ms. Removing one busy bullet (10 to9) saves0.146ms in its
update routine. An empty actor slot saves0.043ms; an empty bullet slot saves
0.034ms. Real savings depend on state/occupancy; copy, collision and conversion
reductions are additional work and are not included in those component prices.

At125%, actors receive an extra complete update once every four frames; at150%
it happens every other frame. Actors in a speed group currently share those
extra-update frames. Both rates can therefore hit the same two-update peak,
with150% doing so more often. This explains why a25% average speed increase
can create a much larger worst-frame workload.

## What the spreadsheet limits can and cannot do

Lowering Center max narrows new center-attack admission. It does not shorten
all compiled scans and does not reduce the native formation-entry batch.
Lowering Bullet max also controls admission, not all fixed processing costs.
The supplemental125% diagnostics found these regular single-entry peaks:

| Center limit | Bullet limit | Peak |
| ---: | ---: | ---: |
| 13 | 10 | 22.865ms |
| 12 | 10 | 22.353ms |
| 13 | 9 | 22.865ms |
| 12 | 9 | 22.353ms |
| 8 | 6 | 22.661ms |
| 0 | 0 | 20.574ms |

The zero/zero diagnostic recorded zero fired shots but did not reach a timed
chance gameplay sample, so it is not a complete-stage pass. Death effects may
occupy projectile storage even with shot admission zero. Formation enemies and
their direct route/return states still move when center-release admission is0.
No global formation-enemy count limit is provided by Center max.

## What125/150% needs

One removed actor or bullet cannot close the measured gap. Even11/8 remains
about4.5ms above budget in these regular scenarios. These tests establish no
safe pool combination for either requested speed; do not extrapolate a safe
count by multiplying or subtracting the averages above.

Formation movement remains a major bottleneck: the11/8,125% peak includes
12.994ms of inclusive enemy work, within which routed updates take11.732ms.
Center and bullet limits cannot remove that route work. The next useful engine
targets are distributing extra actor updates across frames, reducing route
interpreter cost, or allowing fewer formation members to move concurrently.
Each requires geometry, warning, collision and full-frame timing validation.
None is implemented or claimed safe by this experiment.

Some chance samples fit125/150%, while other packages/earlier runs exceed the
deadline at those same rates. Chance stages use ten native entry slots and no
enemy shots; shrinking private center pools does not directly reduce that
active formation workload. No higher chance ceiling is approved here.

## Build and bounds evidence

`tools/prepare_pool_scan_trial.py` creates isolated source projects, shortens
private actor update/hit/wait loops and shot update/hit/star scans, then adjusts
copy sizes and Konami conversion counts. Shared bases0180/01B0 and native ten
entry/orb/asteroid slots remain. Density prefixes cannot allocate retired slots;
cleanup still clears the old larger storage. Guard expectations change to the
explicit experimental counts; collision geometry and native integrity routines
remain checked. All four builds pass assembly/layout/integrity/member checks.

Each experimental archive passes2156 declared bounds checks: retired actors
and bullets do not update, shared-copy gaps keep their canaries, and all256
boards with entry active/inactive stay within compiled admission prefixes.
This is not a full gameplay, raster or physical-hardware validation. Routine
package smoke was skipped as requested; deployment/export remain blocked.

Open [POOL_SPEED_BUDGET.csv](POOL_SPEED_BUDGET.csv) in Excel to sort/filter the
ten actual-pool results. Complete source/package bindings, live reports,
component benchmarks and fixture evidence are in
[POOL_SPEED_BUDGET_RESULTS.json](POOL_SPEED_BUDGET_RESULTS.json).
'''
    write(ROOT/'docs/POOL_SPEED_BUDGET.md',text)
    print('Wrote docs/POOL_SPEED_BUDGET.md, .csv and _RESULTS.json')


if __name__=='__main__':main()
