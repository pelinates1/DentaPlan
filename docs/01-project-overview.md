# 01 — Proje Genel Bakış (DentaPlan)

## 1. Proje Kimliği

| Alan | Değer |
|---|---|
| **Proje Adı** | DentaPlan |
| **Tam Açıklama** | Diş Kliniği Tedavi Planı, Seans ve Hasta Takip Uygulaması |
| **GitHub Deposu** | `https://github.com/pelinates1/DentaPlan` |
| **Platform** | Mobil Uygulama (Android & iOS — Flutter / Dart) |
| **Backend & Veritabanı** | Supabase (PostgreSQL, Supabase Auth, Realtime, Row Level Security) |
| **Geliştirme Metodolojisi** | PDD (Prompt Driven Development) |

---

## 2. Problem Tanımı ve Amaç

Diş tedavileri genellikle tek bir muayenede bitmeyen; kanal tedavisi, dolgu, protez, implant veya ortodonti gibi birden fazla dişi ve çok sayıda seansı kapsayan uzun soluklu süreçlerdir. Mevcut pratikte hastalar hangi dişe hangi işlemin yapıldığını, sıradaki seansın ne zaman olduğunu, işlem sonrası dikkat etmesi gereken talimatları ve taksit/ödeme durumunu takip etmekte zorlanmakta; hekimler, sekreterler ve klinik yöneticileri ise hasta geçmişi, randevu ve tahsilat akışını mobil cihazlardan düzenli biçimde koordine edememektedir.

**DentaPlan**, diş hekimlerinin hasta bazlı çok aşamalı tedavi planı, FDI diş şeması (odontogram) ve seans bakım kayıtlarını yönetebildiği; sekreterlerin randevu ve ödeme tahsilat süreçlerini takip ettiği; hastaların ise randevularını, tedavi ilerlemesini, işlem sonrası bakım talimatlarını ve ödeme planlarını çevrimiçi izleyebildiği çoklu rol destekli bir Flutter mobil uygulamasıdır.

---

## 3. Kullanıcı Rolleri (4 Rol — Multi-Role RBAC)

| Rol Kodu | Rol Adı | Sorumluluk ve Yetki Özeti |
|---|---|---|
| **`admin`** | Klinik Müdürü (Admin) | Kliniğin yöneticisi ve sistemde tam yetkili kişi: yeni doktor/sekreter kurumsal hesaplarını oluşturur, işten ayrılan personeli pasife alır, yetki matrisini, klinikleri/işlemleri ve tüm gelir/analitik raporlarını yönetir. |
| **`secretary`** | Sekreter (Danışma & Vezne) | Kliniğin ön büro ve finansal operasyonlarını yönetir: gelen randevuları onaylar/düzenler, hastalardan yapılan taksit/ödeme tahsilatlarını kaydedip borçtan düşer ve klinik özet raporlarını izler (tıbbi diş şeması/tedavi yazamaz, rol değiştiremez). |
| **`dentist`** | Diş Hekimi | Tıbbi süreçleri yürütür: hastaların tıbbi özgeçmişini ve FDI diş şemasını görüntüler/günceller, çok aşamalı tedavi planları oluşturur, seansları tamamlar ve işlem sonrası bakım talimatları girer. |
| **`patient`** | Hasta | Klinikleri ve diş hekimlerini keşfeder, randevu alır/iptal eder, kendisine önerilen tedavi planlarını onaylar/reddeder, diş şemasını ve seans bakım talimatlarını görüntüler, ödeme takvimini takip eder ve tamamlanan randevulara değerlendirme yazar. |

---

## 4. Ders Gereksinimleri Uyum Matrisi

| Ders Kriteri | Minimum Beklenti | DentaPlan Karşılığı |
|---|---|---|
| **Mobil Teknoloji** | Flutter & Dart (Android/iOS) | Flutter 3.x + Dart 3.x, Material 3, Android & iOS |
| **Online Backend** | Remote Backend / Cloud DB | Supabase (PostgreSQL + Auth + Realtime + RLS) |
| **Veri Modeli** | En az 15 tablo/koleksiyon | **19 ilişkisel PostgreSQL tablosu** (PK, FK, CHECK, Trigger, RPC) |
| **Mobil Ekranlar** | En az 15 farklı ekran | **20 farklı mobil ekran** (Loading, Error, Empty State & Responsive) |
| **Authentication** | Kayıt, Giriş, Çıkış, Oturum | Supabase Auth (JWT oturum yönetimi, kurumsal e-posta ayrımı, şifre sıfırlama) |
| **Authorization** | UI + İşlem + Backend kuralı | Merkezi RBAC (`roles`, `permissions`, `role_permissions`) + **PostgreSQL RLS** |
| **Çoklu Rol** | Birden fazla rol ve menü | **4 Rol**: `admin`, `secretary`, `dentist`, `patient` |
| **PDD Süreci** | Yapılandırılmış MD dokümanlar | Ana mimari dokümanlar, modül spesifikasyonları, prompt dosyaları ve izlenebilirlik günlüğü |

---

## 5. Proje Kapsamı

### Kapsam Dahilinde
- Tek giriş ekranından tüm rollerin arka planda otomatik rol tanıma ile girişi, Beni Hatırla desteği, yalnızca hastalar için kayıt ekranı ve güvenli oturum yönetimi
- Klinik Müdürü panelinden yeni doktor/sekreter kurumsal hesabı açma ve ayrılan personeli pasife alma
- 4 rol destekli dinamik cam alt navigasyon (Ana Sayfa ortada) ve route guard koruması
- Klinik, diş hekimi ve işlem kataloğu arama & filtreleme
- İnteraktif 32 dişlik **FDI Diş Şeması (Odontogram)**
- Çok aşamalı tedavi planı oluşturma, hasta onayı, seans kalem tamamlama ve otomatik ilerleme takibi
- Randevu alma, onay/red, seans notları ve işlem sonrası bakım talimatları
- Taksitli ödeme planları ve Sekreter/Müdür tarafından tahsilat kaydedip borç düşme
- Canlı uygulama içi bildirim merkezi (Supabase Realtime)
- Tamamlanan randevu bazlı doğrulanmış hekim puanlama ve yorum sistemi
- Klinik analitik grafikleri (`fl_chart`), denetim kayıtları (`audit_logs`) ve merkezi yetki matrisi yönetimi
