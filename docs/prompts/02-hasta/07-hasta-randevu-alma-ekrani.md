# Prompt 07 – Hasta Randevu Alma Ekranı

```text
Şimdi Hasta için Randevu Al sekmesindeki ekranı yapalım. Bu ekran doğrudan yeni randevu oluşturmaya odaklı, sade ve Gece & Buz Mavi temasına tam uyumlu olsun; Web'de geniş ekrana ferahça yayılsın, Mobilde de tek sütun olarak rahat kullanılsın.

Üstte yine solda diş logosu ve DentaPlan, sağda sadece Bildirimler ikonu bulunsun. Sayfa başlığı "Randevu Al" olsun; hata veya başarı mesajları da başlığın hemen altında yeni bir işlem yapılınca otomatik kaybolan uyarı şeridi şeklinde çıksın.

İlk kartta "Hastane, Bölüm ve Hekim" başlığı altında üç tane yazarak aranabilen ve listeden seçilebilen açılır kutu olsun: Hastane / Klinik, Bölüm (hekimin uzmanlık alanı) ve Doktor. Başlangıçta hepsi boş gelsin; hastane seçilince o hastanedeki bölümler, bölüm seçilince o bölümdeki doktorlar sadece isimleriyle listelensin.

Üç alan da seçildiğinde yanında (mobilde altında) "Gün ve Saat Seçimi" kartı açılsın. İçinde önümüzdeki 5 klinik gününü gösteren gün butonları bulunsun. Bir gün seçildiğinde 09:00 ile 17:00 arasında 30 dakikalık (son saat 17:00 olacak şekilde) saat butonları açılsın; geçmiş saatler, hekimin dolu saatleri ve hastanın aynı saatteki başka randevuları üzeri çizili ve seçilemez olsun. Bir saat seçildiğinde isteğe bağlı kısa not alanı, seçilen hastane-bölüm-doktor-tarih-saat özet kutusu ve "Randevuyu Onayla" butonu görünsün.

Randevu çakışma korumalarını hem arayüzde hem de Supabase veritabanı tarafında ekleyelim: aynı gün içinde aynı doktora veya aynı bölüme ikinci aktif randevu alınamasın (seçilen günde aktif randevu varsa saatler yerine uyarı çıksın), aynı gün aynı saatte iki farklı randevu alınamasın ve başka bir hastanın aldığı doktor saati tekrar seçilemesin. Onaylanan randevu Supabase'e kaydedilsin, ilgili kliniğin Sekreter onay ekranına ve hekimin takvimine düşsün ve Ana Sayfa verisi anında güncellensin.
```
