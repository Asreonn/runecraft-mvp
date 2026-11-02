[REPORT.md hazır](/home/asreonn/uwu/Scripts/games/godot/project-TD/docs/research/sandbox_research/REPORT.md): **329 yeni koşu, 22 kombo, 13 rünün tamamı**. Girdiler, çıktılar ve prototip diff’leri saklandı.

Başlıca öneriler:

- Düşman sayısını artırmadan **6’lı paketler: 5,1 sn aralık, paket içinde 0,18 sn**.
- Soğuğu hasardan **önce** işle; Buz eşiğini **2**, donma sürelerini **1,6/1,7/1,8 sn** yap.
- Her donmuş ölümün zinciri sürdürmesi için **P5 kök ölüm olayı** seçeneğini değerlendir.
- Kovan doğuş aşısını **ilk ısırıkta** uygula; genel HP artışını şimdilik ertele.

P5’li oyuncu kombosu bir koşuda 80 sn’de **19 donmuş ölüm, 57 kırık denemesi, 114 sekme** üretti.

Testlerde **1570/1570 kontrol geçti**; betik, başlangıç kopyasında da bulunan kaynak kapanış hatası nedeniyle 1 dönüyor. Prototipler varsayılan olarak kapalı.