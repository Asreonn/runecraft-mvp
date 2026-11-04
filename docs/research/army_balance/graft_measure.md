# Aşı gücü ölçümü

Bu rapor araştırmadır; hiçbir mekanik kararı vermez. Ölçüm Python resolver/sim referansında, öldürme sınırı olmadan yapıldı.

Kaynak spec SHA-256: `75fae0cf08e256642d9616df7330977a085437f5d6c2b1c4c990a6ca84d44860`  
Kayıt SHA-256: `751b207a10de8de838a9e5b14f08fd372aa1bd1e0598471751051b8d0f0fb963`  
Dondurulmuş başlangıç ayarı SHA-256: `9236d9f5bfed7eb86c52918b7ab22d9f48c744132c6bcc23a4064389fc3b51a5`  
Örnekler: `{'picked_171': 171, 'fixture': 16, 'save_legacy': 1, 'save_selected': 1, 'depth_width': 4}`; 8 düşman × 1.000.000 HP, 14 saniye.

## Adaylar

| depth × width | DPS ort. değişim | medyan | en düşük | her düşüş | >%2 düşüş | sıfır DPS baz/aday |
|---|---:|---:|---:|---:|---:|---:|
| 0.8/0.8 | 1.30% | 0.67% | 0.00% | 0 | 0 | 0/0 |
| 0.8/0.85 | 1.38% | 0.67% | 0.00% | 0 | 0 | 0/0 |
| 0.8/0.75 | 1.26% | 0.67% | 0.00% | 0 | 0 | 0/0 |
| 0.85/0.8 | 2.05% | 1.08% | 0.00% | 0 | 0 | 0/0 |
| 0.85/0.85 | 2.14% | 1.08% | 0.00% | 0 | 0 | 0/0 |
| 0.85/0.75 | 2.01% | 1.08% | 0.00% | 0 | 0 | 0/0 |
| 0.9/0.8 | 2.81% | 1.50% | 0.00% | 0 | 0 | 0/0 |
| 0.9/0.85 | 2.89% | 1.50% | 0.00% | 0 | 0 | 0/0 |
| 0.9/0.75 | 2.76% | 1.50% | 0.00% | 0 | 0 | 0/0 |

## Gruplar: önerilen araştırma adayı `0.8/0.75`

| Grup | Geçerli | Hatalı | Sıfır DPS baz/aday | Herhangi düşüş | >%2 düşüş | Ortalama DPS değişimi |
|---|---:|---:|---:|---:|---:|---:|
| picked_171 | 169 | 2 | 0/0 | 0 | 0 | 1.09% |
| fixture | 16 | 0 | 0/0 | 0 | 0 | 0.69% |
| save_legacy | 1 | 0 | 0/0 | 0 | 0 | 10.49% |
| save_selected | 1 | 0 | 0/0 | 0 | 0 | 3.90% |
| depth_width | 4 | 0 | 0/0 | 0 | 0 | 7.48% |

## Kayıt reçetelerinin Mana ölçümü

| Biçim | DPS baz→aday | Sim Mana baz→aday | Derlenmiş Mana katsayıları aynı |
|---|---:|---:|:---:|
| pick kaldırılmış eski biçim | 31.092→34.353 | 23.522→23.728 | evet |
| kayıttaki seçili biçim | 21.654→22.498 | 23.522→23.728 | evet |

## Monotonluk: önerilen araştırma adayı `0.8/0.75`

Test tarifleri aynı mekanik regresyon testindeki 11 tabandır; `403` ekleme tarandı, >%2 düşüş `0`, en kötü düşüş `0.000%`.

171 picked parity tarifinden `169` geçerli tarifte aynı slota bir G1 Mana kardeşi eklendi; >%2 düşüş `0`, en kötü düşüş `0.000%`.

**Öneri gerekçesi (karar değil):** derinlik katsayısını 0.72'den 0.80'e çıkarırken kardeş genişliğini 0.75'te tutar. Böylece derin tarifleri rahatlatır, kardeş katkılarını genel olarak büyütmez. Bu adayın taşıyıcıları: `dot_tick` 0.35→0.45, `status_apply` 0.50→0.60, `field` 0.20→0.30; alan etki katsayısı 0.60 kaldı. Tam DPS kayıtları JSON dosyasındadır.

Siphon ve mark yüzdesinin derinlik katsayısı 0.72 tutuldu. Kaydedilmiş eski ve seçili tariflerde derlenmiş `siphon` / `mark_pct` değerleri adaylar arasında birebir aynı; gerçek simülasyon Mana toplamları DPS artışı nedeniyle değişebilir. Bu çalışma `area_secondary_damage=1.0` ile izole edildi; daha sonra dalga bazlı seçilecek ikincil alan çarpanı dahil değildir.

## Sınırlar

Bu, sabit tek kuleli no-kill referans ölçümüdür; dalga, düşman zırhı, kule satın alma akışı, etkileşimli ekonomi ve Godot runtime doğrulaması değildir. Kaydedilmiş AM4 kule tarifi ham biçimde ve `pick` alanları kaldırılmış eski-kayıt biçiminde ayrı ölçüldü; seçili biçim hiçbir zaman kayıt dosyasına yazılmadı.
