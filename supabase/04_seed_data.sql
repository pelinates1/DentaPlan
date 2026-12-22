-- ============================================================================
-- DentaPlan — 04_seed_data.sql
-- Idempotent Seed Data: Roles, Permissions, Clinics, Categories & Procedures
-- ============================================================================

-- 1. Roles (4 Multi-Role RBAC roles)
INSERT INTO public.roles (code, name, description, priority) VALUES
  ('admin', 'Klinik Müdürü', 'Tüm sistem, personel ekleme/pasife alma, yetki matrisi, klinikler ve raporlar üzerinde tam yetki', 100),
  ('secretary', 'Sekreter', 'Ön büro, randevu onaylama, hasta taksit tahsilatı (borç düşme) ve klinik özet raporları', 60),
  ('dentist', 'Diş Hekimi', 'Diş şeması, tedavi planı oluşturma, randevu tamamlama ve seans bakım notları', 40),
  ('patient', 'Hasta', 'Klinik/hekim keşfi, randevu talebi, tedavi planı onayı, ödeme ve seans takibi', 10)
ON CONFLICT (code) DO NOTHING;

-- 2. Permissions
INSERT INTO public.permissions (code, module, description) VALUES
  ('clinic:read', 'clinics', 'Klinikleri ve hekimleri görüntüle'),
  ('clinic:manage', 'clinics', 'Klinik ve işlem kataloğunu yönet'),
  ('odontogram:read', 'odontogram', 'Diş şemasını görüntüle'),
  ('odontogram:update', 'odontogram', 'Hasta diş şemasını güncelle'),
  ('treatment:read', 'treatments', 'Tedavi planlarını görüntüle'),
  ('treatment:create', 'treatments', 'Yeni tedavi planı ve kalem oluştur'),
  ('treatment:update', 'treatments', 'Tedavi kalemlerini güncelle ve tamamla'),
  ('treatment:approve', 'treatments', 'Önerilen tedavi planını onayla/reddet'),
  ('appointment:read', 'appointments', 'Randevuları görüntüle'),
  ('appointment:create', 'appointments', 'Randevu talebi oluştur'),
  ('appointment:manage', 'appointments', 'Randevu onayla, tamamla veya iptal et'),
  ('session:write_note', 'appointments', 'Seans klinik notu ve bakım talimatı yaz'),
  ('payment:read', 'payments', 'Ödeme planı ve taksitleri görüntüle'),
  ('payment:record', 'payments', 'Taksit tahsilatı kaydet ve borç düş'),
  ('review:create', 'reviews', 'Tamamlanan randevu sonrası değerlendirme yaz'),
  ('analytics:read', 'analytics', 'Klinik KPI ve gelir grafiklerini görüntüle'),
  ('audit:read', 'admin', 'Denetim kayıtlarını görüntüle'),
  ('user:manage_roles', 'admin', 'Kullanıcı rol ve hesap durumlarını yönet')
ON CONFLICT (code) DO NOTHING;

-- 3. Role -> Permission mappings
-- Admin gets ALL permissions
INSERT INTO public.role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM public.roles r CROSS JOIN public.permissions p
WHERE r.code = 'admin'
ON CONFLICT DO NOTHING;

-- Secretary (Sekreter / Danışma & Vezne)
INSERT INTO public.role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM public.roles r JOIN public.permissions p ON p.code IN (
  'clinic:read', 'odontogram:read', 'treatment:read',
  'appointment:read', 'appointment:create', 'appointment:manage',
  'payment:read', 'payment:record', 'analytics:read', 'audit:read'
) WHERE r.code = 'secretary'
ON CONFLICT DO NOTHING;

