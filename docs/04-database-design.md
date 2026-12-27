# 04 — Veritabanı Tasarımı (Database Design — 19 İlişkisel Tablo)

## 1. Genel Bakış

**DentaPlan** veritabanı Supabase üzerinde çalışan PostgreSQL 15+ ilişkisel veritabanında **19 adet birbiriyle ilişkili tablo** olarak tasarlanmıştır. Tüm tablolarda UUID birincil anahtar, yabancı anahtar kısıtları (`FOREIGN KEY`), veri bütünlüğü kısıtları (`CHECK`, `UNIQUE`), indeksler ve satır düzeyinde güvenlik (`RLS`) yer alır.

### 19 Tabloluk Envanter

| # | Tablo Adı | Modül | Amaç |
|---|---|---|---|
| 1 | `roles` | Yetkilendirme | 4 sistem rolü (`admin`, `secretary`, `dentist`, `patient`) |
| 2 | `permissions` | Yetkilendirme | İşlem bazlı yetki kodları (`treatment:create`, `payment:record` vb.) |
| 3 | `role_permissions` | Yetkilendirme | Rol–yetki çoktan-çoğa (N:M) eşleşme tablosu |
| 4 | `users` | Kullanıcı | `auth.users` ile 1:1 bağlı profil, rol, telefon, hesap durumu |
| 5 | `clinics` | Klinik | Diş kliniği şubeleri, adres, şehir, telefon, çalışma saatleri |
| 6 | `dentist_profiles` | Hekim | Diş hekimi uzmanlığı, sicil no, deneyim, bağlı klinik, ortalama puan |
| 7 | `patient_profiles` | Hasta | Alerjiler, kronik hastalıklar, kan grubu, acil durum kişisi, doğum tarihi |
| 8 | `treatment_categories` | Katalog | Tedavi dalları (Endodonti, İmplantoloji, Ortodonti, Estetik, Restoratif, Muayene) |
| 9 | `procedures` | Katalog | Standart diş işlemleri, tahmini süre ve referans ücret kataloğu |
| 10 | `tooth_records` | Odontogram | Hasta bazlı FDI 11–48 diş durum kayıtları (`healthy`, `caries`, `filling`, `root_canal`, `crown`, `implant`, `missing`, `planned`) |
| 11 | `treatment_plans` | Tedavi | Çok aşamalı hasta tedavi planı, toplam tutar, durum ve ilerleme |
| 12 | `treatment_items` | Tedavi | Plan içindeki her bir diş/işlem adımı, seans sırası, fiyat ve tamamlanma durumu |
| 13 | `appointments` | Randevu | Hasta–hekim randevuları, tarih/saat, süre, bağlı tedavi kalemi ve durum |
| 14 | `session_notes` | Seans | Seans klinik notları, reçete özeti ve işlem sonrası bakım talimatları |
| 15 | `payment_plans` | Ödeme | Tedavi planına bağlı toplam tutar, ödenen tutar ve taksit sayısı |
| 16 | `payment_installments` | Ödeme | Vade bazlı taksit kalemleri, ödeme yöntemi ve tahsilat durumu |
| 17 | `notifications` | Bildirim | Randevu, tedavi planı, bakım notu, ödeme ve sistem bildirimleri (Realtime) |
| 18 | `reviews` | Değerlendirme | Tamamlanan randevular sonrası 1–5 yıldız hekim puanlama ve yorumları |
| 19 | `audit_logs` | Denetim | Personel kaydı, rol değişikliği, tedavi onayı, tahsilat ve kritik işlem denetim izleri |

---

## 2. Varlık İlişki Diyagramı (ER Diagram)

