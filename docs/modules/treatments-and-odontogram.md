# Modül: Tedavi Planları ve İnteraktif FDI Diş Şeması (S10, S11, S13)

## 1. Kapsam
Bu modül, hastaların kendi çok aşamalı tedavi planlarını, işlem adımlarını, ücret/ödeme özetlerini ve 32 daimi dişin FDI şemasını (odontogram) canlı Supabase verileri üzerinden takip ettiği **Tedaviler** (`TreatmentPlansScreen` — S10/S11), **OdontogramWidget** ve **Diş Şemam** (`ToothChartScreen` — S13) ekranlarını içerir.

## 2. Tedaviler Ekranı (`TreatmentPlansScreen`)
- **Sekme Yapısı:** Üst başlık karşısında `Planlarım` ve `Diş Şemam` arasında geçiş yapan ikili sekme bulunur.
- **Açılır-Kapanır Yatay Şerit Kartlar:**
  - Her tedavi planı, sol tarafında kobalt-buz mavisi gradyan ilerleme bloğu (`%` ve tamamlanan/toplam adım sayısı), orta kısımda plan başlığı, durum rozeti, hekim adı, tamamlanan tutar ve klinik adıyla listelenir.
  - Karta dokunulduğunda detay bölümü doğrudan kartın altına açılıp kapanır.
- **İşlem Adımları ve Ücret Dökümü:**
  - Her adım sırası veya yeşil tik, işlem adı, diş numarası, hekim notu ve işlem fiyatıyla listelenir.
  - Tamamlanan adımların fiyatı buz mavisiyle, henüz yapılmamış (`Bekliyor`) adımların fiyatı ise sade gri tonda gösterilir; ödeme yalnızca yapılan işlemler üzerinden takip edilir.
- **Plana Özel Salt Okunur Ödeme Özeti:**
  - En az bir işlemi tamamlanmış ve bağlı ödeme planı bulunan planlarda gösterilir.
  - Peşin ödenen planlar `Peşin Ödeme` ve ödeme yöntemiyle (`Nakit`, `Kredi / Banka Kartı` vb.), takside bölünmüş planlar ise yalnızca o plana ait ayrı eşit taksit tutarları ve vade tarihleriyle (ör. `3 Eşit Taksit × ₺1.600`) listelenir.

## 3. FDI 32 Diş Şeması (`OdontogramWidget` & `ToothChartScreen`)
- 32 daimi diş FDI numaralandırmasına göre üst çene (`18–11 | 21–28`) ve alt çene (`48–41 | 31–38`) düzeninde renk kodlarıyla görüntülenir.
- Sağlıklı diş sayısı (`X / 32 sağlıklı`) ve durum renk açıklamaları üst kısımda yer alır; herhangi bir dişe dokunulduğunda o dişin güncel durumu ve hekim notu alt bilgi kartında açılır.
- Hem `Tedaviler → Diş Şemam` sekmesinden hem de Ana Sayfa'daki `Diş Şemam` kartından (`/teeth/:patientId`) erişilebilir.
