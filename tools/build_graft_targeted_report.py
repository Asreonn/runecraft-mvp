#!/usr/bin/env python3
"""Rebuild the Turkish result tables from validated v4 measurements."""
import collections
import json
from pathlib import Path
import statistics

WORK = Path(__file__).resolve().parents[2]
ARMS = ('root','shallow','depth2','deep')
LABEL = {'root':'kök','shallow':'sığ','depth2':'D2','deep':'D3'}

def mean(values):
    return statistics.mean(values) if values else None

def fmt(x, digits=1):
    return '—' if x is None else f'{x:.{digits}f}'

def main():
    a=json.loads((WORK/'runs/final-analysis.json').read_text())
    assert a['valid_controls'] and len(a['controls'])==270, 'Full validated matrix required'
    original=(WORK/'REPORT.md').read_text()
    prefix=original.split('## Doğrulama')[0].split('## Sonuç tabloları')[0]
    prefix=prefix.replace('**Durum: ana ölçümler sürüyor.** Bu dosya tamamlandığında sonuç tabloları ve kanıta dayalı hükümle güncellenecek. Kabul edilen kohort `runs/final-manifest.json`; pilotlar bu kohorta dahil değildir.',
        '**Tamamlandı.** Kabul edilen kohort [final-manifest.json](runs/final-manifest.json); pilotlar bu kohorta dahil değildir. Oyun kuralları ve sayıları değişmedi.')
    prefix_lines=prefix.splitlines()
    prefix_lines[2]='**Sonuç.** '+(WORK/'runs/conclusion-short-tr.md').read_text().strip()
    prefix='\n'.join(prefix_lines)+'\n\n'
    lines=[prefix, '## Sonuç tabloları', '',
        'Ömür, maliyet ve hayatta kalma hücreleri on tohumun aritmetik ortalamasıdır; sabit zaman hücrelerinde yalnız belirtilen n kullanılır; hayatta kalma ortalama ± örneklem standart sapmasıdır. W25 sansürü ayrıca verilir. HP/kaçak ve tam DPS bütün gözlenen ömre aittir; eşit süreli karşılaştırma için T60 sütunları kullanılır. T60=yatırım sonrası ilk 60 simülasyon saniyesi; n pencereyi tamamlayan tohum sayısıdır. Eksik pencere sıfıra çevrilmez. 30/120 saniye, ortak tamamlanan dalgalar ve bütün tohumlar [ayrıntılı tablolarda](runs/final-tables.md) ve [analizde](runs/final-analysis.json) bulunur.', '',
        'DPS/1000 mana hücresi **toplam / yalnız müdahale harcaması** başına T60 DPS’dir. Donma/yavaşlama/sersemleme örtüşebilir. Yol %, düşman başına gözlenen en ileri yolun ortalamasıdır. Geç, yolun son %25’ine ulaşan düşman adedidir. Tetik, çalışan graft op sayısıdır.', '']
    rows=a['per_seed']
    for wave in (10,15,20):
        lines += [f'### W{wave} bağımsız yatırım', '', '| Aile / kol | Tamamlanan W ± SS | W25 sansür | HP kaybı / kaçak (ömür) | DPS ömür / T60 | n60 | DPS/1000 mana toplam / müdahale | Donma / yavaş / stun sn; kontrol % T60 | İtme / geç T60 | Yol % T60 | Aşı tetik T60 | Müdahale mana |', '|---|---|---|---|---|---|---|---|---|---|---|---|']
        for scenario in sorted({r['scenario'] for r in rows}):
            for arm in ARMS:
                rs=[r for r in rows if (r['scenario'],r['origin_wave'],r['arm'])==(scenario,wave,arm)]
                assert len(rs)==10
                ws=[r['fixed60'] for r in rs if r['fixed60'] is not None]
                def m(k): return mean([w[k] for w in ws if w.get(k) is not None])
                v=[scenario+' / '+LABEL[arm],fmt(mean([r['completed_absolute'] for r in rs]))+' ± '+fmt(statistics.stdev(r['completed_absolute'] for r in rs)),str(sum(r['censored_at_25'] for r in rs))+'/10',
                    fmt(mean([r['full_lifetime']['hp_lost'] for r in rs]))+' / '+fmt(mean([r['full_lifetime']['leaks'] for r in rs])),
                    fmt(mean([r['full_lifetime']['real_dps'] for r in rs]))+' / '+fmt(m('real_dps')),str(len(ws)),
                    fmt(m('dps_per_total_mana')*1000 if m('dps_per_total_mana') is not None else None)+' / '+fmt(m('dps_per_intervention_mana')*1000 if m('dps_per_intervention_mana') is not None else None),
                    ' / '.join(fmt(m(k)) for k in ('frozen_s','slowed_s','stunned_s'))+'; '+fmt(m('controlled_fraction')*100 if m('controlled_fraction') is not None else None)+'%',
                    fmt(m('pushes'))+' / '+fmt(m('late_path_enemies')),fmt(m('mean_max_progress')*100 if m('mean_max_progress') is not None else None),
                    fmt(mean([w['combat_stats'].get('graft_trigger',0) for w in ws]),0),fmt(mean([r['spent_intervention'] for r in rs]),0)]
                lines.append('| '+' | '.join(v)+' |')
        lines.append('')
    lines += ['### Eşlenik kazanım ve tohum yayılımı', '',
        'Farklar D2 veya D3 eksi sığdır. Hayatta kalma farkı her on tohumda ölçülür; galibiyet/eşitlik/mağlubiyet kaç tohumda daha çok dalga tamamlandığını gösterir. T60 farkı yalnız her iki pencerenin de bulunduğu eşleşmelerden gelir; n ayrıca verilir. HP kaybı, kaçak ve geç yol farkında eksi değer iyidir. Aralıklar gözlenen min–maks değerlerdir; çoklu karşılaştırma için düzeltilmiş anlamlılık testi yapılmadı.', '',
        '| Aile / W / kol | ΔW ort ± SS [min,maks] | G/E/M | T60 n | ΔHP / kaçak T60 | ΔHP / kaçak ortak tam dalga | Δgeç düşman T60 | Δyol yüzde puan | Δkontrol düşman-sn | ΔDPS |', '|---|---|---|---|---|---|---|---|---|---|']
    for p in a['paired_summary']:
        ms=p['metrics'];delta=ms['completed_absolute']
        ps=[q for q in a['paired_per_seed'] if (q['scenario'],q['origin_wave'],q['comparison'])==(p['scenario'],p['origin_wave'],p['comparison'])]
        wins=sum(q['delta']['completed_absolute']>0 for q in ps);loss=sum(q['delta']['completed_absolute']<0 for q in ps)
        def d(k): return ms.get('fixed60.'+k,{}).get('mean')
        vals=[f"{p['scenario']} / {p['origin_wave']} / {p['comparison'].split('-')[0]}",
            f"{delta['mean']:+.2f} ± {delta['sd']:.2f} [{delta['min']:+.0f},{delta['max']:+.0f}]",f'{wins}/{len(ps)-wins-loss}/{loss}',str(ms.get('fixed60.real_dps',{}).get('n',0)),
            fmt(d('hp_lost'))+' / '+fmt(d('leaks')),fmt(ms.get('pair_common_complete.hp_lost',{}).get('mean'))+' / '+fmt(ms.get('pair_common_complete.leaks',{}).get('mean'))+' (n='+str(ms.get('pair_common_complete.hp_lost',{}).get('n',0))+')',fmt(d('late_path_enemies')),fmt(d('mean_max_progress')*100 if d('mean_max_progress') is not None else None),fmt(d('controlled_s')),fmt(d('real_dps'))]
        lines.append('| '+' | '.join(vals)+' |')
    lines += ['', '### Tetik ve mini teslimi', '', '| Aile / W / kol | Donma / donmuş ölüm / shard T60 | Mini oluşum ömür / mini saldırı T60 | Mini cold / slow / charge T60 | Alan örneği-sn T60 |', '|---|---|---|---|---|']
    for w in (10,15,20):
        for sc in sorted({r['scenario'] for r in rows}):
            for arm in ARMS[1:]:
                ws=[r['fixed60'] for r in rows if (r['scenario'],r['origin_wave'],r['arm'])==(sc,w,arm) and r['fixed60'] is not None]
                def c(k): return mean([x['combat_stats'].get(k,0) for x in ws])
                full=[r['full_lifetime'] for r in rows if (r['scenario'],r['origin_wave'],r['arm'])==(sc,w,arm)]
                spawn=mean([sum(v for k,v in x['combat_stats'].items() if k.startswith('tool.mini_spawn.')) for x in full])
                vals=[f'{sc} / {w} / {LABEL[arm]}',' / '.join(fmt(c(k),0) for k in ('freeze','kill_frozen','shard')),fmt(spawn,0)+' / '+fmt(c('mini_payload.attack'),0),
                    ' / '.join(fmt(c('mini_payload.status.'+k),0) for k in ('cold','slow','charge')),fmt(mean([x.get('field_instance_s',0) for x in ws]))]
                lines.append('| '+' | '.join(vals)+' |')
    lines += ['', '### Derinliğe göre maliyet', '',
        'Ücretler işlem makbuzlarından, donörün son ağaç derinliğiyle gruplanır. D0 ortak destek kökü yükseltmelerini; D1/D2/D3 malzeme + o seviyeye bağlama ücretini içerir. Önceden sahip olunan gövdenin bedeli yeniden yazılmaz. Aşağıdaki bütün aşı kollarında aynı aile/nokta/tohum için toplam harcama birebirdir.', '',
        '| Aile / W / kol | D0 | D1 | D2 | D3 | Toplam | Kullanılmayan 1600 |', '|---|---|---|---|---|---|---|']
    for w in (10,15,20):
        for sc in sorted({r['scenario'] for r in rows}):
            for arm in ARMS:
                cs=[c for c in a['costs'] if (c['scenario'],c['origin_wave'],c['arm'])==(sc,w,arm)]
                vals=[f'{sc} / {w} / {LABEL[arm]}']+[fmt(mean([c['receipt_cost_by_final_depth'].get(str(d),0) for c in cs]),1) for d in range(4)]+[fmt(mean([c['spent'] for c in cs]),1),fmt(mean([c['cap']-c['spent'] for c in cs]),1)]
                lines.append('| '+' | '.join(vals)+' |')
    lines += ['', '## Kanıta dayalı yanıt', '', (WORK/'runs/findings-tr.md').read_text(), '', '## Doğrulama ve sınırlar', '', (WORK/'runs/verification-tr.md').read_text()]
    (WORK/'REPORT.md').write_text('\n'.join(lines)+'\n')

if __name__=='__main__': main()
