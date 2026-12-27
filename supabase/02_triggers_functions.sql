-- ============================================================================
-- DentaPlan — 02_triggers_functions.sql
-- RBAC Helper Functions, Integrity Triggers & Atomic Business RPCs
-- ============================================================================

-- 1. Helper: current user's role code
CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT r.code
  FROM public.users u
  JOIN public.roles r ON r.id = u.role_id
  WHERE u.id = auth.uid();
$$;

-- 2. Helper: current user's clinic_id
CREATE OR REPLACE FUNCTION public.current_user_clinic_id()
RETURNS UUID
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT u.clinic_id FROM public.users u WHERE u.id = auth.uid();
$$;

-- 3. Helper: check active account status
CREATE OR REPLACE FUNCTION public.is_active_user()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.users u
    WHERE u.id = auth.uid() AND u.status = 'active'
  );
$$;

-- 4. Helper: check RBAC permission
CREATE OR REPLACE FUNCTION public.has_permission(perm_code TEXT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.users u
    JOIN public.role_permissions rp ON rp.role_id = u.role_id
    JOIN public.permissions p ON p.id = rp.permission_id
    WHERE u.id = auth.uid()
      AND u.status = 'active'
      AND p.code = perm_code
  );
$$;

-- 5. Trigger: create public.users & patient_profiles automatically on auth signup
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_patient_role_id UUID;
  v_full_name TEXT;
  v_phone TEXT;
BEGIN
  SELECT id INTO v_patient_role_id FROM public.roles WHERE code = 'patient' LIMIT 1;
  IF v_patient_role_id IS NULL THEN
    RAISE EXCEPTION 'Default patient role not seeded yet. Run 04_seed_data.sql first.';
  END IF;

  v_full_name := COALESCE(NULLIF(trim(NEW.raw_user_meta_data ->> 'full_name'), ''), split_part(NEW.email, '@', 1));
  v_phone := COALESCE(trim(NEW.raw_user_meta_data ->> 'phone'), '');

  INSERT INTO public.users (id, email, full_name, phone, role_id, status)
  VALUES (NEW.id, NEW.email, v_full_name, v_phone, v_patient_role_id, 'active')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.patient_profiles (user_id)
  VALUES (NEW.id)
  ON CONFLICT (user_id) DO NOTHING;

  INSERT INTO public.notifications (user_id, type, title, body)
  VALUES (
    NEW.id,
    'system',
    'DentaPlan''e Hoş Geldiniz!',
    'Diş hekimlerimizi keşfedebilir, randevu oluşturabilir ve tedavi süreçlerinizi buradan takip edebilirsiniz.'
  );

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

-- 6. Trigger: prevent non-admin users from altering role_id, status, or clinic_id
CREATE OR REPLACE FUNCTION public.prevent_privilege_escalation()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND public.current_user_role() <> 'admin' THEN
    IF NEW.role_id IS DISTINCT FROM OLD.role_id
       OR NEW.status IS DISTINCT FROM OLD.status
       OR NEW.clinic_id IS DISTINCT FROM OLD.clinic_id THEN
      RAISE EXCEPTION 'Yetkisiz işlem: Rol, klinik veya hesap durumu yalnızca Admin tarafından değiştirilebilir.'
        USING ERRCODE = '42501';
    END IF;
  END IF;
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_prevent_privilege_escalation ON public.users;
CREATE TRIGGER trg_prevent_privilege_escalation
BEFORE UPDATE ON public.users
FOR EACH ROW EXECUTE FUNCTION public.prevent_privilege_escalation();

-- 7. Trigger: keep treatment_plans total_cost and counts synced with treatment_items
CREATE OR REPLACE FUNCTION public.sync_treatment_plan_totals()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_plan_id UUID;
BEGIN
  v_plan_id := COALESCE(NEW.plan_id, OLD.plan_id);

  UPDATE public.treatment_plans
  SET
    total_cost = COALESCE((SELECT SUM(unit_price) FROM public.treatment_items WHERE plan_id = v_plan_id AND status <> 'skipped'), 0),
    total_items_count = (SELECT COUNT(*) FROM public.treatment_items WHERE plan_id = v_plan_id AND status <> 'skipped'),
    completed_items_count = (SELECT COUNT(*) FROM public.treatment_items WHERE plan_id = v_plan_id AND status = 'completed'),
    updated_at = now()
  WHERE id = v_plan_id;

  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_treatment_plan_totals ON public.treatment_items;
CREATE TRIGGER trg_sync_treatment_plan_totals
AFTER INSERT OR UPDATE OR DELETE ON public.treatment_items
FOR EACH ROW EXECUTE FUNCTION public.sync_treatment_plan_totals();

-- 8. Trigger: recalculate dentist & clinic rating averages on review insert/update/delete
CREATE OR REPLACE FUNCTION public.update_dentist_rating_stats()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_dentist_id UUID;
  v_clinic_id UUID;
BEGIN
  v_dentist_id := COALESCE(NEW.dentist_id, OLD.dentist_id);
  v_clinic_id := COALESCE(NEW.clinic_id, OLD.clinic_id);

  IF v_dentist_id IS NOT NULL THEN
    UPDATE public.dentist_profiles
    SET
      rating_avg = COALESCE((
        SELECT ROUND(AVG(rating)::numeric, 2)
        FROM public.reviews
        WHERE dentist_id = v_dentist_id AND rating IS NOT NULL
      ), 0),
      rating_count = (
        SELECT COUNT(*)
        FROM public.reviews
        WHERE dentist_id = v_dentist_id AND rating IS NOT NULL
      ),
      updated_at = now()
    WHERE user_id = v_dentist_id;
  END IF;

  IF v_clinic_id IS NOT NULL THEN
    UPDATE public.clinics
    SET
      rating_avg = COALESCE((
        SELECT ROUND(AVG(clinic_rating)::numeric, 2)
        FROM public.reviews
        WHERE clinic_id = v_clinic_id AND clinic_rating IS NOT NULL
      ), 0),
      rating_count = (
        SELECT COUNT(*)
        FROM public.reviews
        WHERE clinic_id = v_clinic_id AND clinic_rating IS NOT NULL
      )
    WHERE id = v_clinic_id;
  END IF;

  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS trg_update_dentist_rating_stats ON public.reviews;
CREATE TRIGGER trg_update_dentist_rating_stats
AFTER INSERT OR UPDATE OR DELETE ON public.reviews
FOR EACH ROW EXECUTE FUNCTION public.update_dentist_rating_stats();

