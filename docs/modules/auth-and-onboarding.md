# Modül: Kimlik Doğrulama, Tema ve 4 Rol Koruması (S01–S03)

## 1. Kapsam
Bu modül Flutter uygulamasının çekirdek kurulumunu, **Gece & Buz Mavi** temasını, Supabase oturum yönetimini, **Splash (S01)**, **Giriş & Şifre Sıfırlama (S02)**, **Hasta Kayıt (S03)** ekranlarını ve GoRouter tabanlı rol korumasını (`RouteGuardHelper`) içerir.

## 2. Ekranlar ve İş Kuralları
- **S01 — Açılış Ekranı (`SplashScreen`):** `ToothLogo` ve `DentaPlan` başlığı ile mevcut Supabase oturumunu kontrol eder; aktif oturum varsa `/home`, yoksa `/login` rotasına yönlendirir.
- **S02 — Tekli Giriş Ekranı (`LoginScreen`):**
  - 4 rolün tamamı (`admin`, `secretary`, `dentist`, `patient`) tek ekrandan giriş yapar; uygulama kullanıcının rolünü arka planda `public.users` + `roles` tablosundan otomatik tanır.
  - Pasife alınmış (`suspended`) veya engellenmiş (`banned`) kullanıcıların oturumu kapatılır ve başlık altında Türkçe uyarı gösterilir.
  - Şifre alanında üstü çizili göz ikonu (`visibility_off`) gizli, açık göz ikonu (`visibility`) görünür durumu temsil eder.
  - **Beni Hatırla:** İşaretli girişlerde e-posta ve şifre bilgileri cihazda kodlanarak (`SharedPreferences`) saklanır ve sonraki giriş ekranı açılışında otomatik doldurulur; işaret kaldırıldığında tüm kayıtlı bilgiler temizlenir.
  - **Şifre Sıfırlama Penceresi:** Giriş ekranıyla aynı temada; sağ üstte çarpı (`X`) kapatma butonu, ortada `ToothLogo` + **Şifre Sıfırlama** başlığı, **Kayıtlı E-posta** kutusu, **Bağlantı Gönder** butonu ve başlık altı uyarı kutusu içerir.
- **S03 — Hasta Kayıt Ekranı (`RegisterScreen`):**
  - Giriş ekranıyla birebir aynı görsel düzende tasarlanmıştır.
  - Yalnızca kişisel e-posta adresleriyle kayıt yapılabilir; `@admin.dentaplan.com`, `@dr.dentaplan.com` ve `@sekreter.dentaplan.com` uzantıları istemci doğrulamasında (`Validators.patientRegistrationEmail`) engellenir.
  - Şifre kuralları (`8+ karakter`, `1 büyük harf`, `1 rakam`) yazarken canlı rozetlerle gösterilir.
  - Aynı e-posta adresiyle tekrar kayıt denenmesi hâlinde (hem `AuthException` hem boş `identities` durumunda) başlık altında **"Bu e-posta adresiyle kayıtlı bir hesap zaten var."** uyarısı gösterilir.

## 3. Güvenlik ve Hata Yönetimi
- `ErrorMapper`, Supabase Auth ve PostgreSQL hata kodlarını (`42501`, `23505`, `PGRST116`) anlaşılır Türkçe mesajlara çevirir.
- `AuthAlertBanner`, tüm kimlik doğrulama uyarılarını ekran başlığının hemen altında tutarlı biçimde gösterir.
- `PermissionGate` ve `RouteGuardHelper`, yetkisiz ekran ve işlem erişimlerini istemci tarafında engeller (sunucu tarafı RLS politikalarıyla birlikte çalışır).
