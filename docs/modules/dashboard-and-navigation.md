# Modül: Rol Bazlı Ana Sayfa (S04) ve Alt Navigasyon

## 1. Kapsam
Bu modül, uygulamanın tüm ana sekmelerini barındıran ortak alt navigasyon kabuğunu (`ResponsiveScaffold`) ve canlı Supabase verileriyle beslenen rol bazlı Ana Sayfa (`DashboardScreen` — S04) ekranını içerir.

## 2. Hasta Ana Sayfası Bileşenleri
- **Üst Bar:** Sol üstte `ToothLogo` + `DentaPlan`, sağ üstte Koyu/Açık tema değiştirme ikonu (`DentaAppBar`) ve hasta rolünde canlı okunmamış nokta göstergeli `Bildirimler` butonu (Diş Hekimi, Sekreter ve Klinik Müdürü rollerinde bildirim yerine güvenli çıkış ikonu bulunur).
- **Karşılama:** Tek satırda yan yana `Hoş geldiniz, [Ad Soyad]`.
- **Bugünkü Randevular Bilet Kartı:**
  - Yalnızca o günkü, aktif (`requested`, `confirmed`) ve 1 saatlik katılım penceresini geçmemiş (`!isMissedWindow`) randevuları en erkenden başlayarak listeler; saati 1 saatten fazla geçen veya tamamlanan randevular otomatik olarak listeden çıkar.
  - Sol mavi gradyan blokta randevu saati ve tarihi (`HH:mm` / `d MMMM`), sağ kısımda hekim adı, klinik adı ve durum etiketi (`Onaylandı` yeşil `#22C55E`, `Onay Bekliyor` kırmızı `#EF4444`) yer alır.
  - Birden fazla randevu olduğunda kart içinde kutusuz geçiş okları (ilkinde sağ ok, ortada çift ok, sonda sol ok), dokunmatik kaydırma (`PageView`) ve kart altında yuvarlak sayfa göstergeleri görünür.
- **Eşit Boyutlu 3 Özet Kart:**
  - **Aktif Tedavi:** Dairesel `%` ilerleme halkası (`_ProgressRing`), tamamlanan/toplam adım sayısı ve plan adı.
  - **Kalan Toplam Ödeme:** Başlamış tedavi planlarına açılmış ödeme planlarının kalan toplam tutarını gösteren sade, tıklanmayan özet kart (detaylı ödeme/taksit dökümü Tedaviler ekranında; ödeme tahsilat ekranı `/payments` yalnızca Sekreter için aktiftir).
  - **Diş Şemam:** 32 üzerinden sağlıklı diş sayısı ve planlı/kayıtlı işlem özeti.
- **Son Seans Bakım Notu (Akıllı Görünürlük):** Tamamlanan son randevuda hekimin girdiği işlem sonrası bakım talimatı özet kartların altında bilgi şeridi olarak gösterilir:
  - Hastanın bir sonraki aktif randevusu varsa not **sonraki randevu tamamlanana kadar** (`Sonraki randevuya kadar` etiketiyle) Ana Sayfa'da kalır ve yeni randevu bitince otomatik kalkar.
  - Sonraki randevu yoksa süreli talimat olarak (not içindeki saat/gün/hafta süresi veya varsayılan 7 gün boyunca, kalan süre etiketiyle) görünür ve süresi dolunca Ana Sayfa'dan otomatik kalkar; geçmiş randevu detayında kalıcı olarak saklanır.

## 3. Alt Navigasyon Barı (`ResponsiveScaffold`)
- Hem Web hem Mobil ekranlarda en altta yer alan, üst köşeleri geniş yuvarlatılmış (`26px`) cam görünümlü alt bar kullanılır.
- Alt bar sekme yapısı her rolün görev kapsamına göre özelleştirilir:
  - **Hasta (5 sekme):** `Keşfet • Randevu Al • Ana Sayfa • Tedaviler • Profil` (`Ana Sayfa` tam ortada)
  - **Diş Hekimi (3 sekme):** `Randevular • Ana Sayfa • Tedaviler` (`Ana Sayfa` tam ortada)
  - **Sekreter (2 sekme):** `Randevu Onayı • Ödemeler`
  - **Klinik Müdürü (3 sekme):** `Personel • Raporlar • Ücret Tarifesi` (`Raporlar` tam ortada).
- Aktif sekme ve fareyle üzerine gelinen sekme, üst kenardaki kobalt-buz mavisi ışık çizgisi ve aşağı süzülen mavi spot parıltısı ile vurgulanır.
