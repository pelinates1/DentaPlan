# 03 — Teknik Mimari (Technical Architecture — DentaPlan)

## 1. Teknoloji Yığını

| Katman | Teknoloji | Gerekçe |
|---|---|---|
| **Mobil Framework** | Flutter 3.x & Dart 3.x | Android ve iOS için tek kod tabanı, yüksek performanslı Material 3 arayüz |
| **State Yönetimi** | `flutter_riverpod` | Tip güvenli, test edilebilir, reaktif ve modüler durum yönetimi |
| **Navigasyon** | `go_router` | Bildirimsel rotalar, derin bağlantılar, oturum ve rol bazlı route guard |
| **Backend & Veritabanı** | Supabase (PostgreSQL 15+) | 19 ilişkisel tablo, yabancı anahtar bütünlüğü, SQL trigger/RPC ve bulut altyapısı |
| **Kimlik Doğrulama** | Supabase Auth | E-posta/şifre kaydı, JWT tabanlı oturum yönetimi, şifre sıfırlama |
| **Yetkilendirme** | PostgreSQL RLS + RBAC Tabloları | Sunucu tarafında zorunlu satır ve işlem bazlı yetkilendirme |
| **Gerçek Zamanlı Veri** | Supabase Realtime | Uygulama içi bildirim akışı için WebSocket tabanlı canlı güncelleme |
| **Grafik & Raporlama** | `fl_chart` | Klinik gelir ve tedavi kategorisi istatistik grafikleri |
| **Yerel Tercihler** | `shared_preferences` | Beni Hatırla seçeneği ve kullanıcı tercihlerinin cihazda saklanması |
| **Ortam Yönetimi** | `flutter_dotenv` / `--dart-define` | `SUPABASE_URL` ve `SUPABASE_ANON_KEY` bilgilerinin koddan ayrıştırılması |

---

## 2. Clean Layered Architecture

```mermaid
flowchart TB
    UI["Sunum Katmanı (lib/screens/, lib/widgets/)"]
    STATE["Durum Yönetimi Katmanı (lib/providers/ — Riverpod)"]
    REPO["Veri Erişim & Servis Katmanı (lib/repositories/, lib/services/)"]
    MODEL["Değişmez Veri Modelleri (lib/models/)"]
    BACKEND["Supabase Bulut Backend (Auth, PostgreSQL + RLS, RPC, Realtime)"]

    UI --> STATE
    STATE --> REPO
    REPO --> MODEL
    REPO --> BACKEND
    BACKEND -. "Canlı Bildirim Akışı (Realtime)" .-> REPO
```

### Mimari Kurallar
1. **UI Katmanı (`screens/`, `widgets/`):** Asla doğrudan `Supabase.instance.client` çağırmaz; yalnızca Riverpod provider'larını dinler.
2. **State Katmanı (`providers/`):** `AsyncValue<T>` ile loading/error/data yaşam döngüsünü yönetir.
3. **Repository Katmanı (`repositories/`):** Tüm PostgREST, RPC ve Realtime sorgularını kapsüller, hataları `ErrorMapper` ile Türkçe `AppException` tipine çevirir.
4. **Model Katmanı (`models/`):** `fromJson`, `toJson`, `copyWith` içeren değişmez (immutable) Dart sınıflarıdır.

---

## 3. Klasör Yapısı

```text
DentaPlan/
├── docs/
│   ├── 01-project-overview.md
│   ├── 02-functional-requirements.md
│   ├── 03-technical-architecture.md
│   ├── 04-database-design.md
│   ├── 05-ui-ux-guidelines.md
│   ├── 06-authentication-authorization.md
│   ├── modules/
│   └── prompts/
├── supabase/
│   ├── 01_schema.sql
│   ├── 02_triggers_functions.sql
│   ├── 03_rls_policies.sql
│   ├── 04_seed_data.sql
│   └── README.md
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/
│   │   ├── config/
│   │   ├── constants/
│   │   ├── errors/
│   │   ├── router/
│   │   ├── theme/
│   │   └── utils/
│   ├── models/
│   ├── services/
│   ├── repositories/
│   ├── providers/
│   ├── screens/
│   └── widgets/
├── test/
├── .env.example
├── pubspec.yaml
└── README.md
```

---

## 4. Hata Yönetimi ve Kodlama Standartları

- **Standart Hata Sınıfları:** `AppException`, `AuthAppException`, `PermissionDeniedException` (PostgreSQL `42501`), `DuplicateRecordException` (`23505`), `ValidationException`, `NetworkException`, `NotFoundException`.
- **Null Safety:** Tam sound null safety; gereksiz `!` kullanımından kaçınılır.
- **Statik Analiz:** `flutter_lints` aktif; `flutter analyze` sıfır hata (0 errors) vermelidir.
- **İsimlendirme:** Dosyalar `snake_case.dart`, sınıflar/enum'lar `PascalCase`, değişken/metotlar `camelCase`, veritabanı kolonları `snake_case`.
