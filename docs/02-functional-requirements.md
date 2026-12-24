# 02 — Fonksiyonel ve Fonksiyonel Olmayan Gereksinimler (DentaPlan)

## 1. Fonksiyonel Gereksinimler

### FR-01: Kimlik Doğrulama ve Oturum Yönetimi
- **FR-01.1:** Yeni hastalar kendi kişisel e-postalarıyla (`gmail.com`, `outlook.com` vb.) sisteme `patient` (Hasta) rolünde kayıt olabilir. Kurumsal uzantılar (`@dr.dentaplan.com`, `@sekreter.dentaplan.com`, `@admin.dentaplan.com`) dışarıdan hasta kaydına kapalıdır.
- **FR-01.2:** Yeni diş hekimi veya sekreter geldiğinde yalnızca **Klinik Müdürü (`admin`)** yönetim panelinden kurumsal e-posta (`ad.soyad@dr.dentaplan.com` veya `ad.soyad@sekreter.dentaplan.com`) ve ilk şifre ile personel hesabını oluşturup çalışana iletir; işten ayrılan personeli tek tıkla `suspended` (pasif) durumuna alarak girişini ve randevu görünürlüğünü kapatır.
- **FR-01.3:** Tüm roller tek bir sade **Giriş Yap** ekranından giriş yapar; uygulama giriş yapıldığında kullanıcının rolünü arka planda veritabanı + RLS üzerinden otomatik tanıyıp ilgili rolün arayüzünü açar. `suspended` veya `banned` hesapların girişi engellenir.
- **FR-01.4:** Kullanıcı giriş ekranında **Beni Hatırla** seçeneğiyle e-posta ve şifre bilgilerini cihazda saklayabilir, şifre sıfırlama bağlantısı isteyebilir ve güvenli çıkış yapabilir; doğrulama/hata uyarıları doğrudan ekran başlığının hemen altında gösterilir.

### FR-02: Klinik, Diş Hekimi ve İşlem Kataloğu
- **FR-02.1:** Tüm roller **Keşfet** ekranında aktif diş hekimlerini ve klinikleri arayabilir; **En Yüksek Puan**, **En Düşük Puan** ve gerçek tamamlanan hasta ziyaret sayısına göre **En Çok Tercih Edilen** seçenekleriyle sıralayabilir.
- **FR-02.2:** Hekim detay ekranında uzmanlık, deneyim yılı, bağlı klinik, ortalama puan, hasta yorumları ve "Randevu Al" aksiyonu bulunur.
- **FR-02.3:** Yalnızca `admin` yeni klinik, tedavi kategorisi ve işlem ekleyebilir/düzenleyebilir.

### FR-03: Hasta Tıbbi Profili ve İnteraktif FDI Diş Şeması (Odontogram)
- **FR-03.1:** Hasta kendi tıbbi profilini (alerjiler, kronik hastalıklar, kan grubu, acil durum kişisi) güncelleyebilir.
- **FR-03.2:** Her hasta için 32 daimi dişin (FDI numaralandırması: 11–18, 21–28, 31–38, 41–48) güncel durumu (`healthy`, `caries`, `filling`, `root_canal`, `crown`, `implant`, `missing`, `planned`) görsel diş şemasında görüntülenir.
- **FR-03.3:** Diş hekimi ve admin ilgili dişe dokunarak diş durumunu ve klinik notunu güncelleyebilir; hasta yalnızca kendi diş şemasını salt okunur görüntüler.

### FR-04: Çok Aşamalı Tedavi Planları ve İşlem Kalemleri
- **FR-04.1:** Diş hekimi belirli bir hasta için başlık, açıklama ve bir veya daha fazla işlem kalemi (diş no, işlem türü, tahmini seans, ücret) içeren tedavi planı oluşturabilir (`draft` veya `proposed`).
- **FR-04.2:** Plan önerildiğinde (`proposed`) hastaya bildirim gider; hasta planı onaylayabilir veya reddedebilir.
- **FR-04.3:** Hasta planı onayladığında sistem taksitli ödeme planını (`payment_plans` + `payment_installments`) otomatik oluşturur ve plan durumunu `in_progress` yapar.
- **FR-04.4:** Diş hekimi her işlem kalemini `completed` işaretlediğinde planın ilerleme yüzdesi otomatik güncellenir; tüm kalemler bittiğinde plan `completed` olur ve ilgili diş kaydı (`tooth_records`) güncellenir.

### FR-05: Randevu ve Seans Yönetimi
- **FR-05.1:** Hasta **Randevu Al** ekranında aşamalı olarak **Hastane / Klinik → Bölüm → Doktor → Gün → Saat** seçimiyle randevu talebi (`requested`) oluşturabilir. Aynı gün içinde aynı doktora veya aynı bölüme ikinci aktif randevu, hastanın aynı saatteki çakışan randevusu ve başka hastanın aldığı doktor saati hem arayüzde hem veritabanında engellenir.
- **FR-05.2:** Diş hekimi, sekreter veya klinik müdürü randevuyu `confirmed` (Onayla), `completed` (Tamamla), `cancelled` veya `no_show` durumuna güncelleyebilir; hasta yaklaşan randevusunu iptal edebilir.
- **FR-05.3:** Seans sırasında/sonrasında diş hekimi `session_notes` kaydıyla klinik notu, reçete özeti ve **İşlem Sonrası Bakım Talimatı** (ör. "2 saat yemek yemeyiniz") ekler; hasta bu talimatı randevu detayında görür.

