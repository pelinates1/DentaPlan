-- ============================================================================
-- DentaPlan — 01_schema.sql
-- 19 Relational PostgreSQL Tables, Integrity Constraints, Indexes & Realtime
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. roles
CREATE TABLE IF NOT EXISTS public.roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(30) NOT NULL UNIQUE,
  name VARCHAR(60) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  priority INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 2. permissions
CREATE TABLE IF NOT EXISTS public.permissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(60) NOT NULL UNIQUE,
  module VARCHAR(40) NOT NULL,
  description TEXT NOT NULL DEFAULT ''
);

-- 3. role_permissions
CREATE TABLE IF NOT EXISTS public.role_permissions (
  role_id UUID NOT NULL REFERENCES public.roles(id) ON DELETE CASCADE,
  permission_id UUID NOT NULL REFERENCES public.permissions(id) ON DELETE CASCADE,
  assigned_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (role_id, permission_id)
);

-- 4. clinics (created before users so users.clinic_id can reference it)
CREATE TABLE IF NOT EXISTS public.clinics (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(120) NOT NULL UNIQUE,
  city VARCHAR(60) NOT NULL,
  district VARCHAR(80) NOT NULL DEFAULT '',
  address TEXT NOT NULL DEFAULT '',
  phone VARCHAR(30) NOT NULL DEFAULT '',
  working_hours VARCHAR(120) NOT NULL DEFAULT 'Pzt-Cmt 09:00 - 18:00',
  rating_avg NUMERIC(3,2) NOT NULL DEFAULT 0.00 CHECK (rating_avg >= 0 AND rating_avg <= 5),
  rating_count INT NOT NULL DEFAULT 0 CHECK (rating_count >= 0),
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 5. users (1:1 with auth.users)
CREATE TABLE IF NOT EXISTS public.users (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email VARCHAR(160) NOT NULL UNIQUE,
  full_name VARCHAR(120) NOT NULL,
  phone VARCHAR(30) NOT NULL DEFAULT '',
  avatar_url TEXT NOT NULL DEFAULT '',
  role_id UUID NOT NULL REFERENCES public.roles(id),
  clinic_id UUID REFERENCES public.clinics(id) ON DELETE SET NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'active'
    CHECK (status IN ('active', 'suspended', 'banned')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 6. dentist_profiles
CREATE TABLE IF NOT EXISTS public.dentist_profiles (
  user_id UUID PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
  clinic_id UUID REFERENCES public.clinics(id) ON DELETE SET NULL,
  specialty VARCHAR(80) NOT NULL DEFAULT 'Genel Diş Hekimliği',
  license_number VARCHAR(50) UNIQUE,
  bio TEXT NOT NULL DEFAULT '',
  experience_years INT NOT NULL DEFAULT 1 CHECK (experience_years >= 0 AND experience_years <= 60),
  rating_avg NUMERIC(3,2) NOT NULL DEFAULT 0.00 CHECK (rating_avg >= 0 AND rating_avg <= 5),
  rating_count INT NOT NULL DEFAULT 0 CHECK (rating_count >= 0),
  working_days VARCHAR(120) NOT NULL DEFAULT 'Pazartesi - Cuma',
  is_accepting_patients BOOLEAN NOT NULL DEFAULT true,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 7. patient_profiles
CREATE TABLE IF NOT EXISTS public.patient_profiles (
  user_id UUID PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
  birth_date DATE,
  blood_type VARCHAR(10) NOT NULL DEFAULT '',
  allergies TEXT NOT NULL DEFAULT '',
  chronic_conditions TEXT NOT NULL DEFAULT '',
  emergency_contact_name VARCHAR(120) NOT NULL DEFAULT '',
  emergency_contact_phone VARCHAR(30) NOT NULL DEFAULT '',
  notes TEXT NOT NULL DEFAULT '',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 8. treatment_categories
CREATE TABLE IF NOT EXISTS public.treatment_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(80) NOT NULL UNIQUE,
  slug VARCHAR(80) NOT NULL UNIQUE,
  icon_name VARCHAR(50) NOT NULL DEFAULT 'medical_services',
  color_hex VARCHAR(10) NOT NULL DEFAULT '#0F766E',
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 9. procedures
CREATE TABLE IF NOT EXISTS public.procedures (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id UUID NOT NULL REFERENCES public.treatment_categories(id) ON DELETE RESTRICT,
  code VARCHAR(30) NOT NULL UNIQUE,
  name VARCHAR(120) NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  default_price NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (default_price >= 0),
  estimated_minutes INT NOT NULL DEFAULT 30 CHECK (estimated_minutes >= 10 AND estimated_minutes <= 360),
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 10. tooth_records (FDI 32 permanent teeth)
CREATE TABLE IF NOT EXISTS public.tooth_records (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  tooth_number INT NOT NULL CHECK (
    (tooth_number BETWEEN 11 AND 18) OR
    (tooth_number BETWEEN 21 AND 28) OR
    (tooth_number BETWEEN 31 AND 38) OR
    (tooth_number BETWEEN 41 AND 48)
  ),
  status VARCHAR(20) NOT NULL DEFAULT 'healthy'
    CHECK (status IN ('healthy', 'caries', 'filling', 'root_canal', 'crown', 'implant', 'missing', 'planned')),
  notes TEXT NOT NULL DEFAULT '',
  updated_by UUID REFERENCES public.users(id) ON DELETE SET NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (patient_id, tooth_number)
);

-- 11. treatment_plans
CREATE TABLE IF NOT EXISTS public.treatment_plans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  dentist_id UUID NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  clinic_id UUID NOT NULL REFERENCES public.clinics(id) ON DELETE RESTRICT,
  title VARCHAR(140) NOT NULL,
  summary TEXT NOT NULL DEFAULT '',
  status VARCHAR(20) NOT NULL DEFAULT 'proposed'
    CHECK (status IN ('draft', 'proposed', 'approved', 'in_progress', 'completed', 'cancelled')),
  total_cost NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (total_cost >= 0),
  completed_items_count INT NOT NULL DEFAULT 0 CHECK (completed_items_count >= 0),
  total_items_count INT NOT NULL DEFAULT 0 CHECK (total_items_count >= 0),
  approved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (patient_id <> dentist_id)
);

-- 12. treatment_items
CREATE TABLE IF NOT EXISTS public.treatment_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  plan_id UUID NOT NULL REFERENCES public.treatment_plans(id) ON DELETE CASCADE,
  procedure_id UUID NOT NULL REFERENCES public.procedures(id) ON DELETE RESTRICT,
  tooth_number INT CHECK (
    tooth_number IS NULL OR
    (tooth_number BETWEEN 11 AND 18) OR
    (tooth_number BETWEEN 21 AND 28) OR
    (tooth_number BETWEEN 31 AND 38) OR
    (tooth_number BETWEEN 41 AND 48)
  ),
  step_order INT NOT NULL DEFAULT 1 CHECK (step_order >= 1),
  unit_price NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (unit_price >= 0),
  status VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'in_progress', 'completed', 'skipped')),
  dentist_note TEXT NOT NULL DEFAULT '',
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 13. appointments
CREATE TABLE IF NOT EXISTS public.appointments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  dentist_id UUID NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  clinic_id UUID NOT NULL REFERENCES public.clinics(id) ON DELETE RESTRICT,
  treatment_plan_id UUID REFERENCES public.treatment_plans(id) ON DELETE SET NULL,
  treatment_item_id UUID REFERENCES public.treatment_items(id) ON DELETE SET NULL,
  scheduled_at TIMESTAMPTZ NOT NULL,
  duration_minutes INT NOT NULL DEFAULT 30 CHECK (duration_minutes >= 15 AND duration_minutes <= 240),
  reason VARCHAR(240) NOT NULL DEFAULT '',
  status VARCHAR(20) NOT NULL DEFAULT 'requested'
    CHECK (status IN ('requested', 'confirmed', 'completed', 'cancelled', 'no_show')),
  cancellation_reason TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (patient_id <> dentist_id)
);

-- 14. session_notes
CREATE TABLE IF NOT EXISTS public.session_notes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  appointment_id UUID NOT NULL REFERENCES public.appointments(id) ON DELETE CASCADE,
  dentist_id UUID NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  clinical_summary TEXT NOT NULL,
  prescription_note TEXT NOT NULL DEFAULT '',
  post_care_instructions TEXT NOT NULL DEFAULT '',
  next_visit_recommendation VARCHAR(200) NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 15. payment_plans
CREATE TABLE IF NOT EXISTS public.payment_plans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  treatment_plan_id UUID NOT NULL UNIQUE REFERENCES public.treatment_plans(id) ON DELETE CASCADE,
  patient_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  clinic_id UUID NOT NULL REFERENCES public.clinics(id) ON DELETE RESTRICT,
  total_amount NUMERIC(10,2) NOT NULL CHECK (total_amount >= 0),
  paid_amount NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (paid_amount >= 0),
  installment_count INT NOT NULL DEFAULT 1 CHECK (installment_count BETWEEN 1 AND 24),
  status VARCHAR(20) NOT NULL DEFAULT 'active'
    CHECK (status IN ('active', 'completed', 'overdue', 'cancelled')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 16. payment_installments
CREATE TABLE IF NOT EXISTS public.payment_installments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  payment_plan_id UUID NOT NULL REFERENCES public.payment_plans(id) ON DELETE CASCADE,
  installment_number INT NOT NULL CHECK (installment_number >= 1),
  due_date DATE NOT NULL,
  amount NUMERIC(10,2) NOT NULL CHECK (amount >= 0),
  paid_amount NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (paid_amount >= 0),
  payment_method VARCHAR(20) CHECK (payment_method IS NULL OR payment_method IN ('cash', 'card', 'bank_transfer', 'online')),
  status VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'paid', 'overdue')),
  paid_at TIMESTAMPTZ,
  recorded_by UUID REFERENCES public.users(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (payment_plan_id, installment_number)
);

-- 17. notifications
CREATE TABLE IF NOT EXISTS public.notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  type VARCHAR(30) NOT NULL
    CHECK (type IN ('appointment', 'treatment_plan', 'session_note', 'payment', 'review', 'system')),
  title VARCHAR(140) NOT NULL,
  body TEXT NOT NULL,
  related_entity_id UUID,
  is_read BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 18. reviews
CREATE TABLE IF NOT EXISTS public.reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  appointment_id UUID NOT NULL UNIQUE REFERENCES public.appointments(id) ON DELETE CASCADE,
  patient_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  dentist_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  clinic_id UUID REFERENCES public.clinics(id) ON DELETE CASCADE,
  rating INT CHECK (rating IS NULL OR rating BETWEEN 1 AND 5),
  clinic_rating INT CHECK (clinic_rating IS NULL OR clinic_rating BETWEEN 1 AND 5),
  comment TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (patient_id <> dentist_id),
  CHECK (rating IS NOT NULL OR clinic_rating IS NOT NULL)
);

