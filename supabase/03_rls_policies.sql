-- ============================================================================
-- DentaPlan — 03_rls_policies.sql
-- Server-Side Multi-Role Row Level Security (RLS) on ALL 19 Tables
-- ============================================================================

-- Enable RLS on all 19 tables
ALTER TABLE public.roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.role_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clinics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.dentist_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.patient_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.treatment_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.procedures ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tooth_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.treatment_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.treatment_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.session_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_installments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- 1-3. roles, permissions, role_permissions
CREATE POLICY "roles_read_authenticated" ON public.roles
  FOR SELECT TO authenticated USING (true);
CREATE POLICY "roles_admin_write" ON public.roles
  FOR ALL TO authenticated USING (public.current_user_role() = 'admin') WITH CHECK (public.current_user_role() = 'admin');

CREATE POLICY "permissions_read_authenticated" ON public.permissions
  FOR SELECT TO authenticated USING (true);
CREATE POLICY "permissions_admin_write" ON public.permissions
  FOR ALL TO authenticated USING (public.current_user_role() = 'admin') WITH CHECK (public.current_user_role() = 'admin');

CREATE POLICY "role_permissions_read_authenticated" ON public.role_permissions
  FOR SELECT TO authenticated USING (true);
CREATE POLICY "role_permissions_admin_write" ON public.role_permissions
  FOR ALL TO authenticated USING (public.current_user_role() = 'admin') WITH CHECK (public.current_user_role() = 'admin');

-- 4. clinics
CREATE POLICY "clinics_read_all" ON public.clinics
  FOR SELECT TO authenticated USING (is_active = true OR public.current_user_role() IN ('admin', 'secretary'));
CREATE POLICY "clinics_admin_write" ON public.clinics
  FOR ALL TO authenticated USING (public.current_user_role() = 'admin') WITH CHECK (public.current_user_role() = 'admin');

-- 5. users
CREATE POLICY "users_read_authenticated" ON public.users
  FOR SELECT TO authenticated USING (true);
CREATE POLICY "users_update_self_or_admin" ON public.users
  FOR UPDATE TO authenticated
  USING (id = auth.uid() OR public.current_user_role() = 'admin')
  WITH CHECK (id = auth.uid() OR public.current_user_role() = 'admin');

-- 6. dentist_profiles
CREATE POLICY "dentist_profiles_read_all" ON public.dentist_profiles
  FOR SELECT TO authenticated USING (true);
CREATE POLICY "dentist_profiles_update_self_or_admin" ON public.dentist_profiles
  FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.current_user_role() IN ('admin', 'secretary'))
  WITH CHECK (user_id = auth.uid() OR public.current_user_role() IN ('admin', 'secretary'));

-- 7. patient_profiles
CREATE POLICY "patient_profiles_read" ON public.patient_profiles
  FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.current_user_role() IN ('dentist', 'secretary', 'admin'));
CREATE POLICY "patient_profiles_write_self_or_admin" ON public.patient_profiles
  FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.current_user_role() = 'admin')
  WITH CHECK (user_id = auth.uid() OR public.current_user_role() = 'admin');

-- 8-9. treatment_categories & procedures
CREATE POLICY "categories_read_all" ON public.treatment_categories
  FOR SELECT TO authenticated USING (is_active = true OR public.current_user_role() = 'admin');
CREATE POLICY "categories_admin_write" ON public.treatment_categories
  FOR ALL TO authenticated USING (public.current_user_role() = 'admin') WITH CHECK (public.current_user_role() = 'admin');

CREATE POLICY "procedures_read_all" ON public.procedures
  FOR SELECT TO authenticated USING (is_active = true OR public.current_user_role() = 'admin');
CREATE POLICY "procedures_admin_write" ON public.procedures
  FOR ALL TO authenticated USING (public.current_user_role() = 'admin') WITH CHECK (public.current_user_role() = 'admin');

-- 10. tooth_records (Odontogram)
CREATE POLICY "tooth_records_read" ON public.tooth_records
  FOR SELECT TO authenticated
  USING (patient_id = auth.uid() OR public.current_user_role() IN ('dentist', 'secretary', 'admin'));
CREATE POLICY "tooth_records_dentist_admin_write" ON public.tooth_records
  FOR ALL TO authenticated
  USING (public.is_active_user() AND public.has_permission('odontogram:update'))
  WITH CHECK (public.is_active_user() AND public.has_permission('odontogram:update'));

-- 11. treatment_plans
CREATE POLICY "treatment_plans_read" ON public.treatment_plans
  FOR SELECT TO authenticated
  USING (
    patient_id = auth.uid()
    OR dentist_id = auth.uid()
    OR (
      public.current_user_role() IN ('secretary', 'admin')
      AND (public.current_user_clinic_id() IS NULL OR clinic_id = public.current_user_clinic_id())
    )
  );
CREATE POLICY "treatment_plans_create" ON public.treatment_plans
  FOR INSERT TO authenticated
  WITH CHECK (
    public.is_active_user()
    AND public.has_permission('treatment:create')
    AND (dentist_id = auth.uid() OR public.current_user_role() = 'admin')
  );
CREATE POLICY "treatment_plans_update" ON public.treatment_plans
  FOR UPDATE TO authenticated
  USING (
    dentist_id = auth.uid()
    OR patient_id = auth.uid()
    OR public.current_user_role() = 'admin'
  )
  WITH CHECK (
    dentist_id = auth.uid()
    OR patient_id = auth.uid()
    OR public.current_user_role() = 'admin'
  );
CREATE POLICY "treatment_plans_delete_admin" ON public.treatment_plans
  FOR DELETE TO authenticated
  USING (public.current_user_role() = 'admin' OR (dentist_id = auth.uid() AND status = 'draft'));

