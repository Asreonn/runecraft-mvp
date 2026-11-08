# PNG regresyon fixture'ları

`fixtures.json` kayıpsız PNG baytlarını base64 olarak saklar; böylece yeni binary dosyaları da içeren teslim tek metin unified diff ile taşınır. `test_penpot_pipeline.py` test sırasında bunları `tests/artifacts/penpot_tests/` içindeki geçici fixture klasörüne PNG olarak açar. Üretilen dosyalar test sonunda temizlenir.

`bad_gem.png`, Penpot kaynaklı mevcut `assets/ui/gem15_common.png` dosyasının birebir baytlarıdır; kaynak/hash `provenance.json` içindedir. Oyundaki gem ileride onarılsa da bu fixture değişmez. Diğer PNG'ler yalnız temiz gem, kenara değen, boş, kopuk adacık, opak arka plan, köşe braketi ve iyi/kötü 9-dilim için sentetik test girdileridir; oyun sanatı değildir.
