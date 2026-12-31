# Prompt 21 – Klinik Müdürü Resmi Ücret Tarifesi Ekranı

```text
Şimdi Klinik Müdürü için resmi Ücret Tarifesi ekranını (/admin/tariff) yapalım.

Sayfanın üstünde "Ücret Tarifesi" başlığı ve sağında "Yeni İşlem Ekle" butonu bulunsun. Altında tüm tedavi kategorilerini aşağı doğru açılır listede sunan kategori seçici (varsayılan Tüm Kategoriler) ile işlem adı veya koduna göre filtreleyen arama kutusu yer alsın.

Listede her işlem kodu, adı, kategorisi, tahmini süresi ve güncel resmi ücretiyle gösterilsin. Her satırda "Güncelle" ve onay pencereli "Sil" butonları bulunsun. Müdür bir işlemin ücretini güncellediğinde veya yeni işlem eklediğinde değişiklikler veritabanına kaydedilsin, doktorların yeni tedavi planlarında güncel resmi ücretler otomatik olarak kullanılsın ve yapılan tüm tarife değişiklikleri Son Denetim Kayıtları'na işlensin. Ayrıca Diş Hekimi, Sekreter ve Klinik Müdürü rollerinin rota korumaları da otomatik RBAC testlerine eklensin.
```
