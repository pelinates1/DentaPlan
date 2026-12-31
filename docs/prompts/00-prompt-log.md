# 00 — PDD Prompt İzlenebilirlik Günlüğü (DentaPlan)

Bu dosya, **DentaPlan** projesinde PDD (Prompt Driven Development) yaklaşımı gereği her geliştirme aşamasında oluşturulan prompt dokümanlarını klasör bazlı ve sıralı biçimde kayıt altına alır.

> **Yeniden Üretim ve Çalıştırma Sırası:** Uygulama sıfırdan üretilirken önce `docs/01`–`06` temel mimari, güvenlik ve veritabanı dokümanları bağlam olarak verilir, ardından aşağıdaki 5 alt klasördeki promptlar **`P-01`'den `P-22`'ye sırayla** uygulanır. Tüm promptlar birbiriyle çelişkisiz ve adım adım birbirinin üzerine inşa edilecek şekilde düzenlenmiştir.

---

## Prompt Klasör Yapısı (`docs/prompts/`)

```text
docs/prompts/
├── 00-prompt-log.md                       # İzlenebilirlik günlüğü ve çalıştırma sırası
├── 01-altyapi-ve-kimlik/                  # P-01 .. P-05 (Veritabanı, Tema, Giriş, Kayıt)
├── 02-hasta/                              # P-06 .. P-13 (Hasta Ekranları, Bildirimler, Testler)
├── 03-dis-hekimi/                         # P-14 .. P-16 (Diş Hekimi Çalışma Alanı)
├── 04-sekreter/                           # P-17 .. P-18 (Sekreter Randevu Onayı & Ödemeler)
└── 05-klinik-muduru-ve-guvenlik/          # P-19 .. P-22 (Klinik Müdürü & Klinik İzolasyonu)
```

---

## Prompt Kayıt Tablosu