-- ============================================================================
-- Atomic Business RPCs
-- ============================================================================

-- 9. RPC: approve_treatment_plan (patient approves proposed plan + creates installments)
CREATE OR REPLACE FUNCTION public.approve_treatment_plan(
  p_plan_id UUID,
  p_installment_count INT DEFAULT 1
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_plan RECORD;
  v_payment_plan_id UUID;
  v_per_installment NUMERIC(10,2);
  v_remainder NUMERIC(10,2);
  i INT;
BEGIN
  IF p_installment_count < 1 OR p_installment_count > 12 THEN
    RAISE EXCEPTION 'Taksit sayısı 1 ile 12 arasında olmalıdır.';
  END IF;

  SELECT * INTO v_plan FROM public.treatment_plans WHERE id = p_plan_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Tedavi planı bulunamadı.';
  END IF;

  IF v_plan.patient_id <> auth.uid() AND public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'Bu tedavi planını onaylama yetkiniz yok.' USING ERRCODE = '42501';
  END IF;

  IF v_plan.status <> 'proposed' THEN
    RAISE EXCEPTION 'Yalnızca onay bekleyen tedavi planları onaylanabilir.';
  END IF;

  UPDATE public.treatment_plans
  SET status = 'in_progress', approved_at = now(), updated_at = now()
  WHERE id = p_plan_id;

  INSERT INTO public.payment_plans (treatment_plan_id, patient_id, clinic_id, total_amount, paid_amount, installment_count, status)
  VALUES (p_plan_id, v_plan.patient_id, v_plan.clinic_id, v_plan.total_cost, 0, p_installment_count, 'active')
  ON CONFLICT (treatment_plan_id) DO UPDATE
    SET installment_count = EXCLUDED.installment_count, total_amount = EXCLUDED.total_amount, updated_at = now()
  RETURNING id INTO v_payment_plan_id;

  DELETE FROM public.payment_installments WHERE payment_plan_id = v_payment_plan_id;

  v_per_installment := FLOOR((v_plan.total_cost / p_installment_count) * 100) / 100;
  v_remainder := v_plan.total_cost - (v_per_installment * p_installment_count);

  FOR i IN 1..p_installment_count LOOP
    INSERT INTO public.payment_installments (payment_plan_id, installment_number, due_date, amount, status)
    VALUES (
      v_payment_plan_id,
      i,
      (CURRENT_DATE + ((i - 1) * INTERVAL '30 days'))::date,
      CASE WHEN i = 1 THEN v_per_installment + v_remainder ELSE v_per_installment END,
      'pending'
    );
  END LOOP;

  INSERT INTO public.notifications (user_id, type, title, body, related_entity_id)
  VALUES (
    v_plan.dentist_id,
    'treatment_plan',
    'Tedavi Planı Onaylandı',
    v_plan.title || ' başlıklı tedavi planı hasta tarafından ' || p_installment_count || ' taksit ile onaylandı.',
    p_plan_id
  );

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'treatment_plan.approved',
    'treatment_plans',
    p_plan_id,
    jsonb_build_object('installment_count', p_installment_count, 'total_cost', v_plan.total_cost)
  );

  RETURN v_payment_plan_id;
END;
$$;

