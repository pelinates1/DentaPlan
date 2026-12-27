# Modül: Diş Hekimi Çalışma Alanı (Ana Sayfa, Takvimli Randevular ve 3'ü 1 Arada Tedaviler)

## 1. Kapsam
Bu modül, **Diş Hekimi (`dentist`)** rolüne özel 3 sekmeli alt navigasyon (`Randevular` • `Ana Sayfa` • `Tedaviler`), üst bar güvenli çıkış akışı ve üç temel klinik çalışma ekranını kapsar.

## 2. Ana Sayfa (`DashboardScreen` — `_DentistHomeBody`)
- **Özet Sayaçlar:** Bugünkü Randevu toplamı, Onaylanan (yeşil) ve Onay Bekleyen (kırmızı) sayacı.
- **Bugünkü Randevular:** O günkü randevular saat sırasına göre alt alta listelenir. Hasta onayları Sekreter yetkisinde olduğundan doktor yalnızca onaylanmış ve 1 saatlik katılım penceresini geçmemiş bugünkü seansları **`✓ Tamamla & Bakım Notu`** ile tamamlar; 1 saatten fazla geçen randevular **`Randevuya Gelmedi`** etiketiyle gösterilip tamamlama butonu gizlenir. Tamamlama penceresinde seçilen bekleyen tedavi adımları `Tedaviler` ekranında otomatik tamamlanır.
- **Tek Tıkla Hasta Dosyası:** Herhangi bir hastanın kartına dokunulduğunda doğrudan `/treatments?patientId=...` rotasına geçerek o hastanın 3'ü 1 arada dosyasını açar.

## 3. Takvimli & Saat Bazlı Randevular (`DentistAppointmentsScreen`)
- Sol tarafta aylık Türkçe takvim, sağ tarafta saat bazlı randevu listesi yer alır; üstteki **`Önceki`**, **`Bugün`** ve **`İleri Tarihli`** filtreleri tüm ilgili randevuları, takvimde seçilen gün ise o günün randevularını listeler.
- **İş Kuralları:**
  - İleri tarihli randevular gününden önce onaylanmayıp `Onay Bekliyor` olarak görünür ve kartın sağından hazırlık notu eklenip düzenlenebilir.
  - Tamamlanmış geçmiş bir randevunun bakım notu yalnızca aynı hastanın daha yeni tamamlanmış başka bir randevusu yoksa düzenlenebilir.

## 4. 3'ü 1 Arada Tedaviler (`DentistTreatmentsScreen`)
- Üstte aşağı doğru açılan `OverlayPortal` hasta seçici yalnızca bu hekimden randevusu veya tedavi planı bulunan hastaları listeler (hasta gizliliği izolasyonu) ve seçilen hastanın tıbbi uyarı özetini (alerji, kronik hastalık, kan grubu) gösterir.
- **Diş Şeması:** 32 dişlik etkileşimli FDI `OdontogramWidget`; dokunulan dişe 8 klinik durumdan biri ve not kaydedilir.
- **Tedavi Planı:** Bekleyen adımlar (`Bekliyor` + `Tamamla`) ve tamamlananlar (`✓ Tamamlandı`) net ayrılır. Yeni tedavi planı oluşturabilmek için hastanın bu hekimde en az 1 onaylı (`confirmed`) veya tamamlanmış (`completed`) muayenesinin bulunması zorunludur. `Yeni Tedavi Planı` penceresi resmi `procedures` tarife ücretlerini kullanır, dişe özel işlemlerde FDI diş numarasını zorunlu tutar, genel işlemlerde opsiyonel bırakır.
- **Yeni Randevu Ver:** Özel Gece & Buz Mavi Türkçe takvim penceresi ve `get_doctor_booked_slots` RPC ile dolu saatleri kilitleyerek çakışmasız ileri tarih randevusu oluşturur.
