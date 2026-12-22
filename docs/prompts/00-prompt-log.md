# 00 — PDD Prompt İzlenebilirlik Günlüğü (DentaPlan)

Bu dosya, **DentaPlan** projesinde PDD (Prompt Driven Development) yaklaşımı gereği her geliştirme aşamasında oluşturulan prompt dokümanlarını, üretilen çıktıları ve doğrulama sonuçlarını adım adım kayıt altına alır.

> Her yeni özellik geliştirildikçe ilgili modül spesifikasyonu (`docs/modules/`) ve prompt dosyası (`docs/prompts/`) projeye eklenir, aşağıdaki tablo güncellenir.

---

## Geliştirme Aşamaları ve Prompt Takip Tablosu

| Aşama | Prompt ID | Kapsam / Modül | Referans Dokümanlar | Durum |
|---|---|---|---|---|
| **Faz 1** | — | Temel Analiz, Mimari, 19 Tablo Tasarımı, 20 Ekran ve 4 Rol Güvenlik Dokümantasyonu | `docs/01` – `docs/06` | Tamamlandı |
| **Faz 2** | **P-01** | 19 Tabloluk PostgreSQL Şeması, Trigger, RPC, RLS ve Seed SQL (`01-database-implementation.md`) | `04`, `06` | Tamamlandı |
| **Faz 3** | **P-02** | Flutter Proje İskeleti, Tema, Core Altyapı, Auth (S01–S03) ve 4 Rol Koruması | `03`, `05`, `06` | Planlandı |
| **Faz 4** | **P-03** | Dashboard (S04), Keşfet (S05–S06), Profil & Tıbbi Özgeçmiş (S16) ve Ayarlar (S18) | `02`, `05` | Planlandı |
| **Faz 5** | **P-04** | İnteraktif 32 Dişlik FDI Odontogram (S13) ve Tedavi Planları (S10–S12) | `02`, `04` | Planlandı |
| **Faz 6** | **P-05** | Randevular (S07–S09) ve İşlem Sonrası Bakım Talimatlı Seans Notları | `02`, `04` | Planlandı |
| **Faz 7** | **P-06** | Sekreter Ödeme/Taksit Tahsilatı (S14), Canlı Bildirimler (S15) ve Değerlendirmeler (S17) | `02`, `06` | Planlandı |
| **Faz 8** | **P-07** | Klinik Analitik (`fl_chart`, S19), Klinik Müdürü Personel/Rol Paneli (S20) ve Testler | Tümü | Planlandı |