-- Dentist (Tıbbi işlemler — kasa/tahsilat yetkisi Sekreter ve Klinik Müdürü'ndedir)
INSERT INTO public.role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM public.roles r JOIN public.permissions p ON p.code IN (
  'clinic:read', 'odontogram:read', 'odontogram:update',
  'treatment:read', 'treatment:create', 'treatment:update',
  'appointment:read', 'appointment:create', 'appointment:manage', 'session:write_note',
  'payment:read'
) WHERE r.code = 'dentist'
ON CONFLICT DO NOTHING;

-- Patient
INSERT INTO public.role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM public.roles r JOIN public.permissions p ON p.code IN (
  'clinic:read', 'odontogram:read', 'treatment:read', 'treatment:approve',
  'appointment:read', 'appointment:create', 'payment:read', 'review:create'
) WHERE r.code = 'patient'
ON CONFLICT DO NOTHING;

-- 4. Sample Clinics
INSERT INTO public.clinics (name, city, district, address, phone, working_hours) VALUES
  ('DentaPlan Merkez Polikliniği', 'İstanbul', 'Kadıköy', 'Bağdat Cad. No:142 Kat:2', '0216 555 10 20', 'Pzt-Cmt 09:00 - 19:00'),
  ('DentaPlan Anadolu Ağız ve Diş Sağlığı', 'Ankara', 'Çankaya', 'Tunalı Hilmi Cad. No:88', '0312 555 30 40', 'Pzt-Cum 09:00 - 18:00')
ON CONFLICT (name) DO NOTHING;

-- 5. Treatment Categories (6 Dental Specialties)
INSERT INTO public.treatment_categories (name, slug, icon_name, color_hex) VALUES
  ('Muayene & Teşhis', 'muayene-teshis', 'search', '#0284C7'),
  ('Restoratif (Dolgu)', 'restoratif', 'healing', '#0F766E'),
  ('Endodonti (Kanal)', 'endodonti', 'science', '#EA580C'),
  ('İmplantoloji & Cerrahi', 'implant-cerrahi', 'medical_services', '#059669'),
  ('Ortodonti (Tel / Plak)', 'ortodonti', 'grid_on', '#7C3AED'),
  ('Estetik & Protez', 'estetik-protez', 'auto_awesome', '#D97706')
ON CONFLICT (slug) DO NOTHING;

-- 6. Dental Procedures Catalog (18 standard procedures)
INSERT INTO public.procedures (category_id, code, name, description, default_price, estimated_minutes)
SELECT c.id, v.code, v.name, v.description, v.price, v.mins
FROM (VALUES
  ('muayene-teshis', 'D-010', 'Genel Diş Muayenesi & Planlama', 'Ağız içi muayene ve tedavi planı oluşturulması', 600.00, 30),
  ('muayene-teshis', 'D-011', 'Panoramik Röntgen Değerlendirmesi', 'Tüm çene ve kök yapısının radyografik analizi', 750.00, 20),
  ('muayene-teshis', 'D-012', 'Diş Taşı Temizliği (Detertraj)', 'Ultrasonik diş taşı temizliği ve polisaj', 1500.00, 40),
  ('restoratif', 'D-101', 'Kompozit Estetik Dolgu (Tek Yüz)', 'Diş renginde ışıkla sertleşen dolgu uygulaması', 1800.00, 45),
  ('restoratif', 'D-102', 'Kompozit Estetik Dolgu (Çok Yüz)', 'Geniş çürük restorasyonu', 2400.00, 60),
  ('restoratif', 'D-103', 'Fissür Örtücü / Koruyucu Uygulama', 'Çürük önleyici koruyucu tabaka', 1100.00, 30),
  ('endodonti', 'D-201', 'Kanal Tedavisi (Tek Kanallı)', 'Ön/küçük azı dişi kök kanal tedavisi', 3500.00, 60),
  ('endodonti', 'D-202', 'Kanal Tedavisi (Çok Kanallı)', 'Büyük azı dişi kök kanal tedavisi', 4800.00, 90),
  ('endodonti', 'D-203', 'Kanal Yenileme (Retreatment)', 'Eski kanal dolgusunun yenilenmesi', 5500.00, 90),
  ('implant-cerrahi', 'D-301', 'Basit Diş Çekimi', 'Lokal anestezi altında standart diş çekimi', 1400.00, 30),
  ('implant-cerrahi', 'D-302', 'Gömülü 20 Yaş Diş Cerrahisi', 'Cerrahi yaklaşımla gömülü diş çekimi', 4500.00, 60),
  ('implant-cerrahi', 'D-303', 'Dental İmplant Uygulaması', 'Titanyum implant yerleştirme (cerrahi aşama)', 16000.00, 75),
  ('ortodonti', 'D-401', 'Metal Braket Ortodonti Başlangıcı', 'Sabit metal diş teli kurulumu', 28000.00, 90),
  ('ortodonti', 'D-402', 'Şeffaf Plak (Aligner) Tedavisi', 'Dijital ölçülü şeffaf plak planlaması', 42000.00, 60),
  ('ortodonti', 'D-403', 'Aylık Ortodonti Kontrol Seansı', 'Tel sıkma / plak ilerleme kontrolü', 1200.00, 30),
  ('estetik-protez', 'D-501', 'Zirkonyum Kaplama (Kuron)', 'Tek diş estetik zirkonyum kron', 7500.00, 60),
  ('estetik-protez', 'D-502', 'Porselen Lamina (Yaprak Porselen)', 'Ön diş estetik lamina uygulaması', 9500.00, 60),
  ('estetik-protez', 'D-503', 'Ofis Tipi Diş Beyazlatma (Bleaching)', 'Lazer/LED destekli klinik beyazlatma seansı', 5000.00, 60)
) AS v(cat_slug, code, name, description, price, mins)
JOIN public.treatment_categories c ON c.slug = v.cat_slug
ON CONFLICT (code) DO NOTHING;
