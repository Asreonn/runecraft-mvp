> ARCHIVED 2026-12-11: moved from `docs/design/STRUCTURE_DIRECTION.md` in the documentation reorganization. Binding record: `docs/DECISIONS.md`; live map: `docs/README.md`.
# Yapı modelleri — sanat yönergesi (Claude, 9 Aralık 2026)
> Kapsam notu: klasik yapılara ve kale parçalarına uygulanır; run-v3'te dünya yapıları yoktur (DECISIONS, koşu v3 kapsamı).

Kullanıcı: "Bütün yapılar çok kötü duruyor. Ne oldukları, ne anlatmak istedikleri anlaşılmıyor; bağımsız, anlamsız
küpler var, bazı yerler boş. Döngüdeki modellere bir yön ver."

Bu yönerge model döngüsünün (`tools/model_loop.py`) her istemine eklenir: eleştirmen, kodlayıcı ve hakem. Her parçanın
ne olduğu ve ne anlatması gerektiği de aynı dosyada, `INTENT` tablosunda yazılı. Tablodaki metin ve aşağıdaki kurallar
İngilizce olarak istemlere girer.

## Kurallar

1. **Önce amaç.** Her parçanın, ne olduğunu ve ne işe yaradığını tek bakışta söyleyen BÜYÜK bir ana nesnesi var.
   Örnekler: kalenin tepesinde parlayan rün kristali, sunağın ortasındaki oymalı ve parlayan taş masa, kervanın tenteli
   arabası. Ana nesne yüksekliğin en az üçte biri kadardır; kameraya dönük durur, ortada ya da önde.
2. **Silüet türü söyler.** Yuvarlak ya da köşeli, uzun ya da basık, açık ya da kapalı: nesneyi biçim tanıtır, renk
   değil.
3. **Sahipsiz küp yok.** Her blok tanınan bir nesnenin parçasıdır. 1–2 hücrelik tek başına bir küp hiçbir şey
   anlatmaz; ya büyür ve bir nesneye dönüşür ya silinir. Küçük şeyler (sikke, mum, kristal, taş) yalnız grup halinde
   bulunur.
4. **Boş alan yok.** Zeminin tamamı düzenlenir: ana nesneye giden bir yol, onu çevreleyen destek nesneler, kenarda
   birkaç doğal ayrıntı.
5. **Hikâyeyi 2–3 destek nesne anlatır.** Kamp ateşinde kazan, odun ve oturma kütükleri; madende vagon, ray ve sandık
   gibi. Hepsi ana nesneyle ilişkilidir.
6. **Her şey bir yere oturur, bağlıdır.** Havada nesne yok; çan kirişe, tabela direğe, bayrak sopaya bağlı.
7. **Renk disiplini.** En fazla üç ana renk, artı ahşap ve taş. Parlayan vurgu yalnız ana nesnede olur.
8. **Bir saniye testi.** Oyuncu parçayı oyun zoomunda bir saniye görünce adını söyleyebilmeli. Söyleyemiyorsa
   sadeleştir ve büyüt.
9. **Ölçek oyundan gelir.** Referans yalnız görünüşü verir. Kale en büyük yapıdır; ev kalenin üçte biri kadar,
   tezgâh insan boyundadır.
