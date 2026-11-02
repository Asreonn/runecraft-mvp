# Araştırma prototipleri

Bu kopyada yamalar uygulanmış durumdadır. Bütün yeni davranış bayrakları varsayılan olarak **kapalı**; `repo/data/rune_mechanics_v1.json` başlangıç sayılarındadır. Son öneri yalnız `a_final_*.json` spec'lerinde açılır. Dolayısıyla araştırma sonuçları, üretim oyununa otomatik uygulanmış bir denge yaması değildir.

Temiz başlangıç kopyasına sırasıyla `patch -p1 -d repo < prototypes/AD.diff`:

1. `00_telemetry.diff`: gerçek hasar, eşikler, parça isabeti, alan, gelir, mini çağrı sayaçları; davranış değişmez.
2. `00b_depth_telemetry.diff`: durum uygulamalarının derinliği.
3. `01_cold_before_damage.diff`: P1, `budgets.cold_before_damage:1`; öldürücü soğuk isabetini de say.
4. `02_brittle_window.diff`: P2, `budgets.frozen_death_grace_s:0.65`; ayrı `kill_brittle` sayacı.
5. `03_birth_first_attack.diff`: P3, `budgets.birth_on_first_attack:1`; doğuş aşısı ilk saldırıda bir kere teslim edilir.
6. `04_shared_cold.diff`: P4, `budgets.shared_cold_stacks:1`; denendi, önerilmedi.
7. `00c_push_telemetry.diff`: itiş sırasında kanama var mı ve zorla hareket kanama hasarı; davranış değişmez.

8. `05_root_frozen_death_hook.diff`: P5, `budgets.inherit_root_frozen_death:1`; kökte zaten açık donmuş ölüm hook'unu iç Buz da çağırır. Kaynak derinliği kırık hasarına ayrıca uygulanır. Daha katı ölüm döngüsü için ayrı semantik aday.

`ALL.diff` başlangıç kaynaklarından son araştırma kaynaklarına tek bir birleşik diff'tir; tek tek yamalarla beraber ikinci kez uygulanmaz. `originals/*.txt` ölçüm öncesi kaynakları saklar. `apply_*.py` yamaların nasıl hazırlandığını gösterir; zaten uygulanmış kopyada yeniden çalıştırılmaz.

Davranış deneyleri raporda `m_`, `r_`, `v_`, `a_final_` serilerine bağlıdır. P3 üç tohumda çalıştı; P4 kontrolünde kazanım bulunmadı. P2 alternatif olup son seçilen çözümde kapalıdır. P5 de ayrı adaydır; `bub_*` girdileri açar. Son çözüm P1 + Buz sayılarıdır; uygulama için `experiments/a_final_hp84_s3.json` içindeki `spec` tam listedir.

Her prototip kodundan sonra mevcut `bash repo/tests/run.sh` çalıştırıldı; ayrıca her davranış bayrağı tek tek açıkken ve son çözüm birlikte açıkken test edildi. `experiments/tests_*.log`, `.spec.json` ve sonuç JSON'ları kanıttır. Hiçbir assertion geçsin diye değiştirilmedi. Aktif test araçları spec'i geçici değiştirir; başka deneyle aynı anda çalıştırılmaz.
