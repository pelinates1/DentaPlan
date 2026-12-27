# Modül: Bildirimler (S10) ve Otomatik Bildirim Tetikleyicileri

## 1. Kapsam
Bu modül, Supabase Realtime akışı ile çalışan canlı Bildirimler ekranını (`NotificationsScreen` — S10), okundu / tümünü okundu işaretleme akışlarını ve 4 klinik olay için PostgreSQL tarafında tanımlı otomatik bildirim tetikleyicilerini içerir.

## 2. Ekran Tasarımı ve Davranışı (`NotificationsScreen`)
- **Üst Bar ve Başlık:** Ortak `DentaAppBar` altında sade geri oku (`‹`), `Bildirimler` başlığı, okunmamış bildirim varsa canlı `N yeni` rozeti ve sağ üstte kompakt, ince çerçeveli `✓ Tümünü Okundu İşaretle` hap butonu yer alır.
- **Filtreleme:** `Tümü (X)` ve `Okunmamış (Y)` sekmeleri ile anlık filtreleme yapılır.
- **Tarih Gruplu Akış:** Bildirimler `BUGÜN` ve `DAHA ÖNCE` grupları altında kronolojik olarak listelenir.
- **Okunmamış Vurgusu:** Okunmamış kartlar hafif buz mavisi gradyan zemin, sol kenarda dikey kobalt–buz mavisi ışıklı şerit ve sağda mavi nokta göstergesi ile ayrılır; dokunulduğunda iyimser (optimistic) olarak anında okundu durumuna geçer.
- **Kayıt Bağlantısı (`related_entity_id`):** Tedavi ve ödeme bildirimleri dokunulduğunda ilgili planı açmak üzere `/treatments` ekranına yönlendirir; randevu ve bakım notu bildirimleri ise dokunulduğunda anında okundu olarak işaretlenir.

## 3. Otomatik Veritabanı Tetikleyicileri (`supabase/02_triggers_functions.sql`)
1. **Randevu Onayı (`trg_notify_appointment_confirmed`):** `appointments.status` değeri `confirmed` olduğunda hastaya `"Randevunuz Onaylandı"` bildirimi düşer.
2. **Tedavi Bitişi (`complete_treatment_item` & `trg_notify_treatment_plan_completed`):** Bir tedavi planındaki tüm adımlar tamamlandığında hastaya `"Geçmiş Olsun, Tedaviniz Sonlandı"` bildirimi düşer.
3. **Ödeme Alınması (`record_installment_payment`):** Tahsilat kaydedildiğinde hastaya `"Ödemeniz Alındı"` bildirimi (`related_entity_id = treatment_plan_id`) düşer.
4. **Bakım Notu Eklenmesi (`trg_notify_care_note_added`):** Hekim `session_notes.post_care_instructions` alanını eklediğinde veya güncellediğinde hastaya `"Yeni Bakım Notu Eklendi"` bildirimi düşer.
