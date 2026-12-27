# 02 — Fonksiyonel ve Fonksiyonel Olmayan Gereksinimler (DentaPlan)

## 1. Fonksiyonel Gereksinimler

### FR-01: Kimlik Doğrulama ve Oturum Yönetimi
- **FR-01.1:** Yeni hastalar kendi kişisel e-postalarıyla (`gmail.com`, `outlook.com` vb.) sisteme `patient` (Hasta) rolünde kayıt olabilir. Kurumsal uzantılar (`@dr.dentaplan.com`, `@sekreter.dentaplan.com`, `@admin.dentaplan.com`) dışarıdan hasta kaydına kapalıdır.
- **FR-01.2:** Yeni diş hekimi veya sekreter geldiğinde yalnızca **Klinik Müdürü (`admin`)** yönetim panelinden kurumsal e-posta (`ad.soyad@dr.dentaplan.com` veya `ad.soyad@sekreter.dentaplan.com`) ve ilk şifre ile personel hesabını oluşturup çalışana iletir; işten ayrılan personeli tek tıkla `suspended` (pasif) durumuna alarak girişini ve randevu görünürlüğünü kapatır.
- **FR-01.3:** Tüm roller tek bir sade **Giriş Yap** ekranından giriş yapar; uygulama giriş yapıldığında kullanıcının rolünü arka planda veritabanı + RLS üzerinden otomatik tanıyıp ilgili rolün arayüzünü açar. `suspended` veya `banned` hesapların girişi engellenir.
- **FR-01.4:** Kullanıcı giriş ekranında **Beni Hatırla** seçeneğiyle e-posta ve şifre bilgilerini cihazda saklayabilir, şifre sıfırlama bağlantısı isteyebilir ve güvenli çıkış yapabilir; doğrulama/hata uyarıları doğrudan ekran başlığının hemen altında gösterilir.

### FR-02: Klinik, Diş Hekimi ve Resmi Ücret Tarifesi
- **FR-02.1:** Hastalar **Keşfet** ekranında aktif diş hekimlerini ve klinikleri arayabilir; **En Yüksek Puan**, **En Düşük Puan** ve gerçek tamamlanan hasta ziyaret sayısına göre **En Çok Tercih Edilen** seçenekleriyle sıralayabilir.
- **FR-02.2:** Hekim ve klinik kartlarında uzmanlık, deneyim yılı, bağlı klinik, ortalama puan, tamamlanan ziyaret bilgisi ve yıldız puanlama durumu (`Puan Ver` / `Puanın: X ★ · Değiştir` / `Randevu sonrası puanlanır`) bulunur.
- **FR-02.3:** Resmi klinikler sistem kurulumunda merkezi olarak tanımlanır; yalnızca **Klinik Müdürü (`admin`)** resmi ücret tarifesindeki (`procedures`) işlemleri ekleyebilir, güncelleyebilir ve silebilir.

### FR-03: Hasta Tıbbi Profili ve İnteraktif FDI Diş Şeması (Odontogram)
- **FR-03.1:** Hasta kendi profil fotoğrafını, kişisel bilgilerini (11 haneli telefon, e-posta kodlu şifre değiştirme) ve tıbbi özgeçmişini (opsiyonel alerji, kronik hastalık, kan grubu, acil durum adı ve telefonu) güncelleyebilir.
- **FR-03.2:** Her hasta için 32 daimi dişin (FDI numaralandırması: 11–18, 21–28, 31–38, 41–48) güncel durumu (`healthy`, `caries`, `filling`, `root_canal`, `crown`, `implant`, `missing`, `planned`) görsel diş şemasında görüntülenir.
- **FR-03.3:** Diş hekimi ilgili dişe dokunarak diş durumunu ve klinik notunu güncelleyebilir; hasta kendi diş şemasını salt okunur görüntüler.

### FR-04: Çok Aşamalı Tedavi Planları ve İşlem Kalemleri
- **FR-04.1:** Diş hekimi **Tedaviler** ekranında yalnızca kendisinden randevusu veya tedavi planı bulunan hastaları görür; seçili hasta için yeni tedavi planı açabilmek için hastanın o hekimde en az 1 onaylı (`confirmed`) veya tamamlanmış (`completed`) muayenesinin bulunması zorunludur. Plan kalemleri resmi ücret tarifesinden (`procedures`) seçilir (dişe özel işlemlerde FDI diş numarası zorunlu, genel işlemlerde opsiyoneldir).
- **FR-04.2:** Hasta **Tedaviler** ekranında kendi planlarını açılır-kapanır şerit kartlar halinde, her adımın ücret dökümü ve (en az 1 adım tamamlandıktan sonra) plana özel salt okunur peşin/eşit taksit özetiyle görüntüler.
- **FR-04.3:** Diş hekimi bir adımı **Tedaviler** ekranından veya **Ana Sayfa / Randevular** ekranındaki *"Tamamla & Bakım Notu"* penceresinden `completed` işaretlediğinde plan ilerleme yüzdesi otomatik güncellenir; tüm kalemler bittiğinde plan `completed` olur ve hastaya otomatik bildirim gider.

