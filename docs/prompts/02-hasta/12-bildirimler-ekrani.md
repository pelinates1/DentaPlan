# Prompt 12 – Bildirimler Ekranı ve Otomatik Bildirim Tetikleyicileri

```text
Şimdi Bildirimler ekranını (/notifications) ve ilgili otomatik bildirim akışlarını yapalım.

Üstte ortak üst bar bulunsun. Sayfa başlığında sol tarafta sade geri oku, "Bildirimler" başlığı ve okunmamış bildirim varsa yanında kaç yeni bildirim olduğunu gösteren mavi rozet yer alsın; sağ tarafta ise kompakt, ince çerçeveli "Tümünü Okundu İşaretle" butonu bulunsun. Başlığın altında "Tümü" ve "Okunmamış" filtre sekmeleri yer alsın.

Bildirimler Supabase Realtime üzerinden canlı aksın ve tarih gruplu akış şeklinde "Bugün" ve "Daha Önce" başlıkları altında listelensin. Okunmamış bildirim kartları hafif mavi zeminli, sol kenarında dikey kobalt-buz mavisi ışıklı şeritli ve sağında mavi noktalı görünsün. Her bildirim ilgili kaydın ID'sine (randevu, tedavi planı veya seans notu) bağlı olsun; bildirime dokunulduğunda anında okundu olarak işaretlensin, tedavi ve ödeme bildirimleri doğrudan Tedaviler ekranına yönlendirilsin.

Bildirimler veritabanı tetikleyicileriyle şu dört olayda otomatik olarak oluşturulsun:
- Randevu Sekreter tarafından onaylandığında ("Randevunuz Onaylandı")
- Hastanın tedavi planındaki işlemler tamamen bittiğinde ("Geçmiş Olsun, Tedaviniz Sonlandı")
- Ödeme kaydedilip bakiyeden düştüğünde ("Ödemeniz Alındı")
- Hekim seans sonrası bakım notu eklediğinde ("Yeni Bakım Notu Eklendi")

Her bildirim türü kendine özgü ikon ve renk vurgusuyla gösterilsin; tasarım hem Koyu hem Açık temaya, Web ve Mobil ekranlara uyumlu olsun.
```
