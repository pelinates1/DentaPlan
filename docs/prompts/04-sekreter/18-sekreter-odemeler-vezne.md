# Prompt 18 – Sekreter Ödemeler ve Hasta Bazlı Tahsilat Ekranı

```text
Şimdi Sekreter rolü için Ödemeler ekranını (/payments) yapalım.

Üstte doğrudan filtre görevi gören iki tıklanabilir özet kartı bulunsun: solda "Ödeme Bekleyenler" (kendi kliniğindeki başlamış tüm tedavilerin toplam kalan tutarı — ödeme planı açılmış olanların kalan tutarı ile henüz ödeme planı açılmamış başlamış planların toplam tutarı), sağda içinde bulunulan aya göre otomatik yenilenen "Tamamlananlar" (örneğin "Tamamlananlar (Aralık)" şeklinde o ay tamamlanan ödemelerin toplam tutarı). Altında hasta veya tedavi arama kutusu yer alsın.

Doktor tarafından en az 1 işlem adımı tamamlanmış tedaviler otomatik olarak bu ekrana düşsün ve aynı hastanın birden fazla tedavisi tek bir hasta kartı altında gruplanarak varsayılan olarak kapalı şekilde listelensin. Hasta kartına tıklandığında o hastanın her tedavi planı ayrı ayrı açılsın. Henüz ödeme planı açılmamış tedavilerde "Ödeme planı oluşturulmadı" etiketi ve "Ödeme Planı Oluştur" butonu bulunsun; sekreter açılan pencereden planın toplam tutarı üzerinden Peşin veya 2, 3, 4, 6 eşit taksit (30 gün vadeli) seçerek ödeme planını oluştursun. Ödeme planı olan tedavilerde her peşin veya taksit satırında "Tahsil Et" butonuyla Nakit, Kredi / Banka Kartı veya Havale / EFT seçilerek tahsilat alınabilsin; tahsilat yapıldığında hastanın Tedaviler ekranı ve Ana Sayfa'daki Kalan Toplam Ödeme tutarı anında güncellensin ve hastaya otomatik ödeme bildirimi gitsin.
```
