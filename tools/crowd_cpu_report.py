#!/usr/bin/env python3
"""Produce Turkish AP12 measurement tables from source-backed JSON captures."""
import argparse
import json
from pathlib import Path

p = argparse.ArgumentParser(description=__doc__)
p.add_argument('before',type=Path)
p.add_argument('after',type=Path)
p.add_argument('out',type=Path)
a=p.parse_args()
b=json.loads(a.before.read_text())['rows']
c=json.loads(a.after.read_text())['rows']
key=lambda r:(r['build'],r['wave'],r['speed'])
new={key(r):r for r in c}
lines=['Ölçülen CPU süreleri ms: p50 / p95 / p99 / max. Son sütun, haritanın yalnız ilk adımı çıkarıldıktan sonraki p95 / max değerlerini gösterir. Tablodaki diğer sayılar ilk adımı içerir.','',
       '| Build | Dalga | Hız | Önce p50 / p95 / p99 / max | Sonra p50 / p95 / p99 / max | Sonra p95 / max (ilk hariç) |',
       '|---|---:|---:|---|---|---:|']
def fmt(row):return ' / '.join(f"{row['cpu_ms'][k]:.3f}" for k in ('p50','p95','p99','max'))
for r in b:
 n=new[key(r)]
 lines.append(f"| {r['build']} | {int(r['wave'])} | {r['speed']:g}× | {fmt(r)} | {fmt(n)} | {n['cpu_after_first_ms']['p95']:.3f} / {n['cpu_after_first_ms']['max']:.3f} |")
lines+=['','Profil toplamları kapsayıcıdır: alt çağrı üst çağrıda da vardır, sütunlar toplanamaz. Bir adım başına ortalama ms:','',
        '| Build (3× W25) | Şerit advance önce → sonra | Statü önce → sonra | Alan önce → sonra | Alan üyeliği sonra | VFX p95 önce → sonra | HUD p95 önce → sonra | Hedefleme in_range sonra | Canlı tepe | Alan tepe / ortalama |',
        '|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|']
for r in b:
 if r['wave']!=25 or r['speed']!=3:continue
 n=new[key(r)]
 avg=lambda row,group,k:row[group].get(k,0)/row['steps']/1000
 pair=lambda group,k:f'{avg(r,group,k):.3f} → {avg(n,group,k):.3f}'
 lines.append(f"| {r['build']} | {pair('lanes_us','advance')} | {pair('combat_us','tick_statuses')} | {pair('combat_us','update_fields')} | {avg(n,'membership_us','step')+avg(n,'membership_us','moved'):.3f} | {r['vfx_ms']['p95']:.3f} → {n['vfx_ms']['p95']:.3f} | {r['hud_ms']['p95']:.3f} → {n['hud_ms']['p95']:.3f} | {avg(n,'tower_us','in_range'):.3f} | {int(n['alive_peak'])} | {int(n['fields_peak'])} / {n['fields_mean']:.2f} |")
a.out.write_text('\n'.join(lines)+'\n')
