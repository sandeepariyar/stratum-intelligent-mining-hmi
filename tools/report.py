"""Aggregate fresh --benchmark results and propagate exact values to the case study."""
from pathlib import Path
import json,sys
root=Path(__file__).resolve().parents[1]
src=Path(sys.argv[1])
docs=root/'docs'
assets=root/'assets'
loader=json.loads((assets/'loader.json').read_text())
mine=json.loads((assets/'mine.json').read_text())
names=['High','Industrial','Lightweight']
table=['# STRATUM | Measured results','',
'The desktop benchmark replays the approach to North face 04. Each profile starts at tick 640 and uses the same follow camera. A warm-up precedes each timed window of approximately 5.5 seconds. The host desktop was active.','',
'## Offline geometry budget','',
'Triangle and vertex counts include four placements of the shared tyre and index all loader subassemblies, including optional and hidden parts. Transfer size counts one file per unique assembly within a profile. The executable carries all profiles. The stock hydraulic primitives, routes, perception and animated discharge geometry are outside the offline counts.','',
'| Profile | Loader triangles | Loader vertices | Packed loader bytes | Mine triangles | Mine vertices | Packed mine bytes |','|---|---:|---:|---:|---:|---:|---:|']
series=[]
for k,name in enumerate(names):
    a=loader[str(k)]
    b=mine[k]
    v,t,size=[sum(row[i]*(4 if key=='tyre' and i!=2 else 1) for key,row in a.items()) for i in range(3)]
    m,n,s=[sum(row[i] for row in b.values()) for i in range(3)]
    table.append(f'| {name} | {t:,} | {v:,} | {size:,} | {n:,} | {m:,} | {s:,} |')
    series.append(dict(loader=t,vertices=v,bytes=size,mine=n))
table+=['',f"Lightweight removes {100*(1-series[-1]['loader']/series[0]['loader']):.1f}% of the full loader triangle budget. Silhouette and pivots use the same metre coordinates at every level. The detailed mesh is the reference. All three are indexed and packed.",'',
'The mine uses a 512 × 512 RGB relief and variation texture. One RGBA8 allocation would occupy 1 MiB or about 1.33 MiB including mip levels. The loader reuses the same source. Texture residency and reuse depend on the backend. The two custom fragment programs for field operation use vertex finish codes in place of one material per part. The studio adds its own floor program.','',
'## Windows desktop run','']
rows=[]
for width in (1920,1280):
    path=src/f'bench-{width}.json'
    entries=json.loads(path.read_text())
    first=entries[0]
    assert first['width']==width and first['height']==(1080 if width==1920 else 800)
    if width==1920:table+=[f"{first['device']} · {first['os']} · {first['quick3d'][3]} · Qt {first['qt']} · MinGW 13.1 · {first['build']}.",'']
    table+=[f"### {width} × {first['height']}",'',f"Process entry to first frame swap was {first['firstSwapMs']} ms at startup, before the test resizes the window.",'',
    '| Profile | Intervals | FPS | Mean ms | P95 ms | P99 ms | Draw calls | Mesh MiB | Working set MiB |','|---|---:|---:|---:|---:|---:|---:|---:|---:|']
    for k,j in enumerate(entries):
        assert j['profile']==k==j['lod']
        assert len(j['intervalsMs'])==j['frames'] and j['endTick']>j['startTick']+200
        a=j['quick3d']
        table.append(f"| {names[k]} | {j['frames']} | {j['fps']:.1f} | {j['mean']:.2f} | {j['p95']:.2f} | {j['p99']:.2f} | {a[0]} | {a[2]/1048576:.2f} | {j['rss']:.1f} |")
        rows.append([width,names[k],j['frames'],round(j['fps'],1),round(j['mean'],2),round(j['p95'],2),round(j['p99'],2),a[0],round(a[2]/1048576,2)])
    table.append('')
    (docs/path.name).write_bytes(path.read_bytes())
table+=['FPS is 1000 divided by mean frame-swap interval. Percentiles use the lower sorted index. The display is paced near 60 Hz. Short runs and scheduling jitter can move the average slightly above 60. These measurements do not establish an FPS advantage. Draw calls and mesh bytes are Quick 3D snapshots. Working set includes Qt, driver allocations and previously loaded assets. GPU time was unavailable. The raw quick3d array stores draw count, submitted vertices, mesh bytes, API, GPU timing and render timing. Zero GPU timing indicates no reading.','',
'The benchmark approach uses an empty bucket. No embedded hardware, real controller or mine was involved.','',
'## Functional regression','',
'The reference route took 134.58 simulated seconds and the bypass took 166.84. Each returned unloaded to node 4. The test binary also exercises frame validation, restricted routes, stop latching, manual motion, delayed replay, ray budgets, stale point suppression and discharge geometry. See tests/check.cpp.']
(docs/'Measurements.md').write_text('\n'.join(table)+'\n',encoding='utf-8')
(root/'web'/'measurements.js').write_text('const results='+json.dumps(rows)+';\nconst budget='+json.dumps(series)+';\n')
print('\n'.join(table))