### FR-05: Randevu ve Seans Yönetimi
- **FR-05.1:** Hasta **Randevu Al** ekranında aşamalı olarak **Hastane / Klinik → Bölüm (`dentist_profiles.specialty`) → Doktor → Gün (önümüzdeki 5 klinik günü) → Saat** (`09:00 – 17:00`, 30 dk dilimler, son slot `17:00`) seçimiyle randevu talebi (`requested`) oluşturur; doktor da kendi 3'ü 1 arada Tedaviler ekranından seçili hastaya çakışmasız ileri tarih randevusu verebilir.
- **FR-05.2:** Yalnızca **Sekreter** kendi kliniğine (`clinic_id`) ait o günkü bekleyen randevuları saat **17:00**'ye kadar `confirmed` (Onayla) veya `cancelled` (İptal) yapabilir (17:00 sonrası onay kilitlenir); onaylanan randevu hastaya otomatik bildirilir. Hasta kendi bekleyen randevusunu en geç 24 saat kalaya kadar iptal edebilir; onaylanmış randevular iptal edilemez.
- **FR-05.3:** Yalnızca **Diş Hekimi** bugünkü onaylı randevuyu tamamlar ve `session_notes` kaydıyla **İşlem Sonrası Bakım Notu** (ileri tarihli randevularda hazırlık notu) ekler; bu not hastanın Ana Sayfasında akıllı görünürlükle gösterilir ve hastaya otomatik bildirim gider.
- **FR-05.4 (1 Saatlik Katılım Penceresi):** Randevu saatinden itibaren **1 saat içinde** hasta gelmemiş ve randevu tamamlanmamışsa tüm rollerde senkron olarak süresi dolmuş kabul edilir: Hasta Ana Sayfa ve bakım notu eşiğinden kalkar; Hasta Randevularım'da **`Randevu saatiniz geçti`**, Diş Hekimi ekranlarında **`Randevuya Gelmedi`** (tamamla kapalı), Sekreter Randevu Onayı'nda **`Randevu saati geçti`** (onay kilitli) gösterilir.

### FR-06: Ödeme Planları ve Hasta Bazlı Tahsilat
- **FR-06.1:** Henüz hiçbir adımı yapılmamış tedaviler için ödeme alınmaz (yalnızca işlem fiyatları görünür). En az 1 işlem adımı tamamlandığında tedavi planı otomatik olarak Sekreter'in **Ödemeler** ekranında ilgili hastanın grubuna düşer.
- **FR-06.2:** **Sekreter** yalnızca kendi kliniğine ait ödemelerde, ödeme planı olmayan tedaviler için **Peşin** veya **2, 3, 4, 6 Eşit Taksit** planı oluşturur (`create_payment_plan_for_treatment` RPC) ve **Nakit**, **Kredi / Banka Kartı** veya **Havale / EFT** ile tahsilat alır (`record_installment_payment` RPC). **Finansal Hesap Kuralı:** Hastanın *Kalan Toplam Ödeme* kartı başlamış tedavilerine açılmış ödeme planlarının kalan toplamını gösterir; Sekreter'in *Ödeme Bekleyenler* ve Müdür'ün *Bekleyen Alacak* tutarı ise kendi kliniğindeki başlamış tüm tedavilerin (ödeme planı açılanların kalan tutarı + henüz ödeme planı açılmayan başlamış planların toplam tutarı) toplamına eşittir. Tahsilat sonrası hastanın kartı anında düşer, hastaya *"Ödemeniz Alındı"* bildirimi gider ve Sekreter'in **Tamamlananlar** özeti her ay otomatik yenilenir.

### FR-07: Canlı Bildirimler ve Hekim/Klinik Değerlendirmeleri
- **FR-07.1:** Hasta rolü için 4 klinik olayda veritabanı tetikleyicileriyle otomatik ve gerçek zamanlı (Supabase Realtime) bildirim üretilir: **Randevunuz Onaylandı**, **Geçmiş Olsun, Tedaviniz Sonlandı**, **Ödemeniz Alındı** ve **Yeni Bakım Notu Eklendi**.
- **FR-07.2:** Yalnızca `completed` durumundaki randevusunun ardından hasta, ilgili diş hekimine ve kliniğe 1–5 yıldız puan verebilir ve verdiği yıldızı sonradan güncelleyebilir; her puanlama doktor ve klinik ortalama yıldızını otomatik günceller.

