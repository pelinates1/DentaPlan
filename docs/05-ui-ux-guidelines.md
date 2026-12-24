# 05 — UI/UX Tasarım Rehberi (DentaPlan)

## 1. Tasarım Kimliği

**DentaPlan**, yüksek kontrastlı, okunaklı, modern ve mobil kullanım alışkanlıklarına uygun bir **Material 3** arayüzüne sahiptir. Varsayılan olarak **Gece & Buz Mavi** koyu tema aktif gelir; kullanıcı Ayarlar ekranından Açık (Light) temaya da geçebilir. Tüm renk ve bileşen kuralları tek bir merkezi dosyadan (`lib/core/theme/app_theme.dart`) yönetilir.

### Renk Sistemi (Gece & Buz Mavi)
| Rol | Hex Kodu | Kullanım |
|---|---|---|
| **Background (Gece Laciverti)** | `#0E172A` | Ana sayfa arka planı |
| **Surface (Koyu Slate)** | `#16223A` | Kartlar, form alanları, AppBar ve alt navigasyon |
| **Border (Lacivert Çerçeve)** | `#293B5F` | Kart ve giriş alanı çerçeveleri |
| **Primary (Buz Mavisi)** | `#0EA5E9` / `#38BDF8` | Ana aksiyon butonları, ikonlar, aktif sekmeler |
| **Highlight (Açık Gök Mavisi)** | `#7DD3FC` | Buton kenarlığı, linkler ve vurgu etiketleri |
| **Text (Gümüş Beyaz / Slate)** | `#F1F5F9` / `#94A3B8` | Başlıklar, gövde metinleri ve ikincil açıklamalar |
| **Error (Hata / Uyarı)** | `#F87171` | Doğrulama hataları, başlık altı uyarı kutusu, çürük diş durumu |

### Marka Logosu ve Uyarı Standardı
- **Özel Vektör Diş Logosu (`ToothLogo`):** Açılış, giriş, kayıt ve şifre sıfırlama ekranlarında mavi gradyan zeminli, buz mavisi çerçeveli özel çizim diş logosu kullanılır.
- **Başlık Altı Uyarı Kutusu (`AuthAlertBanner`):** Hata ve başarı mesajları doğrudan ekran başlığının (`DentaPlan` / `Şifre Sıfırlama`) hemen altında uyarı kartı olarak gösterilir ve kullanıcı yeni bir işlem yapmaya başladığında otomatik olarak temizlenir.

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

## 2. Rol Bazlı Alt Navigasyon

Hem Mobil hem Web ekranlarında en altta, üst köşeleri geniş yuvarlatılmış (`26px`) cam görünümlü alt navigasyon barı yer alır. **Ana Sayfa** her rolde tam ortada (3. sırada) konumlanır; aktif ve üzerine gelinen sekme kobalt-buz mavisi üst ışık çizgisi ve spot parıltısı ile vurgulanır:

| Rol | Ana Sekmeler (Ana Sayfa Ortada) | Bildirimler & Ekran İçi Erişim |
|---|---|---|
| **`patient`** | Keşfet • Randevu Al • **Ana Sayfa** • Tedaviler • Profil | Üst bar: Ay/Güneş Tema + Bildirimler · Kart/Profil içi: Diş Şemam, Ödemelerim, Randevularım |
| **`dentist`** | Keşfet • Randevular • **Ana Sayfa** • Tedaviler • Profil | Bildirimler, Yeni Tedavi Planı, Hasta Diş Şeması, Ayarlar |
| **`secretary`** | Randevular • Ödemeler • **Ana Sayfa** • Raporlar • Profil | Bildirimler, Tedaviler, Klinikler, Ayarlar |
| **`admin`** | Yönetim • Raporlar • **Ana Sayfa** • Randevular • Profil | Bildirimler, Personel Ekle, Ödemeler, Ayarlar |

---

## 3. Zorunlu Durum ve Responsive Standartları

1. **AsyncStateView<T>:** Her veri ekranı **Loading** (Spinner), **Error** (Türkçe açıklama + Tekrar Dene butonu) ve **Empty State** (ikon + açıklama + yönlendirici aksiyon) durumlarını destekler.
2. **Responsive Grid:** KPI kartları, klinik/hekim listeleri ve tedavi kartları `LayoutBuilder` ile mobilde 1–2, tablette 2–4 sütun yerleşir.
3. **Taşma Koruması:** Tüm form ekranları `SafeArea` + `SingleChildScrollView` içindedir; uzun başlıklar `maxLines` ve `TextOverflow.ellipsis` kullanır.
