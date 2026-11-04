# RuneCraft oyuncu turları

Proje kökünden başlat:

```sh
bash tools/bg.sh start player 1250 -- bash tools/play_turn.sh --new --seed 3 --out tests/artifacts/my-run
bash tools/bg.sh wait player 60
```

`tests/artifacts/my-run/observation.json` oyuncu ekranıdır; `keywords` alanı oyundaki Alt sözlüğünü içerir. Seçimlerini bir JSON dizisine yaz, ardından devam et:

```sh
bash tools/bg.sh start player-next 1250 -- bash tools/play_turn.sh --load tests/artifacts/my-run/save.json --actions tests/artifacts/my-run/actions.json --out tests/artifacts/my-run
bash tools/bg.sh wait player-next 60
```

Araç ortak kilit altında, düşük öncelikle ve süre sınırıyla başsız çalışır. `--lang en` veya `--lang tr` yeni oyunun dilini seçer. Çıktı klasörü proje içinde olmalıdır. Oyuncu yalnız `observation.json` okur; `save.json` araca bırakılır. Devam sırasında kayıt değiştirilirse araç bunu reddeder.

İşlemler sırayla uygulanır. Ret nedenini `results` içinde görürsün; sonraki işlemler `not_applied` ile işaretlenir. Paket seçimi beklerken alışveriş veya dalga başlatma yapılamaz. Dalga çağrılmadıysa yapı evresi beklemez; `wait` zaman geçirir, `scout` keşif ışığı durana veya dalga sonuna kadar ilerler. Dalga başladıysa bir sonraki yapı evresinde durur. `map_won` sonrasında sonraki çağrı yeni haritaya geçer. `castle_lost` bitiştir. `simulation_cap` kaldığı yerden boş işlem dizisiyle sürdürülebilir.

Her işlem `type` alanı taşır. Yuvalar sıfırdan başlar; kule kimliği `towers[].id` alanıdır. Geçerli kimlikler ve hücreler gözlemdeki `actions`, teklifler ve çantalarda bulunur.

| type | Diğer alanlar |
|---|---|
| `buy_rune` | `rune` |
| `buy_tower` | `class` |
| `buy_offer` | `merchant`, `offer` — rün, gövde, pasif veya paket teklifi |
| `open_pack` | yok — alınan paketi tekrar gösterir, yeni seçenek üretmez |
| `pick_pack` | `indices: [seçenek, …]` — boş dizi paketi bırakır |
| `join_merchant` | `merchant` |
| `build` | `armory`, `cell: [x,y]` — gövde yerleştir veya kuleye uygula |
| `sell` | `tower` |
| `socket` | `tower`, `inventory` |
| `unsocket` | `tower` |
| `socket_passive` | `tower`, `slot`, `armory` |
| `unsocket_passive` | `tower`, `slot` |
| `combine` / `combine_passive` | `a`, `b` — ilgili çantadaki iki yuva |
| `craft_base` | `inventory` |
| `graft` | `ability`, `inventory`, `pick` — masanın hedef yeteneği, donör yuvası ve donör yeteneği |
| `craft` / `cancel_craft` | yok |
| `remove_pending` / `ungraft` | `ability`, `index` — hedefteki donör sırası |
| `scout` | `cell: [x,y]` |
| `start_wave` / `early_call` | yok |
| `speed` | `value` — gözlemdeki hızlardan biri |
| `wait` | `seconds` — gözlemdeki sınırlar içinde |

Örnek işlem dosyası:

```json
[
  {"type":"buy_rune","rune":"fire"},
  {"type":"start_wave"}
]
```
