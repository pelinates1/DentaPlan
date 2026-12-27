# Modül: Sekreter Çalışma Alanı (Randevu Onayı ve Hasta Bazlı Ödemeler)

## 1. Kapsam
Bu modül, **Sekreter (`secretary`)** rolüne özel 2 sekmeli alt navigasyon (`Randevu Onayı` • `Ödemeler`), üst bar güvenli çıkış akışı, `09:00 – 17:00` klinik randevu saat standardı ve iki ön büro ekranını kapsar. Her sekreter yalnızca kendi bağlı olduğu kliniğin (`clinic_id`) randevularını, tedavilerini ve ödemelerini görüntüler ve yönetir (hem arayüzde hem de Supabase RLS + RPC katmanında klinik izolasyonu uygulanır).

## 2. Randevu Onayı (`SecretaryAppointmentsScreen` — `/home`)
- **Özet Kartlar (Doğrudan Filtre):** Üstte yan yana tıklanabilir **`Onay Bekleyen`** (bekleyen varsa kırmızı, yoksa yeşil) ve **`Onaylanan`** (yeşil) sayaç kartları yer alır.
- **Yalnızca O Günün Randevuları, 1 Saat Kuralı & 17:00 Kuralı:** Sadece içinde bulunulan güne ve sekreterin kendi kliniğine ait randevular saat sırasına göre listelenir. Saat `17:00` öncesinde ve randevu saatinden itibaren 1 saatlik katılım penceresi içinde **`✓ Onayla`** ve onay pencereli **`✕ İptal`** butonları aktiftir; onaylanan randevu hastaya veritabanı tetikleyicisiyle (*"Randevunuz Onaylandı"*) bildirilir ve doktorun ana sayfasında onaylı görünür. Randevu saati 1 saatten fazla geçmişse **`Randevu saati geçti`**, saat `17:00` sonrasında ise **`17:00 sonrası onay verilemez`** rozeti gösterilip onay butonu kilitlenir.

## 3. Ödemeler & Vezne (`SecretaryPaymentsScreen` — `/payments`)
- **Özet Kartlar ve Aylık Yenilenme:** Solda **`Ödeme Bekleyenler`** (tüm açık tedavilerin toplam kalan bakiyesi), sağda ise her ay başında otomatik sıfırlanan **`Tamamlananlar (<Ay>)`** kartı yer alır.
- **Hasta Bazlı Gruplama:** Doktor tarafından en az 1 adımı tamamlanmış tedaviler otomatik olarak bu ekrana düşer ve aynı hastanın birden fazla tedavisi tek bir açılır hasta kartı altında gruplanır.
- **Atomik Plan Oluşturma & Tahsilat:**
  - Henüz ödeme planı olmayan tedavilerde **`Ödeme planı oluşturulmadı`** rozeti ve **`Ödeme Planı Oluştur`** butonu görünür; `create_payment_plan_for_treatment` RPC ile Peşin veya 2, 3, 4, 6 eşit taksit planı oluşturulur.
  - Mevcut planlarda **`Tahsil Et`** ile Nakit, Kredi / Banka Kartı veya Havale / EFT tahsilatı `record_installment_payment` RPC üzerinden atomik olarak işlenir; hastanın **Tedaviler** ekranı ile **Kalan Toplam Ödeme** kartı anında güncellenir ve *"Ödemeniz Alındı"* bildirimi iletilir.