```mermaid
erDiagram
    roles ||--o{ role_permissions : "yetkiye sahiptir"
    permissions ||--o{ role_permissions : "role atanır"
    roles ||--o{ users : "rolünü belirler"

    clinics ||--o{ dentist_profiles : "hekim çalıştırır"
    users ||--o| dentist_profiles : "hekim profili"
    users ||--o| patient_profiles : "hasta tıbbi profili"

    treatment_categories ||--o{ procedures : "işlemleri gruplar"
    users ||--o{ tooth_records : "diş şemasına sahiptir"

    users ||--o{ treatment_plans : "hasta planları"
    users ||--o{ treatment_plans : "hekim planları"
    clinics ||--o{ treatment_plans : "klinikte uygulanır"
    treatment_plans ||--o{ treatment_items : "işlem kalemi içerir"
    procedures ||--o{ treatment_items : "işlem tanımı"

    users ||--o{ appointments : "randevu alır"
    users ||--o{ appointments : "muayene eder"
    clinics ||--o{ appointments : "randevu şubesi"
    treatment_items ||--o{ appointments : "seansını uygular"
    appointments ||--o{ session_notes : "seans notu içerir"

    treatment_plans ||--o| payment_plans : "ödeme planı açar"
    payment_plans ||--o{ payment_installments : "taksitlere bölünür"

    users ||--o{ notifications : "bildirim alır"
    appointments ||--o| reviews : "değerlendirilir"
    users ||--o{ audit_logs : "denetim kaydı üretir"
```

---

## 3. Tablo Alan Özeti ve Veri Bütünlüğü Kuralları

- **`roles(id, code UNIQUE, name, description, priority, created_at)`**
- **`permissions(id, code UNIQUE, module, description)`**
- **`role_permissions(role_id FK, permission_id FK, assigned_at)`** — PK `(role_id, permission_id)`
- **`users(id PK FK auth.users, email UNIQUE, full_name, phone, avatar_url, role_id FK, clinic_id FK nullable, status CHECK(active/suspended/banned), created_at, updated_at)`**
- **`clinics(id, name, city, district, address, phone, working_hours, rating_avg, rating_count, is_active, created_at)`**
- **`dentist_profiles(user_id PK FK users, clinic_id FK clinics, specialty, license_number UNIQUE, bio, experience_years, rating_avg, rating_count, working_days, is_accepting_patients, updated_at)`**
- **`patient_profiles(user_id PK FK users, birth_date, blood_type, allergies, chronic_conditions, emergency_contact_name, emergency_contact_phone, notes, updated_at)`**
- **`treatment_categories(id, name UNIQUE, slug UNIQUE, icon_name, color_hex, is_active, created_at)`**
- **`procedures(id, category_id FK, code UNIQUE, name, description, default_price NUMERIC(10,2), estimated_minutes INT, is_active, created_at)`**
- **`tooth_records(id, patient_id FK users, tooth_number INT CHECK(11..18, 21..28, 31..38, 41..48), status CHECK(healthy/caries/filling/root_canal/crown/implant/missing/planned), notes, updated_by FK users, updated_at)`** — `UNIQUE(patient_id, tooth_number)`
- **`treatment_plans(id, patient_id FK, dentist_id FK, clinic_id FK, title, summary, status CHECK(draft/proposed/approved/in_progress/completed/cancelled), total_cost NUMERIC(10,2), completed_items_count INT, total_items_count INT, approved_at, created_at, updated_at)`**
- **`treatment_items(id, plan_id FK, procedure_id FK, tooth_number INT nullable, step_order INT, unit_price NUMERIC(10,2), status CHECK(pending/in_progress/completed/skipped), dentist_note, completed_at, created_at)`**
- **`appointments(id, patient_id FK, dentist_id FK, clinic_id FK, treatment_plan_id FK nullable, treatment_item_id FK nullable, scheduled_at TIMESTAMPTZ, duration_minutes INT, reason, status CHECK(requested/confirmed/completed/cancelled/no_show), cancellation_reason, created_at, updated_at)`**
- **`session_notes(id, appointment_id FK, dentist_id FK, clinical_summary, prescription_note, post_care_instructions, next_visit_recommendation, created_at)`**
- **`payment_plans(id, treatment_plan_id UNIQUE FK, patient_id FK, clinic_id FK, total_amount NUMERIC(10,2), paid_amount NUMERIC(10,2), installment_count INT, status CHECK(active/completed/overdue/cancelled), created_at, updated_at)`**
- **`payment_installments(id, payment_plan_id FK, installment_number INT, due_date DATE, amount NUMERIC(10,2), paid_amount NUMERIC(10,2), payment_method CHECK(cash/card/bank_transfer/online), status CHECK(pending/paid/overdue), paid_at, recorded_by FK users, created_at)`**
- **`notifications(id, user_id FK, type, title, body, related_entity_id, is_read, created_at)`**
- **`reviews(id, appointment_id UNIQUE FK, patient_id FK, dentist_id FK, clinic_id FK nullable, rating INT CHECK(1..5), clinic_rating INT CHECK(1..5), comment, created_at)`**
- **`audit_logs(id, actor_id FK, action, entity_type, entity_id, metadata JSONB, created_at)`**