### FR-08: Klinik Analitiği, Personel Yönetimi ve Ücret Tarifesi (Klinik Müdürü)
- **FR-08.1:** **Klinik Müdürü (`admin`)**, yalnızca kendi bağlı olduğu kliniğe (`clinic_id`) ait **Raporlar & Analitik** ekranında dönem seçici, 4 KPI kartı, **12 aylık yıllık gelir çubuk grafiği (`fl_chart`)**, tedavi kategorisi dağılımı ve **Son 7 Gün** denetim kayıtlarını (`audit_logs`) görüntüler.
- **FR-08.2:** **Personel Yönetimi** ekranında `Tümü · Aktif · Pasif` 3'lü geçişi ve rol kartlarıyla yalnızca kendi kliniğindeki doktor/sekreterleri filtreler; yöneticinin oturumu kapanmadan kendi kliniğine yeni kurumsal personel hesabı oluşturur (`admin_create_staff_account`), pasife alır/aktif eder veya hasta geçmişi olmayan hesapları güvenle siler (`admin_delete_staff`).
- **FR-08.3:** **Ücret Tarifesi** ekranında açılır kategori seçici ve arama ile kurum genelinde ortak kullanılan resmi işlem ücretlerini (`procedures`) günceller, yeni işlem ekler veya kaldırır; değişiklikler doktorların yeni tedavi planlarına anında yansır.

---

## 2. Ekran Envanteri (18+ Mobil Ekran ve Alt Görünüm)

| Kod | Ekran / Görünüm Adı | Route | Erişebilen Roller |
|---|---|---|---|
| **S01** | Splash & Oturum Kontrolü | `/splash` | Tümü (Oturum Öncesi) |
| **S02** | Giriş Yap (Login + Beni Hatırla + Şifre Sıfırlama) | `/login` | Giriş Yapmamış |
| **S03** | Hasta Kayıt Ol (Register) | `/register` | Giriş Yapmamış |
| **S04** | Hasta Ana Sayfası (Biletli Randevu, Kalan Ödeme, Diş Şeması, Bakım Notu) | `/home` | `patient` |
| **S05** | Keşfet (Klinikler, Hekimler, Sıralama ve Yıldız Puanlama) | `/explore` | `patient` |
| **S06** | Hasta Randevu Al (Aşamalı Seçim & Çakışma Koruması) | `/appointments` | `patient` |
| **S07** | Hasta Tedaviler (Açılır Plan Şeritleri & Ödeme Özeti) | `/treatments` | `patient` |
| **S08** | İnteraktif FDI 32 Diş Şemam (Salt Okunur) | `/teeth/:patientId` | `patient` |
| **S09** | Hasta Profili (Fotoğraf, Kişisel, Tıbbi Özgeçmiş, Randevularım, Kodlu Şifre) | `/profile` | `patient` |
| **S10** | Canlı Bildirim Merkezi (Tarih Gruplu Realtime Akış) | `/notifications` | `patient` |
| **S11** | Diş Hekimi Ana Sayfası (Sayaçlar, Bugünkü Randevular, Seans Tamamlama) | `/home` | `dentist` |
| **S12** | Diş Hekimi Takvimli & Saat Bazlı Randevular (Önceki/Bugün/İleri + Notlar) | `/appointments` | `dentist` |
| **S13** | Diş Hekimi 3'ü 1 Arada Tedaviler (Düzenlenebilir FDI Şema, Plan, Randevu Ver) | `/treatments` | `dentist` |
| **S14** | Sekreter Randevu Onayı (O Günün Randevuları & 17:00 Kuralı) | `/home` | `secretary` |
| **S15** | Sekreter Ödemeler & Vezne (Hasta Bazlı Gruplama, Plan Oluşturma & Tahsilat) | `/payments` | `secretary` |
| **S16** | Klinik Müdürü Raporlar & Analitik (12 Aylık Grafik & Son 7 Gün Denetim) | `/home` / `/clinic/analytics` | `admin` |
| **S17** | Klinik Müdürü Personel Yönetimi (Ekle, 3'lü Aktif/Pasif, Sil) | `/admin/users` | `admin` |
| **S18** | Klinik Müdürü Resmi Ücret Tarifesi (Kategori Dropdown, Güncelle, Ekle, Sil) | `/admin/tariff` | `admin` |

---

## 3. Fonksiyonel Olmayan Gereksinimler

1. **Sunucu Tarafı Güvenlik:** Tüm 19 tabloda PostgreSQL Row Level Security (RLS) aktiftir; rol ve sahiplik denetimi sunucuda zorunlu kılınır.
2. **Durum Yönetimi:** Her veri ekranında **Loading**, **Error** (Yeniden Dene butonlu) ve **Empty State** standarttır.
3. **Responsive Tasarım:** 360dp küçük telefon, 412dp standart telefon ve 600dp+ tablet ekranlarda taşmasız (overflow-free) uyum.
4. **PDD İzlenebilirliği:** Her modülün gereksinimi, promptu ve üretilen kodu `docs/prompts/00-prompt-log.md` üzerinden takip edilir; geliştirme sırasında yapılan değişikliklerde ilgili dokümanlar güncellenir.