| Prompt ID | Dosya | Kapsam | Durum |
|---|---|---|---|
| **P-01** | `01-altyapi-ve-kimlik/01-database-implementation.md` | 19 Tabloluk PostgreSQL Şeması, Trigger, RPC, RLS ve Seed SQL | Tamamlandı |
| **P-02** | `01-altyapi-ve-kimlik/02-flutter-iskelet-ve-tema.md` | Flutter İskeleti, Gece & Buz Mavi Tema, Diş Logosu ve Splash (S01) | Tamamlandı |
| **P-03** | `01-altyapi-ve-kimlik/03-giris-ve-sifre-sifirlama.md` | Giriş Yap (S02), Şifre Sıfırlama Penceresi ve Başlık Altı Uyarılar | Tamamlandı |
| **P-04** | `01-altyapi-ve-kimlik/04-hasta-kayit-ekrani.md` | Hasta Kayıt Ekranı (S03), Canlı Şifre Kuralları ve Çift Kayıt Kontrolü | Tamamlandı |
| **P-05** | `01-altyapi-ve-kimlik/05-beni-hatirla.md` | Giriş Ekranına Beni Hatırla (E-posta ve Şifre Hatırlama) Özelliği | Tamamlandı |
| **P-06** | `02-hasta/06-hasta-ana-sayfa-ve-alt-bar.md` | Hasta Ana Sayfası (S04), Biletli Bugünkü Randevular, 3 Eşit Kart ve Cam Alt Bar | Tamamlandı |
| **P-07** | `02-hasta/07-hasta-randevu-alma-ekrani.md` | Hasta Randevu Al Ekranı (S06), Aşamalı Seçim, 09:00–17:00 Saatleri ve Çakışma Korumaları (UI + SQL) | Tamamlandı |
| **P-08** | `02-hasta/08-hasta-kesfet-ve-puanlama.md` | Hasta Keşfet Ekranı (S05), Açılır Sıralama, Ziyaret Bazlı Popülerlik ve Muayene Sonrası Yıldız Puanlama | Tamamlandı |
| **P-09** | `02-hasta/09-hasta-tedaviler-ve-dis-semasi.md` | Hasta Tedaviler (S07), Açılır Plan Şeritleri, Peşin/Taksit Özeti ve FDI Diş Şemam (S08) | Tamamlandı |
| **P-10** | `02-hasta/10-hasta-profil-ve-tema-ayari.md` | Hasta Profil Menüsü (S09), Fotoğraf, Tıbbi Özgeçmiş, Randevularım, Kodlu Şifre Sıfırlama ve Üst Bar Tema | Tamamlandı |
| **P-11** | `02-hasta/11-hasta-kalan-toplam-odeme.md` | Hasta Ana Sayfası Kalan Toplam Ödeme Kartı ve Sekreter Ödeme Rota Koruması | Tamamlandı |
| **P-12** | `02-hasta/12-bildirimler-ekrani.md` | Bildirimler Ekranı (S10), Tarih Gruplu Canlı Akış ve 4 Otomatik Tetikleyici | Tamamlandı |
| **P-13** | `02-hasta/13-bildirim-dokumani-ve-testler.md` | Bildirim Modülü Dokümantasyonu ve 20 Adet Unit + Widget Otomatik Test Paketi | Tamamlandı |
| **P-14** | `03-dis-hekimi/14-dis-hekimi-ana-sayfa.md` | Diş Hekimi Ana Sayfası, 3 Sekmeli Alt Bar, Üst Bar Çıkışı ve Seans Tamamlama Senkronu | Tamamlandı |
| **P-15** | `03-dis-hekimi/15-dis-hekimi-randevular-takvimi.md` | Diş Hekimi Takvimli ve Saat Bazlı Randevular (Önceki / Bugün / İleri Tarih, Not ve tr_TR Yerelleştirme) | Tamamlandı |
| **P-16** | `03-dis-hekimi/16-dis-hekimi-tedaviler-ve-dis-semasi.md` | Diş Hekimi 3'ü 1 Arada Tedaviler, Düzenlenebilir FDI Diş Şeması, Resmi Tarife ve Çakışmasız Randevu Verme | Tamamlandı |
| **P-17** | `04-sekreter/17-sekreter-randevu-onayi.md` | Sekreter 2 Sekmeli Alt Bar, Üst Bar Çıkışı, 09:00–17:00 Randevu Saatleri ve 17:00 Kuralı ile Randevu Onayı | Tamamlandı |
| **P-18** | `04-sekreter/18-sekreter-odemeler-vezne.md` | Sekreter Ödemeler, Hasta Bazlı Gruplama, Aylık Yenilenen Tamamlananlar, Peşin/Taksit RPC ve Tahsilat | Tamamlandı |
| **P-19** | `05-klinik-muduru-ve-guvenlik/19-klinik-muduru-raporlar.md` | Klinik Müdürü 3 Sekmeli Alt Bar, Üst Bar Çıkışı, 12 Aylık Gelir Grafiği ve 7 Günlük Denetim Kayıtları | Tamamlandı |
| **P-20** | `05-klinik-muduru-ve-guvenlik/20-klinik-muduru-personel-yonetimi.md` | Klinik Müdürü Personel Yönetimi (Kurumsal Ekleme, 3'lü Aktif/Pasif Geçişi, Rol Kartları ve Silme) | Tamamlandı |
| **P-21** | `05-klinik-muduru-ve-guvenlik/21-klinik-muduru-ucret-tarifesi.md` | Klinik Müdürü Resmi Ücret Tarifesi (Açılır Kategori, Güncelle, Ekle, Sil), Admin RPC'leri ve RBAC Testleri | Tamamlandı |
| **P-22** | `05-klinik-muduru-ve-guvenlik/22-roller-arasi-senkron-ve-klinik-izolasyonu.md` | 1 Saatlik Randevu Katılım Penceresi, Hekim Hasta İzolasyonu & Muayene Ön Koşulu ve Klinik Bazlı Sekreter/Müdür İzolasyonu | Tamamlandı |