-- 10. RPC: complete_treatment_item (dentist/admin marks item done & updates tooth record)
CREATE OR REPLACE FUNCTION public.complete_treatment_item(
  p_item_id UUID,
  p_tooth_status TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item RECORD;
  v_plan RECORD;
  v_remaining INT;
BEGIN
  IF NOT public.has_permission('treatment:update') THEN
    RAISE EXCEPTION 'Tedavi kalemini tamamlama yetkiniz yok.' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_item FROM public.treatment_items WHERE id = p_item_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Tedavi kalemi bulunamadı.';
  END IF;

  SELECT * INTO v_plan FROM public.treatment_plans WHERE id = v_item.plan_id FOR UPDATE;
  IF v_plan.dentist_id <> auth.uid() AND public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'Yalnızca planın sorumlu diş hekimi veya Admin bu işlemi yapabilir.' USING ERRCODE = '42501';
  END IF;

  UPDATE public.treatment_items
  SET status = 'completed', completed_at = now()
  WHERE id = p_item_id;

  IF v_item.tooth_number IS NOT NULL AND p_tooth_status IS NOT NULL THEN
    INSERT INTO public.tooth_records (patient_id, tooth_number, status, notes, updated_by)
    VALUES (v_plan.patient_id, v_item.tooth_number, p_tooth_status, COALESCE(v_item.dentist_note, ''), auth.uid())
    ON CONFLICT (patient_id, tooth_number)
    DO UPDATE SET status = EXCLUDED.status, notes = EXCLUDED.notes, updated_by = auth.uid(), updated_at = now();
  END IF;

  SELECT COUNT(*) INTO v_remaining
  FROM public.treatment_items
  WHERE plan_id = v_item.plan_id AND status NOT IN ('completed', 'skipped');

  IF v_remaining = 0 THEN
    UPDATE public.treatment_plans
    SET status = 'completed', updated_at = now()
    WHERE id = v_item.plan_id;

    INSERT INTO public.notifications (user_id, type, title, body, related_entity_id)
    VALUES (
      v_plan.patient_id,
      'treatment_plan',
      'Geçmiş Olsun, Tedaviniz Sonlandı',
      v_plan.title || ' kapsamındaki tüm işlemleriniz tamamlandı. Sağlıklı gülüşler dileriz!',
      v_plan.id
    );
  ELSE
    INSERT INTO public.notifications (user_id, type, title, body, related_entity_id)
    VALUES (
      v_plan.patient_id,
      'treatment_plan',
      'Tedavi Adımı Tamamlandı',
      v_plan.title || ' planınızdaki bir işlem hekiminiz tarafından tamamlandı.',
      v_plan.id
    );
  END IF;
END;
$$;

-- 11. RPC: record_installment_payment (secretary, admin)
CREATE OR REPLACE FUNCTION public.record_installment_payment(
  p_installment_id UUID,
  p_method TEXT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_inst RECORD;
  v_plan RECORD;
  v_total_paid NUMERIC(10,2);
BEGIN
  IF NOT public.has_permission('payment:record') THEN
    RAISE EXCEPTION 'Tahsilat kaydetme yetkiniz yok.' USING ERRCODE = '42501';
  END IF;

  IF p_method NOT IN ('cash', 'card', 'bank_transfer', 'online') THEN
    RAISE EXCEPTION 'Geçersiz ödeme yöntemi.';
  END IF;

  SELECT * INTO v_inst FROM public.payment_installments WHERE id = p_installment_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Taksit kaydı bulunamadı.';
  END IF;

  IF v_inst.status = 'paid' THEN
    RAISE EXCEPTION 'Bu taksit zaten ödenmiş.';
  END IF;

  SELECT * INTO v_plan FROM public.payment_plans WHERE id = v_inst.payment_plan_id FOR UPDATE;
  IF public.current_user_role() = 'secretary' AND v_plan.clinic_id <> public.current_user_clinic_id() THEN
    RAISE EXCEPTION 'Yalnızca görevli olduğunuz kliniğin ödeme tahsilatını yapabilirsiniz.' USING ERRCODE = '42501';
  END IF;

  UPDATE public.payment_installments
  SET
    paid_amount = amount,
    payment_method = p_method,
    status = 'paid',
    paid_at = now(),
    recorded_by = auth.uid()
  WHERE id = p_installment_id;

  SELECT COALESCE(SUM(paid_amount), 0) INTO v_total_paid
  FROM public.payment_installments
  WHERE payment_plan_id = v_plan.id;

  UPDATE public.payment_plans
  SET
    paid_amount = v_total_paid,
    status = CASE WHEN v_total_paid >= total_amount THEN 'completed' ELSE 'active' END,
    updated_at = now()
  WHERE id = v_plan.id;

  INSERT INTO public.notifications (user_id, type, title, body, related_entity_id)
  VALUES (
    v_plan.patient_id,
    'payment',
    'Ödemeniz Alındı',
    v_inst.amount || ' TL tutarındaki ödemeniz alındı ve bakiyenizden düşüldü.',
    v_plan.treatment_plan_id
  );

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'payment.recorded',
    'payment_installments',
    p_installment_id,
    jsonb_build_object('amount', v_inst.amount, 'method', p_method, 'payment_plan_id', v_plan.id)
  );
END;
$$;

-- 12. RPC: admin_update_user_role (admin only)
CREATE OR REPLACE FUNCTION public.admin_update_user_role(
  target_user_id UUID,
  new_role_code TEXT,
  reason TEXT DEFAULT ''
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_new_role_id UUID;
  v_old_role_code TEXT;
  v_default_clinic UUID;
BEGIN
  IF public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'Rol değiştirme yalnızca Admin yetkisindedir.' USING ERRCODE = '42501';
  END IF;

  IF target_user_id = auth.uid() AND new_role_code <> 'admin' THEN
    RAISE EXCEPTION 'Admin kendi rolünü düşüremez.';
  END IF;

  SELECT id INTO v_new_role_id FROM public.roles WHERE code = new_role_code;
  IF v_new_role_id IS NULL THEN
    RAISE EXCEPTION 'Geçersiz rol kodu: %', new_role_code;
  END IF;

  SELECT r.code INTO v_old_role_code
  FROM public.users u JOIN public.roles r ON r.id = u.role_id
  WHERE u.id = target_user_id;

  UPDATE public.users SET role_id = v_new_role_id, updated_at = now()
  WHERE id = target_user_id;

  IF new_role_code = 'dentist' THEN
    SELECT id INTO v_default_clinic FROM public.clinics WHERE is_active = true LIMIT 1;
    INSERT INTO public.dentist_profiles (user_id, clinic_id, specialty)
    VALUES (target_user_id, v_default_clinic, 'Genel Diş Hekimliği')
    ON CONFLICT (user_id) DO NOTHING;
  END IF;

  INSERT INTO public.notifications (user_id, type, title, body)
  VALUES (
    target_user_id,
    'system',
    'Hesap Rolünüz Güncellendi',
    'Sistem yöneticisi rolünüzü "' || new_role_code || '" olarak güncelledi.'
  );

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'user.role_changed',
    'users',
    target_user_id,
    jsonb_build_object('old_role', v_old_role_code, 'new_role', new_role_code, 'reason', reason)
  );
END;
$$;

-- 13. RPC: admin_update_user_status (admin only — also toggles dentist availability)
CREATE OR REPLACE FUNCTION public.admin_update_user_status(
  target_user_id UUID,
  new_status TEXT,
  reason TEXT DEFAULT ''
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'Hesap durumu değiştirme yalnızca Klinik Müdürü (Admin) yetkisindedir.' USING ERRCODE = '42501';
  END IF;

  IF target_user_id = auth.uid() THEN
    RAISE EXCEPTION 'Klinik Müdürü kendi hesap durumunu değiştiremez.';
  END IF;

  IF new_status NOT IN ('active', 'suspended', 'banned') THEN
    RAISE EXCEPTION 'Geçersiz hesap durumu.';
  END IF;

  IF public.current_user_clinic_id() IS NOT NULL
     AND (SELECT clinic_id FROM public.users WHERE id = target_user_id) <> public.current_user_clinic_id() THEN
    RAISE EXCEPTION 'Yalnızca kendi kliniğinizdeki personelin durumunu değiştirebilirsiniz.' USING ERRCODE = '42501';
  END IF;

  UPDATE public.users SET status = new_status, updated_at = now()
  WHERE id = target_user_id;

  UPDATE public.dentist_profiles
  SET is_accepting_patients = (new_status = 'active'), updated_at = now()
  WHERE user_id = target_user_id;

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'user.status_changed',
    'users',
    target_user_id,
    jsonb_build_object('new_status', new_status, 'reason', reason)
  );
END;
$$;

-- 13b. RPC: admin_assign_staff_profile (assigns dentist/secretary corporate profile & clinic)
CREATE OR REPLACE FUNCTION public.admin_assign_staff_profile(
  target_user_id UUID,
  target_role_code TEXT,
  target_clinic_id UUID DEFAULT NULL,
  target_specialty TEXT DEFAULT 'Genel Diş Hekimliği',
  target_experience INT DEFAULT 1,
  reason TEXT DEFAULT 'Yeni personel kurumsal kaydı'
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role_id UUID;
  v_clinic UUID;
BEGIN
  IF public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'Personel tanımlama yalnızca Klinik Müdürü (Admin) yetkisindedir.' USING ERRCODE = '42501';
  END IF;

  IF target_role_code NOT IN ('dentist', 'secretary') THEN
    RAISE EXCEPTION 'Personel rolü yalnızca dentist veya secretary olabilir.';
  END IF;

  v_role_id := (SELECT id FROM public.roles WHERE code = target_role_code);
  v_clinic := COALESCE(public.current_user_clinic_id(), target_clinic_id, (SELECT id FROM public.clinics WHERE is_active = true LIMIT 1));

  UPDATE public.users
  SET role_id = v_role_id, clinic_id = v_clinic, status = 'active', updated_at = now()
  WHERE id = target_user_id;

  IF target_role_code = 'dentist' THEN
    INSERT INTO public.dentist_profiles (user_id, clinic_id, specialty, experience_years, is_accepting_patients)
    VALUES (target_user_id, v_clinic, COALESCE(NULLIF(trim(target_specialty), ''), 'Genel Diş Hekimliği'), GREATEST(target_experience, 0), true)
    ON CONFLICT (user_id) DO UPDATE
      SET clinic_id = EXCLUDED.clinic_id,
          specialty = EXCLUDED.specialty,
          experience_years = EXCLUDED.experience_years,
          is_accepting_patients = true,
          updated_at = now();
  END IF;

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'staff.created',
    'users',
    target_user_id,
    jsonb_build_object('role', target_role_code, 'clinic_id', v_clinic, 'reason', reason)
  );
END;
$$;

-- 14. RPC: get_clinic_analytics (secretary & admin only)
CREATE OR REPLACE FUNCTION public.get_clinic_analytics()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result JSONB;
  v_clinic UUID;
BEGIN
  IF NOT public.has_permission('analytics:read') THEN
    RAISE EXCEPTION 'Klinik raporlarını görüntüleme yetkiniz yok.' USING ERRCODE = '42501';
  END IF;

  v_clinic := public.current_user_clinic_id();

  v_result := jsonb_build_object(
    'total_patients', (
      SELECT COUNT(DISTINCT a.patient_id)
      FROM public.appointments a
      WHERE v_clinic IS NULL OR a.clinic_id = v_clinic
    ),
    'total_dentists', (
      SELECT COUNT(*)
      FROM public.users u
      JOIN public.roles r ON r.id = u.role_id
      WHERE r.code = 'dentist'
        AND (v_clinic IS NULL OR u.clinic_id = v_clinic)
    ),
    'total_appointments', (
      SELECT COUNT(*)
      FROM public.appointments a
      WHERE v_clinic IS NULL OR a.clinic_id = v_clinic
    ),
    'completed_appointments', (
      SELECT COUNT(*)
      FROM public.appointments a
      WHERE a.status = 'completed'
        AND (v_clinic IS NULL OR a.clinic_id = v_clinic)
    ),
    'active_treatment_plans', (
      SELECT COUNT(*)
      FROM public.treatment_plans tp
      WHERE tp.status IN ('proposed', 'approved', 'in_progress')
        AND (v_clinic IS NULL OR tp.clinic_id = v_clinic)
    ),
    'completed_treatment_plans', (
      SELECT COUNT(*)
      FROM public.treatment_plans tp
      WHERE tp.status = 'completed'
        AND (v_clinic IS NULL OR tp.clinic_id = v_clinic)
    ),
    'total_revenue', COALESCE((
      SELECT SUM(pp.paid_amount)
      FROM public.payment_plans pp
      WHERE v_clinic IS NULL OR pp.clinic_id = v_clinic
    ), 0),
    'pending_receivables', COALESCE((
      SELECT SUM(GREATEST(pp.total_amount - pp.paid_amount, 0))
      FROM public.payment_plans pp
      JOIN public.treatment_plans tp ON tp.id = pp.treatment_plan_id
      WHERE pp.status <> 'cancelled'
        AND tp.completed_items_count > 0
        AND (v_clinic IS NULL OR pp.clinic_id = v_clinic)
    ), 0) + COALESCE((
      SELECT SUM(tp.total_cost)
      FROM public.treatment_plans tp
      WHERE tp.status <> 'cancelled'
        AND tp.completed_items_count > 0
        AND (v_clinic IS NULL OR tp.clinic_id = v_clinic)
        AND NOT EXISTS (SELECT 1 FROM public.payment_plans pp WHERE pp.treatment_plan_id = tp.id)
    ), 0),
    'category_breakdown', COALESCE((
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT c.name AS category_name, c.color_hex, COUNT(ti.id) AS item_count
        FROM public.treatment_categories c
        LEFT JOIN public.procedures p ON p.category_id = c.id
        LEFT JOIN public.treatment_items ti ON ti.procedure_id = p.id
          AND (
            v_clinic IS NULL
            OR EXISTS (
              SELECT 1 FROM public.treatment_plans tp
              WHERE tp.id = ti.plan_id AND tp.clinic_id = v_clinic
            )
          )
        GROUP BY c.id, c.name, c.color_hex
        ORDER BY item_count DESC
      ) t
    ), '[]'::jsonb)
  );

  RETURN v_result;
