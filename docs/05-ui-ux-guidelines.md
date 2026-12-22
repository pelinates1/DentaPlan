# 05 — UI/UX Tasarım Rehberi (DentaPlan)

## 1. Tasarım Kimliği

**DentaPlan**, yüksek kontrastlı, okunaklı, modern ve mobil kullanım alışkanlıklarına uygun bir **Material 3** arayüzüne sahiptir. Açık (Light) ve Koyu (Dark) tema desteği tek bir merkezi tema dosyası (`app_theme.dart`) üzerinden yönetilir; renk paleti geliştirme sürecinde gerektiğinde merkezi olarak güncellenebilir.

### Başlangıç Renk Sistemi (Light & Dark Tema)
| Rol | Kullanım |
|---|---|
| **Primary (Ana Marka Rengi)** | Ana butonlar, aktif sekmeler, marka vurgusu |
| **Secondary (Yardımcı Vurgu)** | Bilgi kartları, rozetler, randevu vurguları |
| **Tertiary (Uyarı / Puan)** | Yıldız puanları, bekleyen onaylar, vade hatırlatmaları |
| **Error (Hata / Kritik)** | Çürük diş durumu, geciken taksit, iptal/hata mesajları |
| **Surface / Background** | Sayfa arka planı ve kart yüzeyleri (yüksek okunabilirlik) |

### FDI Diş Şeması (Odontogram) Renk Kodları
- **Sağlıklı (`healthy`):** Açık nötr yüzey (`#E2E8F0`)
- **Planlandı (`planned`):** Mor (`#7C3AED`)
- **Çürük (`caries`):** Kırmızı (`#DC2626`)
- **Dolgulu (`filling`):** Mavi (`#0284C7`)
- **Kanal Tedavisi (`root_canal`):** Turuncu (`#EA580C`)
- **Kaplama / Kuron (`crown`):** Altın / Kehribar (`#D97706`)
- **İmplant (`implant`):** Zümrüt (`#059669`)
- **Eksik (`missing`):** Koyu gri (`#64748B`)

---

## 2. Rol Bazlı Dinamik Navigasyon

`< 680dp` ekranlarda alt `NavigationBar`, `>= 680dp` ekranlarda yan `NavigationRail` otomatik olarak devreye girer:

| Rol | Ana Sekmeler | AppBar / Hızlı Erişim |
|---|---|---|
| **`patient`** | Ana Sayfa • Keşfet • Randevular • Tedaviler • Profil | Diş Şemam, Ödemelerim, Bildirimler, Ayarlar |
| **`dentist`** | Ana Sayfa • Randevular • Tedaviler • Keşfet • Profil | Yeni Tedavi Planı, Hasta Diş Şeması, Bildirimler, Ayarlar |
| **`secretary`** | Ana Sayfa • Randevular • Ödemeler • Raporlar • Profil | Tedaviler, Klinikler, Bildirimler, Ayarlar |
| **`admin`** | Ana Sayfa • Yönetim • Raporlar • Randevular • Profil | Personel Ekle, Ödemeler, Tedaviler, Bildirimler, Ayarlar |

---

## 3. Zorunlu Durum ve Responsive Standartları

1. **AsyncStateView<T>:** Her veri ekranı **Loading** (Spinner), **Error** (Türkçe açıklama + Tekrar Dene butonu) ve **Empty State** (ikon + açıklama + yönlendirici aksiyon) durumlarını destekler.
2. **Responsive Grid:** KPI kartları, klinik/hekim listeleri ve tedavi kartları `LayoutBuilder` ile mobilde 1–2, tablette 2–4 sütun yerleşir.
3. **Taşma Koruması:** Tüm form ekranları `SafeArea` + `SingleChildScrollView` içindedir; uzun başlıklar `maxLines` ve `TextOverflow.ellipsis` kullanır.