-- 19. audit_logs
CREATE TABLE IF NOT EXISTS public.audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
  action VARCHAR(80) NOT NULL,
  entity_type VARCHAR(40) NOT NULL,
  entity_id UUID,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================================================
-- Performance Indexes
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_users_role_id ON public.users(role_id);
CREATE INDEX IF NOT EXISTS idx_users_clinic_id ON public.users(clinic_id);
CREATE INDEX IF NOT EXISTS idx_procedures_category ON public.procedures(category_id);
CREATE INDEX IF NOT EXISTS idx_tooth_records_patient ON public.tooth_records(patient_id);
CREATE INDEX IF NOT EXISTS idx_treatment_plans_patient ON public.treatment_plans(patient_id, status);
CREATE INDEX IF NOT EXISTS idx_treatment_plans_dentist ON public.treatment_plans(dentist_id, status);
CREATE INDEX IF NOT EXISTS idx_treatment_items_plan ON public.treatment_items(plan_id, step_order);
CREATE INDEX IF NOT EXISTS idx_appointments_patient ON public.appointments(patient_id, scheduled_at DESC);
CREATE INDEX IF NOT EXISTS idx_appointments_dentist ON public.appointments(dentist_id, scheduled_at DESC);
CREATE INDEX IF NOT EXISTS idx_appointments_clinic ON public.appointments(clinic_id, scheduled_at DESC);
CREATE INDEX IF NOT EXISTS idx_session_notes_appointment ON public.session_notes(appointment_id);
CREATE INDEX IF NOT EXISTS idx_payment_plans_patient ON public.payment_plans(patient_id);
CREATE INDEX IF NOT EXISTS idx_payment_installments_plan ON public.payment_installments(payment_plan_id, due_date);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON public.notifications(user_id, is_read, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_reviews_dentist ON public.reviews(dentist_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created ON public.audit_logs(created_at DESC);

-- Enable Realtime on notifications
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND tablename = 'notifications'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
  END IF;
END $$;
