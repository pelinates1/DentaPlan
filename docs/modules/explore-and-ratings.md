# Modül: Keşfet ve Muayene Sonrası Yıldız Puanlama (S05)

## 1. Kapsam
Bu modül, hastaların aktif diş hekimlerini ve klinikleri arayıp puan/tercih sıralamasına göre inceleyebildiği ve yalnızca randevusunu tamamladığı doktor/kliniklere 1–5 yıldız verip sonradan güncelleyebildiği **Keşfet** (`ExploreScreen` — S05) ekranı ile ilişkili Supabase fonksiyon ve tetikleyicilerini kapsar.

## 2. Arayüz ve Sıralama Kuralları
- **Sekme Geçişi:** Üst başlıkta `Doktorlar` ve `Klinikler` arasında geçiş yapan ikili sekme yer alır.
- **Arama ve Havada Açılan Sıralama Menüsü:** Arama kutusunun hemen yanında `OverlayPortal` tabanlı açılır-kapanır sıralama menüsü bulunur; menü açıldığında alttaki kartları aşağı itmeden doğrudan butonun altında açılır.
- **Sıralama Seçenekleri:**
  - **En Yüksek Puan:** Ortalama yıldız puanına göre yüksekten düşüğe.
  - **En Düşük Puan:** Ortalama yıldız puanına göre düşükten yükseğe.
  - **En Çok Tercih Edilen:** Yalnızca oy sayısına değil, `get_popularity_counts()` RPC üzerinden o doktor veya kliniğe gidip randevusunu tamamlamış gerçek hasta ziyaret sayısına göre sıralar.
- **Yatay Puan Şerit Kartları:** Sol kobalt-buz mavisi gradyan blokta ortalama yıldız puanı ve oy sayısı, ortada hekim/klinik bilgileri (uzmanlık, bağlı klinik ve deneyim yılı) ile 5 yıldızlı görsel ortalama, sağda ise puanlama durumu gösterilir.

## 3. Doğrulanmış Yıldız Puanlama ve Sunucu Koruması
- **Yalnızca Tamamlanan Randevu Kuralı:** `upsert_star_rating(p_target_type, p_target_id, p_stars)` RPC ve RLS politikaları, yalnızca ilgili doktor veya klinikte `completed` durumunda randevusu olan hastaların 1–5 yıldız verebilmesini garanti eder.
- **Puan Güncelleme Hakkı:** Daha önce yıldız vermiş hasta karttaki `Puanın: X ★ · Değiştir` butonuyla verdiği yıldızı sonradan güncelleyebilir; gitmediği doktor ve kliniklerde ise `Randevu sonrası puanlanır` ifadesi gösterilir.
- **Otomatik Ortalama Hesabı:** `reviews` tablosundaki her ekleme, güncelleme veya silme işleminde `update_dentist_rating_stats` tetikleyicisi hem `dentist_profiles` hem de `clinics` tablolarındaki `rating_avg` ve `rating_count` alanlarını otomatik olarak yeniden hesaplar.
