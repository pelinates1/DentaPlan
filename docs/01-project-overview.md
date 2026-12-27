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
| **`admin`** | Klinik Müdürü (Admin) | Kliniğin yöneticisi ve sistemde tam yetkili kişi: yeni doktor/sekreter kurumsal hesaplarını oluşturur, personeli pasife alır veya siler, doktorların kullandığı resmi ücret tarifesini yönetir, 12 aylık yıllık gelir/analitik raporları ile son 7 günlük denetim kayıtlarını izler. |
| **`secretary`** | Sekreter (Danışma & Vezne) | Kliniğin ön büro ve finansal operasyonlarını yönetir: yalnızca o günün randevularını saat 17:00'ye kadar onaylar/iptal eder, başlamış tedaviler için peşin/eşit taksit ödeme planı oluşturur ve hasta bazlı gruplanmış ödemelerden tahsilat alarak borçtan düşer. |
| **`dentist`** | Diş Hekimi | Tıbbi süreçleri yürütür: bugünkü onaylı randevuları tamamlar, hazırlık ve işlem sonrası bakım notları yazar, hastaların 32 dişlik FDI diş şemasını günceller, resmi ücret tarifesinden tedavi planları oluşturur ve çakışmasız ileri tarih randevusu verir. |
| **`patient`** | Hasta | Klinikleri ve diş hekimlerini keşfeder, 09:00–17:00 arası çakışmasız randevu alır/iptal eder, tedavi ilerlemesini, diş şemasını, seans bakım talimatlarını ve kalan toplam ödemesini takip eder, canlı bildirim alır ve tamamlanan randevulara yıldız puanı verir. |

---

## 4. Ders Gereksinimleri Uyum Matrisi

| Ders Kriteri | Minimum Beklenti | DentaPlan Karşılığı |
|---|---|---|
| **Mobil Teknoloji** | Flutter & Dart (Android/iOS) | Flutter 3.x + Dart 3.x, Material 3, Android & iOS |
| **Online Backend** | Remote Backend / Cloud DB | Supabase (PostgreSQL + Auth + Realtime + RLS) |
| **Veri Modeli** | En az 15 tablo/koleksiyon | **19 ilişkisel PostgreSQL tablosu** (PK, FK, CHECK, Trigger, RPC) |
| **Mobil Ekranlar** | En az 15 farklı ekran | **18+ farklı ekran ve alt görünüm** (Loading, Error, Empty State & Responsive) |
| **Authentication** | Kayıt, Giriş, Çıkış, Oturum | Supabase Auth (JWT oturum yönetimi, kurumsal e-posta ayrımı, şifre sıfırlama) |
| **Authorization** | UI + İşlem + Backend kuralı | Merkezi RBAC (`roles`, `permissions`, `role_permissions`) + **PostgreSQL RLS** |
| **Çoklu Rol** | Birden fazla rol ve menü | **4 Rol**: `admin`, `secretary`, `dentist`, `patient` |
| **PDD Süreci** | Yapılandırılmış MD dokümanlar | Ana mimari dokümanlar, modül spesifikasyonları, prompt dosyaları ve izlenebilirlik günlüğü |

---

## 5. Proje Kapsamı

### Kapsam Dahilinde
- Tek giriş ekranından tüm rollerin arka planda otomatik rol tanıma ile girişi, Beni Hatırla desteği, yalnızca hastalar için kayıt ekranı ve güvenli oturum yönetimi
- Klinik Müdürü panelinden yeni doktor/sekreter kurumsal hesabı açma, aktif/pasife alma, silme ve resmi ücret tarifesini yönetme
- 4 rol destekli özelleştirilmiş cam alt navigasyon (Hasta 5, Diş Hekimi 3, Sekreter 2, Klinik Müdürü 3 sekme) ve çift katmanlı rota koruması
- Klinik ve diş hekimi keşif, sıralama, ziyaret bazlı popülerlik ve tamamlanan randevu sonrası yıldız puanlama
- İnteraktif 32 dişlik **FDI Diş Şeması (Odontogram)**
- Resmi klinik ücret tarifesinden çok aşamalı tedavi planı oluşturma, seans tamamlama senkronu ve otomatik ilerleme takibi
- 09:00–17:00 saat aralığında çakışmasız randevu alma, sekreter tarafından o gün 17:00'ye kadar onaylama, hazırlık ve işlem sonrası bakım notları
- Başlamış tedaviler için Sekreter tarafından Peşin / Eşit Taksit planı oluşturma, hasta bazlı tahsilat ve aylık yenilenen tamamlananlar özeti
- Hasta rolü için 4 otomatik klinik olay tetikleyicili canlı bildirim merkezi (Supabase Realtime)
- Klinik Müdürü için 12 aylık yıllık gelir grafiği (`fl_chart`), kategori dağılımı ve son 7 günlük denetim kayıtları (`audit_logs`)