END;
$$;

-- 15. RPC: get_doctor_booked_slots (returns only occupied timestamps for a dentist on a given day, no PII)
CREATE OR REPLACE FUNCTION public.get_doctor_booked_slots(
  p_dentist_id UUID,
  p_day_start TIMESTAMPTZ,
  p_day_end TIMESTAMPTZ
)
RETURNS TABLE(scheduled_at TIMESTAMPTZ)
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT a.scheduled_at
  FROM public.appointments a
  WHERE a.dentist_id = p_dentist_id
    AND a.status IN ('requested', 'confirmed')
    AND a.scheduled_at >= p_day_start
    AND a.scheduled_at < p_day_end;
$$;

-- 16. Trigger: prevent double-booking same doctor/hour, same patient/hour, and same-day same-department
CREATE OR REPLACE FUNCTION public.trg_check_appointment_conflicts()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_new_specialty TEXT;
  v_new_day DATE;
BEGIN
  IF NEW.status NOT IN ('requested', 'confirmed') THEN
    RETURN NEW;
  END IF;

  v_new_day := (NEW.scheduled_at AT TIME ZONE 'Europe/Istanbul')::date;

  -- Rule 1: Same doctor cannot be booked twice at the same timestamp
  IF EXISTS (
    SELECT 1
    FROM public.appointments a
    WHERE a.id <> COALESCE(NEW.id, '00000000-0000-0000-0000-000000000000'::uuid)
      AND a.dentist_id = NEW.dentist_id
      AND a.status IN ('requested', 'confirmed')
      AND a.scheduled_at = NEW.scheduled_at
  ) THEN
    RAISE EXCEPTION 'Seçilen hekim için bu tarih ve saatte zaten bir randevu bulunuyor.';
  END IF;

  -- Rule 2: Same patient cannot have two active appointments at the same timestamp
  IF EXISTS (
    SELECT 1
    FROM public.appointments a
    WHERE a.id <> COALESCE(NEW.id, '00000000-0000-0000-0000-000000000000'::uuid)
      AND a.patient_id = NEW.patient_id
      AND a.status IN ('requested', 'confirmed')
      AND a.scheduled_at = NEW.scheduled_at
  ) THEN
    RAISE EXCEPTION 'Bu tarih ve saatte zaten başka bir aktif randevunuz bulunuyor.';
  END IF;

  -- Rule 3: Same patient cannot book the same doctor twice on the same day
  IF EXISTS (
    SELECT 1
    FROM public.appointments a
    WHERE a.id <> COALESCE(NEW.id, '00000000-0000-0000-0000-000000000000'::uuid)
      AND a.patient_id = NEW.patient_id
      AND a.dentist_id = NEW.dentist_id
      AND a.status IN ('requested', 'confirmed')
      AND (a.scheduled_at AT TIME ZONE 'Europe/Istanbul')::date = v_new_day
  ) THEN
    RAISE EXCEPTION 'Aynı gün içinde aynı hekimden birden fazla randevu alınamaz.';
  END IF;

  -- Rule 4: Same patient cannot book the same department/specialty twice on the same day
  SELECT dp.specialty INTO v_new_specialty
  FROM public.dentist_profiles dp
  WHERE dp.user_id = NEW.dentist_id;

  IF v_new_specialty IS NOT NULL AND EXISTS (
    SELECT 1
    FROM public.appointments a
    JOIN public.dentist_profiles dp ON dp.user_id = a.dentist_id
    WHERE a.id <> COALESCE(NEW.id, '00000000-0000-0000-0000-000000000000'::uuid)
      AND a.patient_id = NEW.patient_id
      AND a.status IN ('requested', 'confirmed')
      AND (a.scheduled_at AT TIME ZONE 'Europe/Istanbul')::date = v_new_day
      AND dp.specialty = v_new_specialty
  ) THEN
    RAISE EXCEPTION 'Aynı gün içinde aynı bölümden birden fazla randevu alınamaz.';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_appointments_conflict_guard ON public.appointments;
