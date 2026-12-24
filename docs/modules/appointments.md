# Modül: Randevu Alma ve Çakışma Koruması (S08)

## 1. Kapsam
Bu modül, hastaların canlı Supabase verileri üzerinden yeni randevu talebi oluşturduğu **Randevu Al** (`BookAppointmentScreen` — S08) ekranını ve hem arayüzde hem veritabanında çalışan randevu çakışma kurallarını kapsar.

## 2. Aşamalı Randevu Alma Akışı
- **Üst Bar ve Başlık:** Sol üstte `ToothLogo` + `DentaPlan`, sağ üstte `Bildirimler` butonu bulunur. Hata ve başarı mesajları `Randevu Al` başlığının hemen altında yeni bir işlem başlatıldığında otomatik kaybolan `AuthAlertBanner` ile gösterilir.
- **Hastane, Bölüm ve Hekim Kartı:**
  - Başlangıçta tüm alanlar boştur; her biri yazarak filtrelenebilen ve listeden seçilebilen açılır kutudur.
  - **Hastane / Klinik** seçilince o kliniğe bağlı **Bölümler**, bölüm seçilince o bölümdeki **Doktorlar** (sade isim listesiyle) yüklenir. Üst seviye bir seçim değiştiğinde alt seçimler otomatik sıfırlanır.
- **Gün ve Saat Seçimi Kartı (Aşamalı Açılım):**
  - Yalnızca Hastane, Bölüm ve Doktor birlikte seçildiğinde görünür (Web'de yan yana 2 kart, Mobilde alt alta).
  - Önümüzdeki 5 klinik gününü gösteren gün butonları bulunur; gün seçildiğinde **09:00 – 17:00** aralığındaki 30 dakikalık saat dilimleri açılır.
  - Uygun bir saat seçildiğinde isteğe bağlı kısa not kutusu, seçilen randevu özet kartı ve **Randevuyu Onayla** butonu görünür.

## 3. Çakışma Korumaları (Arayüz + Veritabanı)
Randevu bütünlüğü hem Flutter tarafında (`BookAppointmentScreen` + `AppointmentRepository`) hem de PostgreSQL tarafında (`supabase/02_triggers_functions.sql`) zorunlu tutulur:
1. **Aynı Gün Aynı Doktor Koruması:** Hasta aynı gün içinde aynı hekimden ikinci bir aktif (`requested` / `confirmed`) randevu alamaz; seçilen günde saatler yerine uyarı gösterilir.
2. **Aynı Gün Aynı Bölüm Koruması:** Hasta aynı gün içinde aynı bölümden (`dentist_profiles.specialty`) ikinci bir aktif randevu alamaz.
3. **Aynı Saat Çakışması Koruması:** Hastanın seçilen gün ve saatte başka bir aktif randevusu varsa (farklı klinik veya hekim olsa bile) o saat üzeri çizili ve seçilemez olur.
4. **Hekim Saat Doluluğu (`get_doctor_booked_slots` RPC + `trg_check_appointment_conflicts` Trigger):** Başka bir hasta tarafından alınmış hekim saatleri kişisel veri paylaşılmadan sorgulanır, arayüzde kilitlenir ve veritabanı trigger'ı ile çift kayıt engellenir.
5. **Canlı Kayıt ve Senkronizasyon:** Onaylanan randevu `requested` durumuyla kaydedilir, `appointmentsProvider` yenilenerek Ana Sayfa ve Sekreter Randevu Onayı ekranı anında güncellenir (sekreter onayladığında hastaya otomatik bildirim düşer).
