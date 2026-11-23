# RuneCraft oyuncu turları

Proje kökünden kalıcı oturum başlat:

```sh
bash tools/bg.sh start player 1250 -- bash tools/play_turn.sh --serve --seed 3 --out tests/artifacts/my-run
```

`tests/artifacts/bg/player.log` içinde `PLAY_SERVER_READY` göründüğünde `tests/artifacts/my-run/observation.json` hazırdır. Oyuncu yalnız bu gözlemi okur; `keywords` oyundaki Alt sözlüğüdür. Seçimlerini bir JSON dizisine yaz ve gönder:

```sh
bash tools/play_turn.sh --send tests/artifacts/my-run tests/artifacts/my-run/actions.json
```

İstemci sonucu bekler ve dalga, kale sağlığı, mana, taş, öldürme, kaçak ve reddedilen işlem sayısını tek satırda yazar. Oyun aynı süreçte kaldığı için turlar arasında geçmiş tekrar oynatılmaz. Ortak Godot kilidi beklerken serbesttir; araç başsız ve düşük öncelikle çalışır.

Dosya istemcisi artan sırayla `inbox/actions_1.json`, `actions_2.json`, … dosyalarını atomik yeniden adlandırmayla bırakır; `outbox/done_1`, … çıktıların hazır olduğunu bildirir. `--send` bunu kendisi yapar. `--timeout SANİYE` bekleme sınırını kısaltır. Süre dolarsa istek kutuda kalır; tekrar göndermeden önce ilgili `done` dosyasını kontrol et.

Durdurmak için:

```sh
touch tests/artifacts/my-run/stop
bash tools/bg.sh wait player 60
```

Her turda gerçek kayıt ve günlük yazılır. Çökme sonrası aynı `--serve --out` komutu kaydı bir kez tekrar oynatıp devam eder. Temiz durdurmadan sonra önce `stop` dosyasını kaldır. Sert süreç ömrü 1200 saniyedir; dolduğunda aynı dizinden sürdürülebilir. `--load DOSYA` başka kayıttan başlatır. Kayıt dosyalarını araca bırak; değiştirilen kayıt reddedilir. Çıktılar proje içinde olmalıdır. Yeni oyunda `--lang en` veya `--lang tr` dili seçer.

Eski tek turluk kullanım da sürer:

```sh
bash tools/bg.sh start player-new 1250 -- bash tools/play_turn.sh --new --seed 3 --out tests/artifacts/one-shot
bash tools/bg.sh wait player-new 60
bash tools/bg.sh start player-next 1250 -- bash tools/play_turn.sh --load tests/artifacts/one-shot/save.json --actions tests/artifacts/my-run/actions.json --out tests/artifacts/one-shot
bash tools/bg.sh wait player-next 60
```

İşlemler sırayla uygulanır. Ret nedenini `results` içinde görürsün; sonraki işlemler `not_applied` ile işaretlenir. Paket seçimi beklerken alışveriş veya dalga başlatma yapılamaz. Dalga çağrılmadıysa yapı evresi beklemez; `wait` zaman geçirir, `scout` keşif ışığı durana veya dalga sonuna kadar ilerler. Dalga başladıysa bir sonraki yapı evresinde durur. `map_won` sonrasında sonraki çağrı yeni haritaya geçer. `castle_lost` bitiştir. `simulation_cap` kaldığı yerden boş işlem dizisiyle sürdürülebilir.

Her işlem `type` alanı taşır. Yuvalar sıfırdan başlar; kule kimliği `towers[].id` alanıdır. Geçerli kimlikler ve hücreler gözlemdeki `actions`, teklifler ve çantalarda bulunur.

| type | Diğer alanlar |
|---|---|
| `buy_rune` | `rune` |
| `buy_tower` | `body` (ve isteğe bağlı `grade`, varsayılan G1) — açık gövdeyi `game.buy_body` ile satın alır |
| `buy_offer` | `merchant`, `offer` — rün, gövde veya paket teklifi |
| `open_pack` | yok — alınan paketi tekrar gösterir, yeni seçenek üretmez |
| `pick_pack` | `indices: [seçenek, …]` — boş dizi paketi bırakır |
| `join_merchant` | `merchant` |
| `build` | `armory`, `cell: [x,y]` — gövde yerleştir veya kuleye uygula |
| `sell` | `tower` |
| `socket` | `tower`, `inventory` |
| `unsocket` | `tower` |
| `combine` / `combine_body` | `a`, `b` — ilgili çantadaki iki yuva (`combine_passive` eski betikler için `combine_body`'nin takma adıdır) |
| `craft_base` | `inventory` |
| `graft` | `ability`, `inventory`, `pick` — masanın hedef yeteneği, donör yuvası ve donör yeteneği |
| `craft` / `cancel_craft` | yok |
| `remove_pending` / `ungraft` | `ability`, `index` — hedefteki donör sırası |
| `scout` | `cell: [x,y]` |
| `start_wave` / `early_call` | yok |
| `speed` | `value` — gözlemdeki hızlardan biri |
| `wait` | `seconds` — gözlemdeki sınırlar içinde |

> VN3-2b: pasif sistemi kaldırıldı; `socket_passive` / `unsocket_passive` eylemleri ve pasif teklifleri yoktur.
> Eski kayıtlardaki pasifler yükleme sırasında Mana Taşı iadesine çevrilir.

Örnek işlem dosyası:

```json
[
  {"type":"buy_rune","rune":"fire"},
  {"type":"start_wave"}
]
```
