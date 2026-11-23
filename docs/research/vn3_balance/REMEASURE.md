# VN3-8 — Denge tablosu, belirlenimci simle yeniden ölçüm (20 Kas 2026)

VN2'nin birleşik tam koşusu (`tests/artifacts/vnext/balance_vn2merge.json`) simler arası durum sızıntısıyla ölçülmüştü
(kök nedenler `docs/DECISIONS.md` "VN3-8 denge simi belirlenimciliği"; en büyüğü: kampanya senaryosu sonrası yapay
senaryoların dalga 12 / harita 3 düşmanlarıyla koşması). Aynı yapı listesi düzeltilmiş simle yeniden koşuldu:

    godot --headless --path . --script res://tools/vnext/balance_sims.gd -- --builds tools/vnext/extra_vn2_all.json \
      --out res://tests/artifacts/vnext/balance_vn3det.json

26 standart + 60 ek tarif × 10 senaryo = 860 sim + 3 ekonomi kolu. Belirlenimcilik kontrolü (`tools/vnext/determinism_check.sh`)
golem5, chain4+frags ve deep volcano için tek başına = başka yapılardan sonra = ikinci süreç. Analiz
`python3 tools/vnext/vn2_targets.py balance_vn3det.json balance_vn2merge.json`.

## Sonuç

- **VN2'nin en baskın yapısı büyük ölçüde ölçüm hatasıydı:** `B deep3 shower` ortalama 2,25 → **1,28** × yerli referans
  ("three" senaryosunda −3,5). Healers senaryosunda hâlâ ikincinin 2 katından fazla (4,14 ×ref): tek kalan baskınlık uyarısı.
  VN2'de kullanıcı bu yönü bilerek bırakmıştı; değer değiştirilmedi.
- Meteor yağmuru ailesi genel olarak biraz düştü (`burn+meteor shower` 1,04 → 0,85; `B deep shower` 1,19 → 0,93),
  `deep volcano` biraz yükseldi (1,01 → 1,19). Kademe baskınlık alarmı yok (A 5/10, B 3/10 senaryo kazananı).
- Yerli (aşısız) satırların medyan değişimi %1; uç değerler eski sızıntılı satırlardan (örn. eskiden geç oyun
  hızındaki düşmanlara karşı sıfıra yakın ölçülen hızlı senaryolar).
- Ekonomi kolları: Mana kulesi 6 dalgada 206 (G4) / 273 (G5) rün manası; öldürme manası 258–300.
- **Denge değeri değiştirilmedi.** VN2'nin tuning kararları (meteor yağmuru payı 10, derinlik 1,35 …) sızıntılı tabana
  göre verilmişti; yeni tablo onları geçersiz kılmıyor (yön aynı, büyüklük küçüldü). İleride ayar gerekirse bu tablo taban.

## Yapı başına ortalama (×yerli referans, 10 senaryo), en çok değişenden

