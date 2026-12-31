# DentaPlan — Diş Kliniği Tedavi Planı, Seans ve Hasta Takip Uygulaması

**DentaPlan**, diş hekimlerinin hasta bazlı çok aşamalı tedavi planı, interaktif FDI diş şeması (odontogram) ve seans kayıtlarını yönetebildiği; sekreterlerin randevu ve taksit tahsilat süreçlerini yürüttüğü; hastaların ise randevu, tedavi ilerlemesi, işlem sonrası bakım talimatları ve ödeme planlarını çevrimiçi takip edebildiği, **Flutter** ve **Supabase (PostgreSQL + Auth + Realtime + RLS)** altyapısıyla **PDD (Prompt Driven Development)** yaklaşımı izlenerek geliştirilen çoklu rol destekli mobil uygulamadır.

---

## Proje Kriterleri ve Teknik Özet

| Kriter | DentaPlan Uygulaması |
|---|---|
| **Mobil Teknoloji** | Flutter 3.x & Dart 3.x (Android & iOS, Material 3, Responsive) |
| **Online Backend** | Supabase (PostgreSQL, Supabase Auth, Realtime, RPC) |
| **Veri Modeli** | **19 ilişkisel tablo** (`supabase/01_schema.sql` — PK, FK, CHECK, İndeks + `02_triggers_functions.sql` Trigger & RPC'ler) |
| **Mobil Ekranlar** | **18+ farklı ekran ve alt görünüm** (Loading, Error, Empty State, Koyu/Açık Tema & Responsive) |
| **Çoklu Rol (RBAC)** | **4 Rol:** `admin` (Klinik Müdürü), `secretary` (Sekreter), `dentist` (Diş Hekimi), `patient` (Hasta) |
| **Güvenlik** | Çift katmanlı: `GoRouter` + `RouteGuardHelper` (UI) ve **19 tabloda PostgreSQL RLS** (Sunucu) |
| **Metodoloji & Test** | **PDD (22 Prompt + 10 Modül Dokümanı)** & **24 Otomatik Unit + Widget Test** (`0 analyze issues`) |

---

## PDD Dokümantasyon Yapısı (`docs/`)

```text
docs/
├── 01-project-overview.md                 # Proje amacı, kapsam, 4 rol ve ders uyum matrisi
├── 02-functional-requirements.md          # Fonksiyonel gereksinimler ve 18+ ekran envanteri (S01–S18)
├── 03-technical-architecture.md           # Katmanlı Flutter + Riverpod + Supabase mimarisi
├── 04-database-design.md                  # 19 ilişkisel tablo, ER diyagramı, trigger ve RPC'ler
├── 05-ui-ux-guidelines.md                 # Tasarım prensipleri, odontogram renkleri, responsive yapı
├── 06-authentication-authorization.md     # Kurumsal e-posta kuralları, 4 rol yetki matrisi ve RLS
├── modules/                               # 10 modül bazlı detaylı spesifikasyon dokümanı
└── prompts/                               # 5 alt klasöre bölünmüş 22 PDD promptu + 00-prompt-log.md
    ├── 01-altyapi-ve-kimlik/              # Veritabanı, tema, giriş, kayıt, beni hatırla (P-01..P-05)
    ├── 02-hasta/                          # Hasta ekranları, bildirimler ve testler (P-06..P-13)
    ├── 03-dis-hekimi/                     # Diş Hekimi çalışma alanı (P-14..P-16)
    ├── 04-sekreter/                       # Sekreter randevu onayı ve ödemeler (P-17..P-18)
    └── 05-klinik-muduru-ve-guvenlik/      # Klinik Müdürü ve klinik izolasyonu (P-19..P-22)
```

---

## Veritabanı ve Ortam Yapılandırması

1. **Veritabanı Kurulumu:** Bir Supabase projesi oluşturun ve `supabase/` dizinindeki SQL betiklerini `supabase/README.md` sırasıyla çalıştırın: `01_schema.sql` → `04_seed_data.sql` *(kayıt trigger'ından önce rollerin hazır olması için)* → `02_triggers_functions.sql` → `03_rls_policies.sql`.
2. **Ortam Değişkenleri:** `.env.example` dosyasını referans alarak kendi `SUPABASE_URL` ve `SUPABASE_ANON_KEY` değerlerinizi ortam yapılandırmanıza (`assets/env/supabase.env` veya `--dart-define`) tanımlayın.
3. **Bağımlılıklar, Doğrulama ve Çalıştırma:**
   ```bash
   flutter pub get
   flutter analyze
   flutter test
   flutter run
   ```
