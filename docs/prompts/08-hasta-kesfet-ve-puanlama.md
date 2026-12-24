# Prompt 08 – Hasta Keşfet ve Puanlama Ekranı

```text
Şimdi Hasta için Keşfet ekranını yapalım. Tasarım Gece & Buz Mavi temasına ve diğer sayfalara tam uyumlu olsun; üstte solda diş logosu ve DentaPlan, sağda sadece Bildirimler ikonu yer alsın.

Sayfa başlığı "Keşfet" olsun ve hemen karşısında "Doktorlar" ve "Klinikler" arasında geçiş yapan ikili sekme bulunsun. Başlığın altında arama kutusu ve onun hemen yanında açılır-kapanır bir sıralama menüsü yer alsın; menü açıldığında alttaki kartları aşağı itmeden doğrudan butonun altında havada açılsın. Sıralama seçenekleri "En Yüksek Puan", "En Düşük Puan" ve "En Çok Tercih Edilen" olsun. En Çok Tercih Edilen sıralaması, puan verilmese bile o doktora veya kliniğe gidip randevusunu tamamlayan gerçek hasta ziyaret sayısına göre çalışsın.

Liste kartları yatay şerit şeklinde tasarlansın: sol tarafındaki kobalt-buz mavisi gradyan kutuda ortalama yıldız puanı ve oy sayısı, orta kısımda doktor/klinik bilgileri ve 5 yıldızlı ortalama görünümü, sağ tarafta da puanlama durumu yer alsın.

Puanlama kuralı hem arayüzde hem de Supabase veritabanı tarafında zorunlu olsun: yalnızca ilgili doktor veya klinikte randevusu tamamlanmış (gitmiş) hastalar "Puan Ver" butonunu kullanarak 1 ile 5 arasında yıldız verebilsin; verdikleri puanı sonradan "Puanın: X ★ · Değiştir" butonundan güncelleyebilsinler. Henüz tamamlanmış randevusu olmayan doktor veya kliniklerde puanlama kilitli olarak "Randevu sonrası puanlanır" şeklinde görünsün. Verilen veya güncellenen her yıldızla birlikte hem doktorun hem de kliniğin ortalama puanı ve oy sayısı veritabanında otomatik hesaplansın.
```
