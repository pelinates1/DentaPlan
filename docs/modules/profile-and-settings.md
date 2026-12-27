# Modül: Profil, Tıbbi Özgeçmiş, Randevu Geçmişi ve Tema Geçişi (S09)

## 1. Kapsam
Bu modül, uygulamanın tüm ana ekranlarında ortak olarak kullanılan tema geçişli üst barı (`DentaAppBar`) ve hastanın kişisel bilgilerini, profil fotoğrafını, tıbbi özgeçmişini, randevularını ve kod doğrulamalı şifre güncelleme sürecini yönettiği **Profil** (`ProfileScreen` — S09) ekranını içerir.

## 2. Ortak Üst Bar (`DentaAppBar`) ve Otomatik Uyarılar
- **Üst Bar:** Sol üstte `ToothLogo` + `DentaPlan`, sağ üstte **Ay / Güneş** tema geçiş butonu (Koyu `Gece & Buz Mavi` ↔ Açık tema) ve canlı okunmamış noktalı **Bildirimler** butonu bulunur.
- **Otomatik Kapanan Uyarılar (`AuthAlertBanner`):** Tüm ekranlardaki hata ve başarı uyarıları 4 saniye görünür kalıp otomatik kapanır; yeni bir işlem başlatıldığında da anında temizlenir.
- **Sabit Konum Koruma:** `GoRouter`, `refreshListenable` ile oturum yenilemelerinde yeniden kurulmadığından profil fotoğrafı yükleme/kaldırma, bilgi kaydetme veya şifre değiştirme sonrasında kullanıcı bulunduğu sayfada kalır.

## 3. Profil Menü Yapısı ve Kurallar
- **Kimlik Kartı & Fotoğraf:** Avatar üzerinden cihazdan fotoğraf seçme/değiştirme (`image_picker`, sıkıştırılmış veri URL'si ile `users.avatar_url` kaydı) ve fotoğraf kaldırma desteği bulunur.
- **Kişisel Bilgiler:** Ad Soyad, 11 haneli sayısal doğrulamalı Telefon ve salt okunur E-posta alanları.
- **Tıbbi Özgeçmiş:** Zorunlu olmayan alanlarda `(opsiyonel)` etiketiyle Kan Grubu, Alerjiler, Kronik Hastalıklar ile ayrı ayrı Acil Durum Kişisi Ad Soyad ve 11 haneli doğrulamalı Acil Durum Telefonu.
- **Randevularım (`Yaklaşan` / `Geçmiş`):**
  - `Onaylandı` randevular iptal edilemez.
  - `Onay Bekliyor` randevular yalnızca randevu saatine en az **24 saat** varken onay penceresiyle iptal edilebilir; son 24 saat içinde sol tarafta `Onay Bekliyor` rozeti ve altında `(Son 24 saat — iptal edilemez)` notu görünür.
  - `Geçmiş` sekmesinde yalnızca randevu bilgileri ile `Tamamlandı`, `İptal Edildi`, `Gelmedi` veya 1 saatlik katılım penceresini geçmişse **`Randevu saatiniz geçti`** durumu gösterilir.
- **Kod Doğrulamalı Şifre Sıfırlama:** Supabase Auth `reauthenticate()` akışıyla kayıtlı e-postaya tek kullanımlık 6 haneli doğrulama kodu gönderilir; `updateUser(password, nonce)` ile yeni şifre güncellenir ve eski şifreyle aynı şifre girilmesi durumunda açıklayıcı uyarı gösterilir.
- **Güvenli Çıkış:** Onay penceresiyle oturum kapatılıp `/login` ekranına yönlendirilir.