CREATE TRIGGER trg_appointments_conflict_guard
  BEFORE INSERT OR UPDATE OF dentist_id, patient_id, scheduled_at, status
  ON public.appointments
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_check_appointment_conflicts();

-- 17. RPC: upsert_star_rating (verified post-visit star rating for doctor or clinic, updatable later)
CREATE OR REPLACE FUNCTION public.upsert_star_rating(
  p_target_type TEXT,
  p_target_id UUID,
  p_stars INT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_appt RECORD;
  v_existing_id UUID;
BEGIN
  IF v_uid IS NULL OR NOT public.is_active_user() THEN
    RAISE EXCEPTION 'Puan vermek için aktif oturum gereklidir.' USING ERRCODE = '42501';
  END IF;

  IF p_stars < 1 OR p_stars > 5 THEN
    RAISE EXCEPTION 'Puan 1 ile 5 yıldız arasında olmalıdır.';
  END IF;

  IF p_target_type = 'doctor' THEN
    SELECT a.id, a.dentist_id, a.clinic_id INTO v_appt
    FROM public.appointments a
    WHERE a.patient_id = v_uid
      AND a.dentist_id = p_target_id
      AND a.status = 'completed'
    ORDER BY a.scheduled_at DESC
    LIMIT 1;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Yalnızca tamamlanan randevunuz sonrası doktora puan verebilirsiniz.' USING ERRCODE = '42501';
    END IF;

    SELECT r.id INTO v_existing_id
    FROM public.reviews r
    WHERE r.patient_id = v_uid AND r.dentist_id = p_target_id
    ORDER BY r.created_at DESC
    LIMIT 1;

    IF v_existing_id IS NOT NULL THEN
      UPDATE public.reviews
      SET rating = p_stars, clinic_id = COALESCE(clinic_id, v_appt.clinic_id)
      WHERE id = v_existing_id;
    ELSE
      INSERT INTO public.reviews (appointment_id, patient_id, dentist_id, clinic_id, rating, comment)
      VALUES (v_appt.id, v_uid, v_appt.dentist_id, v_appt.clinic_id, p_stars, '')
      ON CONFLICT (appointment_id) DO UPDATE
        SET rating = EXCLUDED.rating, clinic_id = COALESCE(public.reviews.clinic_id, EXCLUDED.clinic_id);
    END IF;

  ELSIF p_target_type = 'clinic' THEN
    SELECT a.id, a.dentist_id, a.clinic_id INTO v_appt
    FROM public.appointments a
    WHERE a.patient_id = v_uid
      AND a.clinic_id = p_target_id
      AND a.status = 'completed'
    ORDER BY a.scheduled_at DESC
    LIMIT 1;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Yalnızca tamamlanan randevunuz sonrası kliniğe puan verebilirsiniz.' USING ERRCODE = '42501';
    END IF;

    SELECT r.id INTO v_existing_id
    FROM public.reviews r
    WHERE r.patient_id = v_uid AND r.clinic_id = p_target_id
    ORDER BY r.created_at DESC
    LIMIT 1;

    IF v_existing_id IS NOT NULL THEN
      UPDATE public.reviews
      SET clinic_rating = p_stars
      WHERE id = v_existing_id;
    ELSE
      INSERT INTO public.reviews (appointment_id, patient_id, dentist_id, clinic_id, clinic_rating, comment)
      VALUES (v_appt.id, v_uid, v_appt.dentist_id, v_appt.clinic_id, p_stars, '')
      ON CONFLICT (appointment_id) DO UPDATE
        SET clinic_rating = EXCLUDED.clinic_rating, clinic_id = EXCLUDED.clinic_id;
    END IF;

  ELSE
    RAISE EXCEPTION 'Geçersiz puanlama hedefi.';
  END IF;
END;
$$;

-- 18. RPC: get_popularity_counts (returns aggregate completed visit counts per doctor & clinic, no PII)
CREATE OR REPLACE FUNCTION public.get_popularity_counts()
RETURNS JSONB
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT jsonb_build_object(
    'doctor_visits', COALESCE((
      SELECT jsonb_object_agg(dentist_id::text, cnt)
      FROM (
        SELECT dentist_id, COUNT(*)::int AS cnt
        FROM public.appointments
        WHERE status = 'completed'
        GROUP BY dentist_id
      ) d
    ), '{}'::jsonb),
    'clinic_visits', COALESCE((
      SELECT jsonb_object_agg(clinic_id::text, cnt)
      FROM (
        SELECT clinic_id, COUNT(*)::int AS cnt
        FROM public.appointments
        WHERE status = 'completed'
        GROUP BY clinic_id
      ) c
    ), '{}'::jsonb)
  );
$$;

-- 19. Trigger: notify patient when appointment is confirmed
CREATE OR REPLACE FUNCTION public.notify_appointment_confirmed()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_dentist_name TEXT;
  v_when TEXT;
BEGIN
  IF NEW.status = 'confirmed' AND OLD.status IS DISTINCT FROM 'confirmed' THEN
    SELECT full_name INTO v_dentist_name FROM public.users WHERE id = NEW.dentist_id;
    v_when := to_char(NEW.scheduled_at AT TIME ZONE 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
    INSERT INTO public.notifications (user_id, type, title, body, related_entity_id)
    VALUES (
      NEW.patient_id,
      'appointment',
      'Randevunuz Onaylandı',
      COALESCE(v_dentist_name, 'Hekiminiz') || ' ile ' || v_when || ' tarihli randevunuz onaylandı.',
      NEW.id
    );
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_appointment_confirmed ON public.appointments;
CREATE TRIGGER trg_notify_appointment_confirmed
AFTER UPDATE OF status ON public.appointments
FOR EACH ROW EXECUTE FUNCTION public.notify_appointment_confirmed();

-- 20. Trigger: notify patient when treatment plan completes
CREATE OR REPLACE FUNCTION public.notify_treatment_plan_completed()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.status = 'completed' AND OLD.status IS DISTINCT FROM 'completed' THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.notifications
      WHERE user_id = NEW.patient_id
        AND type = 'treatment_plan'
        AND related_entity_id = NEW.id
        AND title = 'Geçmiş Olsun, Tedaviniz Sonlandı'
        AND created_at > now() - interval '1 minute'
    ) THEN
      INSERT INTO public.notifications (user_id, type, title, body, related_entity_id)
      VALUES (
        NEW.patient_id,
        'treatment_plan',
        'Geçmiş Olsun, Tedaviniz Sonlandı',
        NEW.title || ' kapsamındaki tüm işlemleriniz tamamlandı. Sağlıklı gülüşler dileriz!',
        NEW.id
      );
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_treatment_plan_completed ON public.treatment_plans;
CREATE TRIGGER trg_notify_treatment_plan_completed
AFTER UPDATE OF status ON public.treatment_plans
FOR EACH ROW EXECUTE FUNCTION public.notify_treatment_plan_completed();

-- 21. Trigger: notify patient when dentist adds/updates post-care note
CREATE OR REPLACE FUNCTION public.notify_care_note_added()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_appt RECORD;
  v_dentist_name TEXT;
  v_note TEXT;
BEGIN
  v_note := trim(COALESCE(NEW.post_care_instructions, ''));
  IF v_note = '' THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'UPDATE' AND trim(COALESCE(OLD.post_care_instructions, '')) = v_note THEN
    RETURN NEW;
  END IF;

  SELECT patient_id, dentist_id INTO v_appt
  FROM public.appointments
  WHERE id = NEW.appointment_id;

  IF v_appt.patient_id IS NOT NULL THEN
    SELECT full_name INTO v_dentist_name FROM public.users WHERE id = v_appt.dentist_id;
    INSERT INTO public.notifications (user_id, type, title, body, related_entity_id)
    VALUES (
      v_appt.patient_id,
      'session_note',
      'Yeni Bakım Notu Eklendi',
      COALESCE(v_dentist_name, 'Hekiminiz') || ' seans sonrası bakım notu ekledi: ' || left(v_note, 140),
      NEW.appointment_id
    );
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_care_note_added ON public.session_notes;
CREATE TRIGGER trg_notify_care_note_added
AFTER INSERT OR UPDATE OF post_care_instructions ON public.session_notes
FOR EACH ROW EXECUTE FUNCTION public.notify_care_note_added();

-- 22. RPC: create_payment_plan_for_treatment (secretary, admin — creates Peşin or equal Taksit plan)
CREATE OR REPLACE FUNCTION public.create_payment_plan_for_treatment(
  p_treatment_plan_id UUID,
  p_installment_count INT DEFAULT 1
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_plan RECORD;
  v_done_count INT;
  v_total NUMERIC(10,2);
  v_payment_plan_id UUID;
  v_per_installment NUMERIC(10,2);
  v_remainder NUMERIC(10,2);
  i INT;
BEGIN
  IF NOT public.has_permission('payment:record') THEN
    RAISE EXCEPTION 'Ödeme planı oluşturma yetkiniz yok.' USING ERRCODE = '42501';
  END IF;

  IF p_installment_count < 1 OR p_installment_count > 12 THEN
    RAISE EXCEPTION 'Taksit sayısı 1 ile 12 arasında olmalıdır.';
  END IF;

  SELECT * INTO v_plan FROM public.treatment_plans WHERE id = p_treatment_plan_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Tedavi planı bulunamadı.';
  END IF;
  IF public.current_user_role() = 'secretary' AND v_plan.clinic_id <> public.current_user_clinic_id() THEN
    RAISE EXCEPTION 'Yalnızca görevli olduğunuz kliniğin ödeme planlarını oluşturabilirsiniz.' USING ERRCODE = '42501';
  END IF;

  SELECT COUNT(*) INTO v_done_count
  FROM public.treatment_items
  WHERE plan_id = p_treatment_plan_id AND status = 'completed';

  IF v_done_count = 0 THEN
    RAISE EXCEPTION 'Henüz tamamlanmış işlem adımı olmayan plan için ödeme planı oluşturulamaz.';
  END IF;

  IF EXISTS (SELECT 1 FROM public.payment_plans WHERE treatment_plan_id = p_treatment_plan_id) THEN
    RAISE EXCEPTION 'Bu tedavi planı için zaten bir ödeme planı mevcut.';
  END IF;

  v_total := COALESCE(
    NULLIF(v_plan.total_cost, 0),
    (SELECT COALESCE(SUM(unit_price), 0) FROM public.treatment_items WHERE plan_id = p_treatment_plan_id AND status <> 'skipped')
  );

  IF v_total <= 0 THEN
    RAISE EXCEPTION 'Ödeme planı tutarı 0 TL''den büyük olmalıdır.';
  END IF;

  INSERT INTO public.payment_plans (
    treatment_plan_id, patient_id, clinic_id, total_amount, paid_amount, installment_count, status
  )
  VALUES (
    p_treatment_plan_id, v_plan.patient_id, v_plan.clinic_id, v_total, 0, p_installment_count, 'active'
  )
  RETURNING id INTO v_payment_plan_id;

  v_per_installment := FLOOR((v_total / p_installment_count) * 100) / 100;
  v_remainder := v_total - (v_per_installment * p_installment_count);

  FOR i IN 1..p_installment_count LOOP
    INSERT INTO public.payment_installments (payment_plan_id, installment_number, due_date, amount, status)
    VALUES (
      v_payment_plan_id,
      i,
      (CURRENT_DATE + ((i - 1) * INTERVAL '30 days'))::date,
      CASE WHEN i = 1 THEN v_per_installment + v_remainder ELSE v_per_installment END,
      'pending'
    );
  END LOOP;

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'payment_plan.created',
    'payment_plans',
    v_payment_plan_id,
    jsonb_build_object('treatment_plan_id', p_treatment_plan_id, 'installment_count', p_installment_count, 'total_amount', v_total)
  );

  RETURN v_payment_plan_id;
END;
$$;

-- 23. RPC: admin_create_staff_account (admin only — atomically creates Auth + User + Dentist profile without ending admin session)
CREATE OR REPLACE FUNCTION public.admin_create_staff_account(
  p_full_name TEXT,
  p_email TEXT,
  p_password TEXT,
  p_role_code TEXT,
  p_clinic_id UUID DEFAULT NULL,
  p_specialty TEXT DEFAULT 'Genel Diş Hekimliği',
  p_experience INT DEFAULT 1
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_user_id UUID;
  v_role_id UUID;
  v_clinic UUID;
  v_clean_email TEXT;
  v_clean_name TEXT;
BEGIN
  IF public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'Personel ekleme yalnızca Klinik Müdürü (Admin) yetkisindedir.' USING ERRCODE = '42501';
  END IF;

  IF p_role_code NOT IN ('dentist', 'secretary') THEN
    RAISE EXCEPTION 'Personel rolü yalnızca Diş Hekimi veya Sekreter olabilir.';
  END IF;

  v_clean_email := lower(trim(COALESCE(p_email, '')));
  v_clean_name  := trim(COALESCE(p_full_name, ''));

  IF v_clean_name = '' OR v_clean_email = '' THEN
    RAISE EXCEPTION 'Ad soyad ve kurumsal e-posta adresi zorunludur.';
  END IF;

  IF length(COALESCE(p_password, '')) < 6 THEN
    RAISE EXCEPTION 'İlk giriş şifresi en az 6 karakter olmalıdır.';
  END IF;

  IF EXISTS (SELECT 1 FROM auth.users WHERE lower(email) = v_clean_email) THEN
    RAISE EXCEPTION 'Bu kurumsal e-posta adresi zaten kayıtlı.';
  END IF;

  v_role_id := (SELECT id FROM public.roles WHERE code = p_role_code LIMIT 1);
  v_clinic  := COALESCE(public.current_user_clinic_id(), p_clinic_id, (SELECT id FROM public.clinics WHERE is_active = true ORDER BY created_at ASC LIMIT 1));
  v_user_id := gen_random_uuid();

  INSERT INTO auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, confirmation_token, recovery_token,
    email_change, email_change_token_new, email_change_token_current,
    phone_change, phone_change_token, reauthentication_token,
    raw_app_meta_data, raw_user_meta_data, is_sso_user, is_anonymous,
    created_at, updated_at
  ) VALUES (
    '00000000-0000-0000-0000-000000000000',
    v_user_id,
    'authenticated',
    'authenticated',
    v_clean_email,
    crypt(p_password, gen_salt('bf')),
    now(), '', '', '', '', '', '', '', '',
    '{"provider":"email","providers":["email"]}'::jsonb,
    jsonb_build_object('full_name', v_clean_name),
    false,
    false,
    now(),
    now()
  );

  INSERT INTO auth.identities (
    id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
  ) VALUES (
    gen_random_uuid(),
    v_user_id,
    v_user_id::text,
    jsonb_build_object('sub', v_user_id::text, 'email', v_clean_email, 'email_verified', true, 'phone_verified', false),
    'email',
    now(),
    now(),
    now()
  );

  UPDATE public.users
  SET
    full_name = v_clean_name,
    role_id = v_role_id,
    clinic_id = v_clinic,
    status = 'active',
    updated_at = now()
  WHERE id = v_user_id;

  DELETE FROM public.patient_profiles WHERE user_id = v_user_id;

  IF p_role_code = 'dentist' THEN
    INSERT INTO public.dentist_profiles (user_id, clinic_id, specialty, experience_years, is_accepting_patients)
    VALUES (
      v_user_id,
      v_clinic,
      COALESCE(NULLIF(trim(p_specialty), ''), 'Genel Diş Hekimliği'),
      GREATEST(COALESCE(p_experience, 1), 0),
      true
    )
    ON CONFLICT (user_id) DO UPDATE
      SET clinic_id = EXCLUDED.clinic_id,
          specialty = EXCLUDED.specialty,
          experience_years = EXCLUDED.experience_years,
          is_accepting_patients = true,
          updated_at = now();
  END IF;

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'staff.created',
    'users',
    v_user_id,
    jsonb_build_object('full_name', v_clean_name, 'email', v_clean_email, 'role', p_role_code)
  );

  RETURN v_user_id;
