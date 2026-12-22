# Prompt 01 – Supabase Veritabanı ve Güvenlik Kuralları

```text
Şimdi Supabase tarafındaki veritabanını kuralım. docs/04-database-design.md ve docs/06-authentication-authorization.md dosyalarına göre supabase klasörünün altına 4 tane SQL dosyası (tablo şeması, trigger ve fonksiyonlar, RLS güvenlik kuralları, başlangıç verileri) bir de hangisinin hangi sırayla çalıştırılacağını gösteren README ekle.

Tablo dosyasında 19 tablo olsun: roller, yetkiler, rol-yetki eşleşmesi, klinikler, kullanıcılar, doktor ve hasta profilleri, tedavi kategorileri, işlemler, diş şeması kayıtları, tedavi planları, işlem adımları, randevular, seans notları, ödeme planları, taksitler, bildirimler, değerlendirmeler ve işlem logları. Mesajlaşma olmayacağı için mesaj tablosu koyma. Diş numaralarında sadece geçerli FDI numaraları (11-18, 21-28, 31-38, 41-48) kabul edilsin, hasta kendi kendine randevu ya da değerlendirme giremesin, bildirimler de anlık gelsin.

Trigger ve fonksiyon kısmında dışarıdan kayıt olan herkes otomatik hasta olsun, Klinik Müdürü dışında kimse kendi rolünü, durumunu ya da kliniğini değiştiremesin. Tedavi planına işlem eklendikçe toplam tutar kendiliğinden güncellensin, hasta planı onaylayınca taksitli ödeme planı oluşsun. Doktor bir işlemi bitirdiğinde diş şeması güncellensin, tüm adımlar bitince de plan tamamlansın. Hasta ödeme yaptığında taksiti sadece Sekreter ya da Klinik Müdürü düşebilsin ve bu işlem loglansın. İşten ayrılan doktor pasife alınınca artık hasta kabul edemesin. Doktor değerlendirmeleri geldikçe ortalama puanı otomatik güncellensin, bir de klinik istatistiklerini çeken fonksiyon olsun.

Güvenlik kısmında 19 tablonun hepsinde RLS açık olsun, sadece ekrandan buton gizleyerek bırakmayalım. Hasta sadece kendi tıbbi geçmişini, diş şemasını, tedavi planını, randevularını ve ödemelerini görebilsin. Doktor tıbbi işlemleri yapsın ama ödeme düşemesin, sekreter de randevu ve ödemeleri yönetsin ama diş şemasına ya da tedavi planına dokunamasın. İşlem loglarını kimse değiştiremesin ya da silemesin. Başlangıç verilerine de 4 rolü (Klinik Müdürü, Sekreter, Diş Hekimi, Hasta), yetkileri, 2 kliniği, 6 kategoriyi ve 18 diş işlemini ekle.
```