| Yapı | kademe | ort. ×ref eski | ort. ×ref yeni | fark | en çok değişen senaryo |
|---|---|---:|---:|---:|---|
| B deep3 shower | B | 2.25 | 1.28 | -0.97 | three -3.53 |
| B d3 golem elec | B | 1.76 | 1.49 | -0.27 | ten -0.88 |
| B deep shower | B | 1.19 | 0.93 | -0.26 | single_boss -1.42 |
| burn+meteor shower | B | 1.04 | 0.85 | -0.19 | single_boss -0.67 |
| B poison+shower | B | 1.35 | 1.17 | -0.18 | single_boss -0.71 |
| deep volcano | B | 1.01 | 1.19 | +0.18 | healers +0.68 |
| B stonehit+shower | B | 0.93 | 0.78 | -0.15 | single_boss -0.50 |
| B chain+shower | B | 1.11 | 1.00 | -0.11 | fast -0.63 |
| A d1 golem/chill | A | 1.84 | 1.96 | +0.11 | healers +0.56 |
| chain4+frags | B | 1.31 | 1.21 | -0.09 | control_resist -0.23 |
| chain+frags | A | 0.38 | 0.31 | -0.07 | ten -0.10 |
| B d3 golem G4 | B | 0.88 | 0.95 | +0.07 | fast +0.36 |
| B ice+shrapnel | B | 0.46 | 0.40 | -0.07 | control_resist -0.17 |
| B deep strike | B | 0.87 | 0.81 | -0.06 | control_resist -0.17 |
| burn+shower | A | 0.79 | 0.85 | +0.06 | armored +0.21 |
| golem5 | B | 0.25 | 0.29 | +0.04 | wave_m1_w6 +0.52 |
| s2a_deep_bleed | A | 0.35 | 0.31 | -0.04 | fast -0.36 |
| burn+intensity+contagion | B | 0.40 | 0.36 | -0.03 | control_resist -0.08 |
| B d1 pool/burn | B | 0.61 | 0.59 | -0.03 | control_resist -0.12 |
| s2b_deep_burn_chain | B | 0.13 | 0.16 | +0.03 | healers +0.07 |
| meteor3 | A | 0.44 | 0.47 | +0.03 | three +0.16 |
| A d2 golem/tick | A | 1.59 | 1.61 | +0.03 | crowd25 -0.29 |
| s2b_bleed_contagion | B | 0.67 | 0.64 | -0.03 | wave_m3_w12 -0.17 |
| B d2 golem/chain | B | 1.33 | 1.31 | -0.02 | fast -0.22 |
| B d1 slam/golem | B | 0.22 | 0.24 | +0.02 | wave_m1_w6 +0.15 |
| B chain+wave | B | 0.71 | 0.69 | -0.02 | fast -0.34 |
| B d3 volcano G4 | B | 0.89 | 0.90 | +0.02 | armored +0.34 |
| hive5 | B | 0.20 | 0.22 | +0.02 | wave_m1_w6 +0.12 |
| s2a_frags_poison | A | 0.95 | 0.93 | -0.02 | healers -0.16 |
| s2b_chain_prism | B | 0.73 | 0.74 | +0.02 | healers +0.11 |
| B burn5+strike | B | 0.36 | 0.35 | -0.02 | control_resist -0.09 |
| A d1 volcano/burn | A | 0.93 | 0.94 | +0.02 | armored -0.07 |
| B deep stone line | B | 0.60 | 0.62 | +0.01 | fast +0.26 |
| s2b_burn_fork | B | 0.40 | 0.41 | +0.01 | healers +0.08 |
| B d2 pool/burn | B | 0.55 | 0.57 | +0.01 | wave_m3_w12 +0.10 |
| s2b_poison_ember | B | 0.76 | 0.75 | -0.01 | wave_m3_w12 -0.10 |
| A d1 volcano/electric | A | 0.81 | 0.82 | +0.01 | healers +0.12 |
| s2a_burn_bounce | A | 0.66 | 0.67 | +0.01 | healers +0.05 |
| stone3 | A | 0.63 | 0.64 | +0.01 | healers +0.11 |
| s2a_bleed_toxic | A | 0.67 | 0.65 | -0.01 | fast -0.06 |
| s2a_trail_poison | A | 1.75 | 1.74 | -0.01 | fast +0.13 |
| s2a_poison_trail | A | 0.65 | 0.64 | -0.01 | healers -0.07 |
| A d1 hive/burn | A | 0.90 | 0.91 | +0.01 | healers +0.08 |
| golem slam chain | B | 0.83 | 0.82 | -0.01 | wave_m1_w6 -0.11 |
| burn stack+rupture | B | 0.45 | 0.46 | +0.01 | healers +0.05 |
| electric5 | B | 0.92 | 0.93 | +0.01 | wave_m1_w6 +0.10 |
| B d1 relay/tick | B | 0.72 | 0.71 | -0.01 | healers -0.06 |
| fire3 | A | 1.11 | 1.11 | -0.01 | healers +0.08 |
| A d1 hive/stone | A | 0.77 | 0.77 | +0.01 | healers +0.09 |
| s2b_burn_intensity | B | 0.55 | 0.54 | -0.01 | armored -0.05 |
| B d1 golem/chain | B | 0.87 | 0.87 | -0.01 | wave_m1_w6 -0.06 |
| electric3 | A | 0.64 | 0.65 | +0.01 | fast +0.07 |
| s2b_link_chain | B | 0.25 | 0.24 | -0.01 | wave_m1_w6 -0.11 |
| s2b_deep_plague | B | 1.11 | 1.11 | +0.01 | wave_m1_w6 -0.05 |
| chain+volcano | B | 0.78 | 0.78 | +0.01 | healers +0.05 |
| s2b_poison_rupture | B | 0.55 | 0.55 | -0.01 | wave_m1_w6 -0.05 |
| poison5 | B | 1.17 | 1.16 | -0.00 | healers -0.09 |
| fire5 | B | 0.92 | 0.91 | -0.00 | fast +0.09 |
| A d1 freeze/tick | A | 0.62 | 0.63 | +0.00 | control_resist +0.04 |
| ice3 | A | 0.34 | 0.34 | +0.00 | healers +0.03 |
| volcano3 | A | 0.39 | 0.39 | +0.00 | wave_m1_w6 +0.08 |
| s2a_pierce_burn | A | 0.52 | 0.52 | -0.00 | wave_m3_w12 +0.05 |
| s2b_burn_overload | B | 0.56 | 0.56 | +0.00 | control_resist -0.08 |
| A burn+strike | A | 0.35 | 0.35 | +0.00 | armored -0.04 |
| s2a_hit_pierce | A | 0.73 | 0.74 | +0.00 | crowd25 -0.05 |
| poison3 | A | 1.24 | 1.24 | +0.00 | healers -0.10 |
| A chain+push | A | 0.15 | 0.16 | +0.00 | fast +0.02 |
| A stone+shower | A | 0.53 | 0.54 | +0.00 | wave_m3_w12 +0.04 |
| A chain+ring | A | 0.38 | 0.38 | +0.00 | wave_m3_w12 +0.02 |
| A burn+shards | A | 0.85 | 0.85 | -0.00 | wave_m3_w12 -0.08 |
| B d1 shards/pierce | B | 0.32 | 0.32 | -0.00 | wave_m1_w6 -0.04 |
| A d1 volcano/beam | A | 0.89 | 0.89 | +0.00 | healers +0.10 |
| burn+toxic | A | 0.54 | 0.54 | +0.00 | ten -0.03 |
| mana5 | B | 0.25 | 0.25 | -0.00 | wave_m1_w6 -0.04 |
| s2a_chain_bleed | A | 0.73 | 0.72 | -0.00 | wave_m3_w12 +0.03 |
| burn+contagion | A | 0.95 | 0.95 | +0.00 | wave_m3_w12 +0.07 |
| A ice+strike | A | 0.24 | 0.25 | +0.00 | healers +0.02 |
| light5 | B | 0.48 | 0.48 | -0.00 | healers +0.07 |
| A d2 volcano/burn | A | 1.64 | 1.64 | -0.00 | wave_m3_w12 +0.13 |
| s2a_push_bleed | A | 0.39 | 0.38 | -0.00 | crowd25 -0.01 |
| mana chain | B | 0.10 | 0.10 | -0.00 | wave_m1_w6 -0.02 |
| s2b_prism_burn | B | 0.21 | 0.21 | -0.00 | healers +0.02 |
| B beam+strike deep | B | 0.27 | 0.27 | +0.00 | wave_m1_w6 -0.03 |
| A fire1+strike | A | 0.29 | 0.29 | -0.00 | wave_m1_w6 -0.02 |
| A beam+shards | A | 0.38 | 0.38 | -0.00 | fast -0.03 |
| s2b_freeze_heat | B | 0.11 | 0.11 | -0.00 | healers +0.02 |