END;
$$;

-- 24. RPC: admin_delete_staff (admin only — safely deletes dentist/secretary account)
CREATE OR REPLACE FUNCTION public.admin_delete_staff(
  target_user_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_target_name TEXT;
  v_target_email TEXT;
  v_target_role TEXT;
BEGIN
  IF public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'Personel silme yalnızca Klinik Müdürü (Admin) yetkisindedir.' USING ERRCODE = '42501';
  END IF;

  IF target_user_id = auth.uid() THEN
    RAISE EXCEPTION 'Klinik Müdürü kendi hesabını silemez.';
  END IF;

  v_target_name  := (SELECT full_name FROM public.users WHERE id = target_user_id);
  v_target_email := (SELECT email FROM public.users WHERE id = target_user_id);
  v_target_role  := (SELECT r.code FROM public.users u JOIN public.roles r ON r.id = u.role_id WHERE u.id = target_user_id);

  IF v_target_role IS NULL THEN
    RAISE EXCEPTION 'Personel kaydı bulunamadı.';
  END IF;

  IF v_target_role NOT IN ('dentist', 'secretary') THEN
    RAISE EXCEPTION 'Yalnızca Diş Hekimi ve Sekreter hesapları buradan silinebilir.';
  END IF;

  IF public.current_user_clinic_id() IS NOT NULL AND (SELECT clinic_id FROM public.users WHERE id = target_user_id) <> public.current_user_clinic_id() THEN
    RAISE EXCEPTION 'Yalnızca kendi kliniğinizdeki personeli silebilirsiniz.' USING ERRCODE = '42501';
  END IF;

  IF EXISTS (SELECT 1 FROM public.appointments WHERE dentist_id = target_user_id)
     OR EXISTS (SELECT 1 FROM public.treatment_plans WHERE dentist_id = target_user_id)
     OR EXISTS (SELECT 1 FROM public.session_notes WHERE dentist_id = target_user_id) THEN
    RAISE EXCEPTION 'Bu hekimin geçmiş hasta randevu veya tedavi kayıtları bulunduğu için kalıcı silinemez; "Pasife Al" seçeneğini kullanabilirsiniz.';
  END IF;

  DELETE FROM public.dentist_profiles WHERE user_id = target_user_id;
  DELETE FROM public.patient_profiles WHERE user_id = target_user_id;
  DELETE FROM public.notifications WHERE user_id = target_user_id;
  DELETE FROM public.users WHERE id = target_user_id;
  DELETE FROM auth.identities WHERE user_id = target_user_id;
  DELETE FROM auth.users WHERE id = target_user_id;

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'staff.deleted',
    'users',
    target_user_id,
    jsonb_build_object('full_name', COALESCE(v_target_name, ''), 'email', COALESCE(v_target_email, ''), 'role', v_target_role)
  );
