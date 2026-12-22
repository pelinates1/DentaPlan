# DentaPlan Veritabanı Kurulum Kılavuzu (Supabase / PostgreSQL)

Bu dizin, DentaPlan mobil uygulamasının **19 ilişkisel tablosunu**, veri bütünlüğü trigger'larını, atomik iş kuralı RPC fonksiyonlarını, **Row Level Security (RLS)** politikalarını ve başlangıç verilerini içerir.

## 1. SQL Betiklerinin Çalıştırılma Sırası

Supabase **SQL Editor** üzerinde aşağıdaki 4 dosya sırasıyla çalıştırılmalıdır:

1. `01_schema.sql` — 19 ilişkisel tablo, PK/FK/UNIQUE/CHECK kısıtları, indeksler ve Realtime bildirimi
2. `04_seed_data.sql` — 4 rol (`admin`, `secretary`, `dentist`, `patient`), yetkiler, 2 klinik, 6 kategori ve 18 standart diş işlemi *(Kayıt trigger'ından önce rollerin mevcut olması için önce çalıştırılır)*
3. `02_triggers_functions.sql` — Otomatik kayıt trigger'ı, yetki yükseltme koruması, toplam/puan hesaplama trigger'ları ve güvenli RPC'ler
4. `03_rls_policies.sql` — 19 tablonun tamamında sunucu tarafı rol ve sahiplik yetkilendirme politikaları

## 2. İlk Klinik Müdürü (Admin) Hesabının Atanması

Güvenlik politikası gereği dışarıdan yapılan ilk kayıtlar `patient` rolünde başlar. İlk **Klinik Müdürü (`admin`)** hesabını tanımlamak için SQL Editor üzerinden aşağıdaki sorgu bir kez çalıştırılır:

```sql
UPDATE public.users
SET role_id = (SELECT id FROM public.roles WHERE code = 'admin')
WHERE email = 'mudur@admin.dentaplan.com';
```

Bu işlemin ardından yeni Diş Hekimi (`@dr.dentaplan.com`) ve Sekreter (`@sekreter.dentaplan.com`) hesapları doğrudan uygulama içindeki **Klinik Müdürü Yönetim Paneli** üzerinden oluşturulabilir.

## 3. Ortam Değişkenleri

Proje kökündeki `.env.example` dosyasını referans alarak kendi `SUPABASE_URL` ve `SUPABASE_ANON_KEY` değerlerinizi `assets/env/supabase.env` dosyasına tanımlayın veya `--dart-define` parametreleri ile uygulamaya aktarın.