## vn2_targets çıktısı

```
== focus builds: x native ref (base -> merged)
  burn+meteor shower         crowd2 0.66->0.66  wave_m 1.32->1.06  single 2.10->1.44
  chain4+frags               crowd2 1.15->1.07  wave_m 0.87->0.78  single 0.17->0.17
  chain+frags                crowd2 0.39->0.31  wave_m 0.28->0.23  single 0.08->0.08
  burn+shower                crowd2 1.10->1.10  wave_m 2.01->2.12  single 0.34->0.34
  deep volcano               crowd2 1.27->1.33  wave_m 1.76->1.53  single 0.10->0.10
  burn+contagion             crowd2 1.18->1.18  wave_m 1.34->1.42  single 1.03->1.03
  burn+toxic                 crowd2 0.46->0.46  wave_m 0.45->0.46  single 0.68->0.68
  burn stack+rupture         crowd2 0.36->0.35  wave_m 0.89->0.92  single 0.31->0.31
  burn+intensity+contagion   crowd2 0.35->0.31  wave_m 0.79->0.73  single 0.20->0.20
  golem slam chain           crowd2 0.97->0.96  wave_m 0.47->0.46  single 0.12->0.12

== per tier, scenario: top 3 per mana (x ref)
  A armored        A d1 golem/chill 2.23, s2a_trail_poison 2.09, A d2 golem/tick 1.93
  A control_resist A d1 golem/chill 2.64, A d2 golem/tick 2.12, s2a_trail_poison 1.98
  A crowd25        A d1 golem/chill 2.30, s2a_trail_poison 2.19, A d2 volcano/burn 1.89
  A fast           s2a_trail_poison 1.98, s2a_bleed_toxic 1.68, s2a_chain_bleed 1.51
  A healers        A d1 golem/chill 2.14, A d2 golem/tick 1.54, s2a_trail_poison 1.48
  A single_boss    A d1 golem/chill 3.02, A d2 volcano/burn 2.80, A d2 golem/tick 2.67
  A ten            A d1 golem/chill 2.46, s2a_trail_poison 2.20, A d2 golem/tick 1.68
  A three          A d1 golem/chill 1.72, A d2 volcano/burn 1.56, s2a_frags_poison 1.35
  A wave_m1_w6     fire3 1.23, s2a_trail_poison 1.18, poison3 1.15
  A wave_m3_w12    A d2 volcano/burn 2.60, A d2 golem/tick 2.59, A burn+shards 2.55
  tier A winners {'A d2 golem/tick': 3, 'A d2 volcano/burn': 5, 's2a_trail_poison': 1, 'A d1 golem/chill': 1} -> ok (5/10)
  B armored        B d3 golem elec 2.47, B d2 golem/chain 2.03, B d3 golem G4 1.76
  B control_resist B d3 golem elec 2.47, B d2 golem/chain 1.99, deep volcano 1.66
  B crowd25        s2b_deep_plague 1.57, B d3 golem elec 1.52, deep volcano 1.33
  B fast           B deep3 shower 2.36, B chain+shower 2.26, chain4+frags 1.98
  B healers        B deep3 shower 4.14, B deep shower 1.56, chain4+frags 1.55  ** >2x second
  B single_boss    B deep shower 2.28, poison5 2.26, B poison+shower 1.97
  B ten            B d3 golem elec 1.51, chain4+frags 1.39, B d2 golem/chain 1.36
  B three          poison5 1.40, deep volcano 1.23, B poison+shower 1.22
  B wave_m1_w6     B d3 golem elec 1.69, B d2 golem/chain 1.64, chain+volcano 1.50
  B wave_m3_w12    B deep3 shower 2.15, s2b_deep_plague 2.11, fire5 1.81
  tier B winners {'B d3 golem G4': 3, 'B d3 golem elec': 1, 'B deep3 shower': 3, 'B deep shower': 1, 'B poison+shower': 1, 'B d2 golem/chain': 1} -> ok (3/10)

native rows changed vs base: 88 [('fire3', 'three'), ('fire3', 'crowd25'), ('fire3', 'fast'), ('fire3', 'healers'), ('fire3', 'wave_m1_w6'), ('fire3', 'wave_m3_w12')]
   economy:no_mana {'kill_mana': 300.0, 'rune_mana': 0.0, 'kills': 50, 'leaks': 1, 'time': 117.233333333329}
   economy:mana {'kill_mana': 258.0, 'rune_mana': 206.158991153346, 'kills': 43, 'leaks': 8, 'time': 121.066666666662}
   economy:mana5 {'kill_mana': 276.0, 'rune_mana': 273.329180880772, 'kills': 46, 'leaks': 5, 'time': 118.599999999996}
PROBLEMS: 89
```