END;
$$;

-- 25. RPC: admin_update_procedure_price (admin only — updates official fee & writes audit log)
CREATE OR REPLACE FUNCTION public.admin_update_procedure_price(
  p_procedure_id UUID,
  p_new_price NUMERIC
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_name TEXT;
  v_old_price NUMERIC(10,2);
BEGIN
  IF public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'Ücret tarifesi güncelleme yalnızca Klinik Müdürü (Admin) yetkisindedir.' USING ERRCODE = '42501';
  END IF;

  IF p_new_price IS NULL OR p_new_price < 0 THEN
    RAISE EXCEPTION 'Ücret 0 TL''den küçük olamaz.';
  END IF;

  v_name      := (SELECT name FROM public.procedures WHERE id = p_procedure_id);
  v_old_price := (SELECT default_price FROM public.procedures WHERE id = p_procedure_id);

  IF v_name IS NULL THEN
    RAISE EXCEPTION 'İşlem bulunamadı.';
  END IF;

  UPDATE public.procedures
  SET default_price = p_new_price
  WHERE id = p_procedure_id;

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'procedure.price_updated',
    'procedures',
    p_procedure_id,
    jsonb_build_object('name', v_name, 'old_price', v_old_price, 'new_price', p_new_price)
  );
END;
$$;