---

## 4. Otomatik Trigger ve Atomik RPC Fonksiyonları

1. **`handle_new_auth_user` (Trigger):** Yeni kayıt olan her kullanıcıya otomatik `patient` rolü ve boş `patient_profiles` kaydı oluşturur (istemciden ayrıcalıklı rol enjeksiyonunu engeller).
2. **`prevent_privilege_escalation` (Trigger):** Admin olmayan kullanıcıların `users.role_id` veya `users.status` alanlarını doğrudan değiştirmesini engeller.
3. **`sync_treatment_plan_totals` (Trigger):** `treatment_items` ekleme/güncelleme/silme işlemlerinde `treatment_plans.total_cost`, `total_items_count` ve `completed_items_count` alanlarını otomatik senkronize eder.
4. **`update_dentist_rating_stats` (Trigger):** Yeni puanlama veya puan güncellemesinde hem `dentist_profiles` hem de `clinics` tablolarındaki `rating_avg` ve `rating_count` değerlerini otomatik günceller.
5. **`create_payment_plan_for_treatment(p_treatment_plan_id UUID, p_installment_count INT) -> UUID` (RPC):** Sekreter, kendi kliniğinde en az 1 adımı tamamlanmış (`completed`) tedavi planı için `total_cost` üzerinden **Peşin (`1`) veya `2, 3, 4, 6` eşit taksit** planı oluşturur; vade tarihleri 30'ar gün arayla atanır, kuruş farkı 1. taksite eklenir ve `audit_logs` kaydı yazılır.
6. **`complete_treatment_item(p_item_id UUID, p_tooth_status TEXT) -> VOID` (RPC):** Hekim işlem kalemini `completed` yapar, diş numarası varsa bağlı dişin odontogram kaydını günceller, tüm kalemler bittiyse planı `completed` yapar ve hastaya bildirim gönderir.
7. **`record_installment_payment(p_installment_id UUID, p_method TEXT) -> VOID` (RPC):** Sekreter kendi kliniğindeki taksiti (`cash`, `card`, `bank_transfer`) tahsil ederek hastanın borcundan düşer; `payment_plans.paid_amount` ve `status` atomik güncellenir, `audit_logs` ve hastaya `"Ödemeniz Alındı"` bildirimi oluşur (Klinik Müdürü genel tahsilat ve alacak durumunu Raporlar'dan izler).
8. **`get_clinic_analytics() -> JSONB` (RPC):** Çağrıyı yapan yöneticinin `current_user_clinic_id()` değerine göre yalnızca kendi kliniğinin randevu, hasta, hekim, gelir, alacak ve `category_breakdown` verilerini döndürür.
9. **`get_doctor_booked_slots(p_dentist_id UUID, p_day_start TIMESTAMPTZ, p_day_end TIMESTAMPTZ) -> TABLE(scheduled_at)` (RPC):** Seçilen hekimin o günkü dolu saatlerini hasta kişisel verisi paylaşmadan güvenli biçimde döndürür.
10. **`trg_check_appointment_conflicts` (Trigger):** Aynı doktorun aynı saatine çift kayıt, hastanın aynı saatte çakışan randevu alması ve hastanın aynı gün içinde aynı doktora veya aynı bölüme (`dentist_profiles.specialty`) ikinci aktif randevu oluşturmasını veritabanı düzeyinde engeller.
11. **`upsert_star_rating(p_target_type TEXT, p_target_id UUID, p_stars INT) -> VOID` (RPC):** Yalnızca ilgili doktor veya klinikte `completed` randevusu bulunan hastanın en güncel tamamlanmış randevusu üzerinden `reviews` kaydını oluşturup/güncelleyerek 1–5 yıldız vermesini sağlar; trigger ortalama puanları günceller.
12. **`get_popularity_counts() -> JSONB` (RPC):** Hasta gizliliğini koruyarak her doktor (`doctor_visits`) ve klinik (`clinic_visits`) için tamamlanan toplam ziyaret sayılarını döndürür (**En Çok Tercih Edilen** sıralaması).
13. **`trg_notify_appointment_confirmed` / `trg_notify_treatment_plan_completed` / `trg_notify_care_note_added` (Trigger):** Randevu onayı, tedavi planı tamamlanması ve bakım notu eklenmesinde hastaya otomatik canlı bildirim oluşturur (`notifications` tablosu `supabase_realtime` yayınına dahildir).
14. **`admin_create_staff_account(p_full_name, p_email, p_password, p_role_code, p_clinic_id, p_specialty, p_experience) -> UUID` (RPC):** `SECURITY DEFINER` + `pgcrypto` kullanarak yöneticinin mevcut oturumu kapanmadan doğrudan `auth.users` + `auth.identities` + `public.users` + (hekimse) `dentist_profiles` kayıtlarını yöneticinin kendi kliniğine atomik olarak oluşturur.
15. **`admin_update_user_status(target_user_id, new_status, reason)` / `admin_delete_staff(target_user_id)` (RPC):** Yalnızca kendi kliniğindeki Diş Hekimi ve Sekreter hesaplarını pasife alır/aktif eder (hekimde `is_accepting_patients` güncellenir) veya geçmiş hasta kaydı bulunmayan hesapları kalıcı siler.
16. **`admin_update_procedure_price(p_procedure_id, p_new_price)` / `admin_create_procedure(p_category_id, p_name, p_price, p_minutes)` / `admin_delete_procedure(p_procedure_id)` (RPC):** Kurum genelinde ortak kullanılan resmi ücret tarifesini (`procedures`) günceller, yeni işlem ekler veya kullanımdaysa pasife alıp değilse siler; tüm işlemler `audit_logs` tablosuna işlenir.

---

## 5. Uygulama & Güvenlik Kontrat Detayları
- **Klinik İzolasyonu:** `users.clinic_id` üzerinden `public.current_user_clinic_id()` fonksiyonu kullanılır. Sekreter ve Klinik Müdürü yalnızca kendi kliniğinin `appointments`, `treatment_plans`, `treatment_items`, `session_notes`, `payment_plans`, `payment_installments` kayıtlarını görür; `audit_logs` klinik filtresi `actor_id -> users.clinic_id` ilişkisi üzerinden uygulanır. `procedures` tablosu kurum geneli resmi standart tarifedir.
- **Seans & Hazırlık Notları:** İleri tarihli randevu hazırlık notu `session_notes.clinical_summary`, işlem sonrası bakım talimatı `session_notes.post_care_instructions` kolonunda tutulur.
- **1 Saatlik Katılım Penceresi:** `Appointment.isMissedWindow` (`now > scheduled_at + 1 saat` ve durum `requested`/`confirmed`) istemci katmanında hesaplanır; veritabanı geçmiş kaydını bozmadan tüm rollerde tutarlı durum etiketi üretir.
- **Finansal Hesap Standardı:** Hasta Ana Sayfası **Kalan Toplam Ödeme** = başlamış planlara açılmış `payment_plans` kalan toplamı; Sekreter **Ödeme Bekleyenler** & Müdür **Bekleyen Alacak** = kendi kliniğindeki başlamış `payment_plans` kalan toplamı + henüz ödeme planı açılmamış başlamış `treatment_plans.total_cost` toplamı.
- **Supabase Kurulum Notları:** `notifications` tablosu Realtime yayınına (`supabase_realtime`) eklenir; Profil → Şifre Sıfırlama 6 haneli kod akışı için Supabase Auth **Reauthentication** e-posta şablonunda `{{ .Token }}` kullanılır.
