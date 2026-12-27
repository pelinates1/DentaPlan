# Modül: Klinik Müdürü Çalışma Alanı (Raporlar, Personel Yönetimi ve Ücret Tarifesi)

## 1. Kapsam
Bu modül, **Klinik Müdürü (`admin`)** rolüne özel 3 sekmeli alt navigasyon (`Personel` • `Raporlar` • `Ücret Tarifesi`), üst bar güvenli çıkış akışı, sunucu tarafı yönetim RPC'leri ve üç yönetim ekranını kapsar. Her klinik müdürü kendi bağlı olduğu kliniğe (`clinic_id`) kapsamlanır; raporlar, gelir-alacak, randevular, son 7 günlük denetim kayıtları ve personel yönetimi hem arayüzde hem de Supabase RLS + RPC katmanında yalnızca kendi kliniğiyle sınırlandırılır.

## 2. Raporlar & Analitik (`AdminReportsScreen` — `/home` ve `/clinic/analytics`)
- **Dönem Seçici & KPI Kartları:** Tüm yıl (`12 Ay`) veya son aylar seçilebilen dönem filtresi altında 4 KPI kartı yer alır: **Tahsil Edilen Gelir**, **Bekleyen Alacak**, **Randevu Performansı** ve **Aktif Personel**.
- **12 Aylık Yıllık Gelir Grafiği (`fl_chart`) & Kategori Dağılımı:** Ocak–Aralık arası 12 aylık tahsilat çubuk grafiği etkileşimli ipuçlarıyla, tedavi kategorisi dağılımı ise renkli ilerleme çubuklarıyla sunulur.
- **Son Denetim Kayıtları (Son 7 Gün):** Son 1 haftada sistemde gerçekleşen tahsilat, ödeme planı, personel ve ücret tarifesi değişiklikleri okunaklı Türkçe özetlerle listelenir.

## 3. Personel Yönetimi (`AdminStaffScreen` — `/admin/users`)
- **Filtreleme:** Üst sağda **`Tümü · Aktif · Pasif`** 3'lü durum geçişi ve **`+ Personel Ekle`** butonu; altında tıklanabilir 3 rol kartı (`Tüm Personel`, `Diş Hekimleri`, `Sekreterler`) ve tam genişlikte arama kutusu bulunur.
- **Kurumsal Hesap Oluşturma (`admin_create_staff_account` RPC):** Girilen ada göre `@dr.dentaplan.com` veya `@sekreter.dentaplan.com` kurumsal e-posta adresini canlı ön izler ve yöneticinin mevcut oturumu sonlanmadan hesabı atomik olarak oluşturur.
- **Durum Yönetimi ve Güvenli Silme:** `admin_update_user_status` ile personel pasife alınır/aktif edilir (diş hekimlerinde hasta kabulü otomatik kapanır); `admin_delete_staff` ile hasta geçmişi bulunmayan personel hesapları onay penceresiyle kalıcı silinir, geçmiş randevu/tedavi kaydı olan hekimlerde hasta verisini korumak için `Pasife Al` önerilir.

## 4. Resmi Ücret Tarifesi (`AdminTariffScreen` — `/admin/tariff`)
- **Kategori Açılır Listesi & Arama:** Tüm tedavi kategorilerini aşağı açılır listede (`Tüm Kategoriler`) filtreler, işlem adı ve koduyla anlık arama sunar.
- **Canlı Tarife Yönetimi:** `admin_update_procedure_price`, `admin_create_procedure` ve `admin_delete_procedure` RPC'leriyle yapılan tüm ücret güncellemeleri ve eklemeler doktorların **Yeni Tedavi Planı** ekranına anında yansır ve denetim kayıtlarına işlenir.