-- 12. treatment_items
CREATE POLICY "treatment_items_read" ON public.treatment_items
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.treatment_plans tp
      WHERE tp.id = plan_id
        AND (
          tp.patient_id = auth.uid()
          OR tp.dentist_id = auth.uid()
          OR (
            public.current_user_role() IN ('secretary', 'admin')
            AND (public.current_user_clinic_id() IS NULL OR tp.clinic_id = public.current_user_clinic_id())
          )
        )
    )
  );
CREATE POLICY "treatment_items_write" ON public.treatment_items
  FOR ALL TO authenticated
  USING (public.is_active_user() AND public.has_permission('treatment:create'))
  WITH CHECK (public.is_active_user() AND public.has_permission('treatment:create'));

-- 13. appointments
CREATE POLICY "appointments_read" ON public.appointments
  FOR SELECT TO authenticated
  USING (
    patient_id = auth.uid()
    OR dentist_id = auth.uid()
    OR (
      public.current_user_role() IN ('secretary', 'admin')
      AND (public.current_user_clinic_id() IS NULL OR clinic_id = public.current_user_clinic_id())
    )
  );
CREATE POLICY "appointments_insert" ON public.appointments
  FOR INSERT TO authenticated
  WITH CHECK (
    public.is_active_user()
    AND (
      patient_id = auth.uid()
      OR dentist_id = auth.uid()
      OR (
        public.current_user_role() IN ('secretary', 'admin')
        AND (public.current_user_clinic_id() IS NULL OR clinic_id = public.current_user_clinic_id())
      )
    )
  );
CREATE POLICY "appointments_update" ON public.appointments
  FOR UPDATE TO authenticated
  USING (
    patient_id = auth.uid()
    OR dentist_id = auth.uid()
    OR (
      public.current_user_role() IN ('secretary', 'admin')
      AND (public.current_user_clinic_id() IS NULL OR clinic_id = public.current_user_clinic_id())
    )
  )
  WITH CHECK (
    patient_id = auth.uid()
    OR dentist_id = auth.uid()
    OR (
      public.current_user_role() IN ('secretary', 'admin')
      AND (public.current_user_clinic_id() IS NULL OR clinic_id = public.current_user_clinic_id())
    )
  );

-- 14. session_notes
CREATE POLICY "session_notes_read" ON public.session_notes
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.appointments a
      WHERE a.id = appointment_id
        AND (
          a.patient_id = auth.uid()
          OR a.dentist_id = auth.uid()
          OR (
            public.current_user_role() IN ('secretary', 'admin')
            AND (public.current_user_clinic_id() IS NULL OR a.clinic_id = public.current_user_clinic_id())
          )
        )
    )
  );
CREATE POLICY "session_notes_write" ON public.session_notes
  FOR INSERT TO authenticated
  WITH CHECK (
    public.is_active_user()
    AND public.has_permission('session:write_note')
    AND (dentist_id = auth.uid() OR public.current_user_role() = 'admin')
  );

-- 15-16. payment_plans & payment_installments (writes enforced via atomic RPCs)
CREATE POLICY "payment_plans_read" ON public.payment_plans
  FOR SELECT TO authenticated
  USING (
    patient_id = auth.uid()
    OR public.current_user_role() = 'dentist'
    OR (
      public.current_user_role() IN ('secretary', 'admin')
      AND (public.current_user_clinic_id() IS NULL OR clinic_id = public.current_user_clinic_id())
    )
  );

CREATE POLICY "payment_installments_read" ON public.payment_installments
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.payment_plans pp
      WHERE pp.id = payment_plan_id
        AND (
          pp.patient_id = auth.uid()
          OR public.current_user_role() = 'dentist'
          OR (
            public.current_user_role() IN ('secretary', 'admin')
            AND (public.current_user_clinic_id() IS NULL OR pp.clinic_id = public.current_user_clinic_id())
          )
        )
    )
  );

-- 17. notifications
CREATE POLICY "notifications_read_own" ON public.notifications
  FOR SELECT TO authenticated USING (user_id = auth.uid());
CREATE POLICY "notifications_update_own" ON public.notifications
  FOR UPDATE TO authenticated USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());
CREATE POLICY "notifications_insert_authenticated" ON public.notifications
  FOR INSERT TO authenticated WITH CHECK (public.is_active_user());

-- 18. reviews
CREATE POLICY "reviews_read_all" ON public.reviews
  FOR SELECT TO authenticated USING (true);
CREATE POLICY "reviews_insert_completed_patient" ON public.reviews
  FOR INSERT TO authenticated
  WITH CHECK (
    public.is_active_user()
    AND patient_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.appointments a
      WHERE a.id = appointment_id
        AND a.patient_id = auth.uid()
        AND a.dentist_id = dentist_id
        AND a.status = 'completed'
    )
  );
CREATE POLICY "reviews_update_own" ON public.reviews
  FOR UPDATE TO authenticated
  USING (public.is_active_user() AND patient_id = auth.uid())
  WITH CHECK (public.is_active_user() AND patient_id = auth.uid());

-- 19. audit_logs (append-only, strictly readable by secretary & admin)
CREATE POLICY "audit_logs_read_managers" ON public.audit_logs
  FOR SELECT TO authenticated
  USING (
    (
      public.current_user_role() = 'admin'
      AND (
        public.current_user_clinic_id() IS NULL
        OR actor_id = auth.uid()
        OR EXISTS (
          SELECT 1 FROM public.users u
          WHERE u.id = actor_id AND u.clinic_id = public.current_user_clinic_id()
        )
      )
    )
    OR (public.current_user_role() = 'secretary' AND actor_id = auth.uid())
  );