### FR-06: Ödeme Planları ve Taksit Takibi
- **FR-06.1:** Hastalar kendi tedavi planlarına bağlı toplam tutarı, ödenen tutarı, kalan bakiyeyi ve taksit tarihlerini görüntüleyebilir.
- **FR-06.2:** `secretary` (Sekreter / Danışma) ve `admin`, hastanın klinikte ödediği taksit kalemini `paid` (Ödendi) olarak işleyip borcundan düşebilir (ödeme yöntemi: Nakit, Kart, Havale); sistem `payment_plans.paid_amount` değerini atomik olarak günceller ve `audit_logs` yazar.

### FR-07: Canlı Bildirimler ve Hekim Değerlendirmeleri
- **FR-07.1:** Randevu onayı, yeni tedavi planı, seans bakım notu, tahsilat ve rol değişikliklerinde kullanıcıya gerçek zamanlı (Supabase Realtime) uygulama içi bildirim oluşturulur.
- **FR-07.2:** Yalnızca `completed` durumundaki randevusunun ardından hasta, ilgili diş hekimine ve kliniğe 1–5 yıldız puan verebilir ve verdiği yıldızı sonradan güncelleyebilir; her puanlama doktor ve klinik ortalama yıldızını otomatik günceller.

### FR-08: Klinik Analitiği ve Personel / Rol Yönetimi
- **FR-08.1:** `secretary` ve `admin`, KPI kartları (toplam hasta, aylık randevu, tamamlanan tedavi, toplam tahsilat, bekleyen alacak), kategori dağılımı grafiği (`fl_chart`) ve son denetim kayıtlarını (`audit_logs`) görüntüler.
- **FR-08.2:** Yalnızca **Klinik Müdürü (`admin`)**, yeni doktor/sekreter kurumsal hesabı oluşturabilir, ayrılan personeli pasife alabilir (`suspended`), rol ve yetki matrisini (`role_permissions`) ile klinik/işlem kataloğunu yönetebilir.

---

## 2. Ekran Envanteri (20 Mobil Ekran)

| Kod | Ekran Adı | Route | Erişebilen Roller |
|---|---|---|---|
| **S01** | Splash & Oturum Kontrolü | `/splash` | Tümü (Oturum Öncesi) |
| **S02** | Giriş Yap (Login) | `/login` | Giriş Yapmamış |
| **S03** | Hasta Kayıt Ol (Register) | `/register` | Giriş Yapmamış |
| **S04** | Ana Sayfa (Rol Bazlı Dashboard) | `/home` | Tümü (4 Rol) |
| **S05** | Klinikler, Hekimler & İşlemler | `/explore` | Tümü (4 Rol) |
| **S06** | Diş Hekimi Detay & Yorumlar | `/dentists/:id` | Tümü (4 Rol) |
| **S07** | Randevu Listesi (Personel) | `/appointments` | `dentist`, `secretary`, `admin` |
| **S08** | Randevu Al | `/appointments` (Hasta) / `/appointments/new` | Tümü (4 Rol) |
| **S09** | Randevu & Seans Detayı | `/appointments/:id` | İlgili Hasta/Hekim, `secretary`, `admin` |
| **S10** | Tedavi Planları Listesi | `/treatments` | Tümü (4 Rol) |
| **S11** | Tedavi Planı Detayı | `/treatments/:id` | İlgili Hasta/Hekim, `secretary`, `admin` |
| **S12** | Tedavi Planı Oluştur | `/treatments/new` | `dentist`, `admin` |
| **S13** | İnteraktif FDI Diş Şeması (Odontogram) | `/teeth/:patientId` | İlgili Hasta (salt okunur), `dentist`, `admin` |
| **S14** | Ödeme Planları & Taksitler | `/payments` | Tümü (4 Rol — tahsilat düşme: `secretary`, `admin`) |
| **S15** | Bildirim Merkezi | `/notifications` | Tümü (4 Rol) |
| **S16** | Profil & Tıbbi Özgeçmiş | `/profile` | Tümü (4 Rol) |
| **S17** | Hekim Değerlendirmeleri | `/reviews/:dentistId` | Tümü (4 Rol — yorum yazma: tamamlanan randevu hastası) |
| **S18** | Ayarlar & Yetkilerim | `/settings` | Tümü (4 Rol) |
| **S19** | Klinik Analitik & Raporlama | `/clinic/analytics` | `secretary`, `admin` |
| **S20** | Klinik Müdürü Personel & Rol Yönetimi | `/admin/users` | Yalnızca `admin` |

---

## 3. Fonksiyonel Olmayan Gereksinimler

1. **Sunucu Tarafı Güvenlik:** Tüm 19 tabloda PostgreSQL Row Level Security (RLS) aktiftir; rol ve sahiplik denetimi sunucuda zorunlu kılınır.
2. **Durum Yönetimi:** Her veri ekranında **Loading**, **Error** (Yeniden Dene butonlu) ve **Empty State** standarttır.
3. **Responsive Tasarım:** 360dp küçük telefon, 412dp standart telefon ve 600dp+ tablet ekranlarda taşmasız (overflow-free) uyum.
4. **PDD İzlenebilirliği:** Her modülün gereksinimi, promptu ve üretilen kodu `docs/prompts/00-prompt-log.md` üzerinden takip edilir; geliştirme sırasında yapılan değişikliklerde ilgili dokümanlar güncellenir.
