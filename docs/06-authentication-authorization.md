# 06 — Kimlik Doğrulama ve Yetkilendirme (DentaPlan)

## 1. Kimlik Doğrulama (Authentication)

**Supabase Auth** üzerinden JWT tabanlı oturum yönetimi kullanılır:
- **Kayıt (`signUp`):** Dışarıdan kayıt ekranı yalnızca `patient` (Hasta) rolü içindir; kurumsal alan adları (`@dr.dentaplan.com`, `@sekreter.dentaplan.com`, `@admin.dentaplan.com`) hasta kaydında reddedilir. Yeni Diş Hekimi ve Sekreter kurumsal hesapları yalnızca **Klinik Müdürü (`admin`)** tarafından yönetim panelinden oluşturulur.
- **Giriş (`signInWithPassword`):** Tüm roller (Hasta, Diş Hekimi, Sekreter, Klinik Müdürü) tek ve sade bir giriş ekranından giriş yapar; ekranda ekstra rol etiketi gösterilmeden giriş sonrasında `users` + `roles` + `role_permissions` sunucudan yüklenerek kullanıcı otomatik olarak rolüne uygun arayüze yönlendirilir. `suspended` (işten ayrılmış/pasif) veya `banned` hesapların oturumu derhal sonlandırılır.
- **Beni Hatırla & Uyarılar:** Kullanıcı dilerse **Beni Hatırla** kutucuğuyla e-posta ve şifre bilgilerini cihazda kodlanmış biçimde (`SharedPreferences`) saklayabilir. Giriş, kayıt ve şifre sıfırlama uyarıları ekran başlığının hemen altında gösterilir ve yeni işlemle otomatik temizlenir.
- **Oturum Takibi:** `auth.onAuthStateChange` Riverpod üzerinden canlı izlenir.
- **Çıkış (`signOut`):** Cihazdaki token ve tüm önbellek temizlenir, kullanıcı `/login` ekranına yönlendirilir.

---

## 2. Çoklu Rol Yetki Matrisi (4 Rol — CRUD Authorization)

| Modül / Kaynak | İşlem | `patient` | `dentist` | `secretary` | `admin` |
|---|---|:---:|:---:|:---:|:---:|
| **Klinikler, Kategoriler, İşlemler** | Read | Evet | Evet | Evet | Evet |
| **Resmi Ücret Tarifesi (`procedures`)** | Create / Update / Delete | Hayır | Hayır | Hayır | **Evet** |
| **Diş Şeması (`tooth_records`)** | Read | Kendi dişleri | Kendi hastaları | Hayır | Hayır |
| **Diş Şeması (`tooth_records`)** | Create / Update | Hayır | **Evet** | Hayır | Hayır |
| **Tedavi Planları & Kalemleri** | Create / Edit / Complete | Hayır | **Evet (Kendi hastaları)** | Hayır | Hayır |
| **Tedavi Planları & Kalemleri** | Read | Kendi planları | Kendi hastaları | Kendi kliniği | Kendi kliniği |
| **Randevular (`appointments`)** | Create (Talep) | **Evet** | **Evet (İleri tarih)** | Hayır | Hayır |
| **Randevu Onaylama / İptal** | Confirm / Cancel | Kendi bekleyen talebi (son 24 saat hariç) | Hayır | **Evet (Kendi kliniği, o gün 17:00'ye kadar)** | Hayır |
| **Randevu Tamamlama** | Complete | Hayır | **Evet (Onaylı bugünkü)** | Hayır | Hayır |
| **Seans Notları (`session_notes`)** | Read | Kendi randevuları | Kendi randevuları | Kendi kliniği | Kendi kliniği |
| **Seans Notları (`session_notes`)** | Create / Update | Hayır | **Evet** | Hayır | Hayır |
| **Ödeme Planları & Taksitler** | Read | Kendi ödemeleri | Kendi hastaları | Kendi kliniği | Kendi kliniği |
| **Ödeme Planı Oluşturma & Tahsilat** | Create Plan / Record Payment | Hayır | Hayır | **Evet (Kendi kliniği)** | Hayır (Raporlar salt okunur) |
| **Bildirimler (`notifications`)** | Read / Mark Read | **Evet (4 otomatik olay)** | Gizli | Gizli | Gizli |
| **Değerlendirmeler (`reviews`)** | Create / Update | **Evet (Tamamlanan randevu)** | Hayır | Hayır | Hayır |
| **Klinik Raporları & Analitik (`analytics`)** | Read | Hayır | Hayır | Hayır | **Evet (Kendi kliniği)** |
| **Personel Ekle / Pasife Al / Sil** | Manage | Hayır | Hayır | Hayır | **Evet (Kendi kliniği)** |
| **Denetim Kayıtları (`audit_logs`)** | Read | Hayır | Hayır | Kendi tahsilat logları | **Kendi kliniği (Son 7 gün)** |

---

## 3. Çift Katmanlı Güvenlik Uygulaması

### Katman 1: Flutter İstemci Koruması (`GoRouter` + `RouteGuardHelper`)
- Giriş yapmamış kullanıcı yalnızca `/splash`, `/login`, `/register` rotalarını görebilir.
- `/explore`, `/profile`, `/notifications`, `/teeth/:patientId` → yalnızca `patient` (Diş Hekimi hastanın diş şemasını kendi `/treatments` ekranındaki `Diş Şeması` sekmesinden düzenler).
- `/appointments`, `/treatments` → `patient` ve `dentist` (rol bazlı farklı ekranlar açılır).
- `/payments` → yalnızca `secretary` (Hasta, Hekim ve Müdür `/home` rotasına yönlendirilir).
- `/admin/users`, `/admin/tariff`, `/clinic/analytics` → yalnızca `admin` (Klinik Müdürü).

### Katman 2: Sunucu Tarafı Güvenlik (PostgreSQL RLS + SECURITY DEFINER RPC)
- **19 tablonun tamamında** `ENABLE ROW LEVEL SECURITY` aktiftir.
- `public.current_user_role()`, `public.current_user_clinic_id()`, `public.has_permission(perm_code)` ve `public.is_active_user()` fonksiyonları her SQL politikasında zorunlu kontrol sağlar; Sekreter ve Klinik Müdürü yalnızca kendi kliniğinin (`clinic_id`) verilerine erişebilir.
- Hasta başka bir hastanın tıbbi geçmişini, diş şemasını, tedavi planını veya ödeme kayıtlarını API üzerinden doğrudan sorgulasa dahi PostgreSQL RLS boş/yetkisiz sonuç döner (`42501`).
- `audit_logs` yalnızca eklenebilir (append-only); admin dahil kimse denetim kaydını güncelleyemez veya silemez.