-- 26. RPC: admin_create_procedure (admin only — adds new official tariff procedure)
CREATE OR REPLACE FUNCTION public.admin_create_procedure(
  p_category_id UUID,
  p_name TEXT,
  p_price NUMERIC,
  p_minutes INT DEFAULT 30
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_proc_id UUID;
  v_code TEXT;
  v_seq INT;
  v_clean_name TEXT;
BEGIN
  IF public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'Yeni tarife işlemi ekleme yalnızca Klinik Müdürü (Admin) yetkisindedir.' USING ERRCODE = '42501';
  END IF;

  v_clean_name := trim(COALESCE(p_name, ''));
  IF v_clean_name = '' THEN
    RAISE EXCEPTION 'İşlem adı boş bırakılamaz.';
  END IF;

  IF p_price IS NULL OR p_price < 0 THEN
    RAISE EXCEPTION 'Ücret 0 TL''den küçük olamaz.';
  END IF;

  v_seq := 601 + (SELECT COUNT(*)::int FROM public.procedures);
  v_code := 'D-' || v_seq::text;
  WHILE EXISTS (SELECT 1 FROM public.procedures WHERE code = v_code) LOOP
    v_seq := v_seq + 1;
    v_code := 'D-' || v_seq::text;
  END LOOP;

  INSERT INTO public.procedures (category_id, code, name, default_price, estimated_minutes, is_active)
  VALUES (p_category_id, v_code, v_clean_name, p_price, GREATEST(COALESCE(p_minutes, 30), 10), true)
  RETURNING id INTO v_proc_id;

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'procedure.created',
    'procedures',
    v_proc_id,
    jsonb_build_object('code', v_code, 'name', v_clean_name, 'price', p_price)
  );

  RETURN v_proc_id;
END;
$$;

-- 27. RPC: admin_delete_procedure (admin only — deletes or archives procedure safely)
CREATE OR REPLACE FUNCTION public.admin_delete_procedure(
  p_procedure_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_name TEXT;
BEGIN
  IF public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'İşlem silme yalnızca Klinik Müdürü (Admin) yetkisindedir.' USING ERRCODE = '42501';
  END IF;

  v_name := (SELECT name FROM public.procedures WHERE id = p_procedure_id);
  IF v_name IS NULL THEN
    RAISE EXCEPTION 'İşlem bulunamadı.';
  END IF;

  IF EXISTS (SELECT 1 FROM public.treatment_items WHERE procedure_id = p_procedure_id) THEN
    UPDATE public.procedures SET is_active = false WHERE id = p_procedure_id;
  ELSE
    DELETE FROM public.procedures WHERE id = p_procedure_id;
  END IF;

  INSERT INTO public.audit_logs (actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    auth.uid(),
    'procedure.deleted',
    'procedures',
    p_procedure_id,
    jsonb_build_object('name', v_name)
  );
END;
$$;
