-- SQL Migration Script for Multi-Admin & Super Admin System
-- Create Tables

CREATE TABLE IF NOT EXISTS public.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT UNIQUE NOT NULL,
    description TEXT
);

CREATE TABLE IF NOT EXISTS public.role_permissions (
    role_id UUID REFERENCES public.roles(id) ON DELETE CASCADE,
    permission_id UUID REFERENCES public.permissions(id) ON DELETE CASCADE,
    PRIMARY KEY (role_id, permission_id)
);

CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT,
    role_id UUID REFERENCES public.roles(id),
    status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.profile_permissions (
    profile_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    permission_id UUID REFERENCES public.permissions(id) ON DELETE CASCADE,
    PRIMARY KEY (profile_id, permission_id)
);

CREATE TABLE IF NOT EXISTS public.admin_activity_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    admin_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    action TEXT NOT NULL,
    entity_type TEXT NOT NULL,
    entity_id TEXT,
    description TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- Enable Row Level Security (RLS)
ALTER TABLE public.roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.role_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profile_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_activity_logs ENABLE ROW LEVEL SECURITY;

-- Helper Function to check permission
CREATE OR REPLACE FUNCTION public.has_permission(req_permission text)
RETURNS boolean AS $$
DECLARE
  current_user_id uuid;
  user_role text;
  has_perm boolean;
BEGIN
  current_user_id := auth.uid();
  IF current_user_id IS NULL THEN
    RETURN false;
  END IF;

  -- Check if super_admin
  SELECT r.name INTO user_role
  FROM public.profiles p
  JOIN public.roles r ON p.role_id = r.id
  WHERE p.id = current_user_id;

  IF user_role = 'super_admin' THEN
    RETURN true;
  END IF;

  -- Check roles and profile permissions
  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    JOIN public.roles r ON p.role_id = r.id
    LEFT JOIN public.role_permissions rp ON rp.role_id = r.id
    LEFT JOIN public.permissions perm1 ON rp.permission_id = perm1.id
    LEFT JOIN public.profile_permissions pp ON pp.profile_id = p.id
    LEFT JOIN public.permissions perm2 ON pp.permission_id = perm2.id
    WHERE p.id = current_user_id
      AND (perm1.name = req_permission OR perm2.name = req_permission)
  ) INTO has_perm;

  RETURN has_perm;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- RLS Policies

-- Roles & Permissions: Read access to authenticated, write to none (managed via migrations or direct db access)
CREATE POLICY "Allow read access to authenticated" ON public.roles
    FOR SELECT TO authenticated USING (true);

CREATE POLICY "Allow read access to authenticated" ON public.permissions
    FOR SELECT TO authenticated USING (true);

CREATE POLICY "Allow read access to authenticated" ON public.role_permissions
    FOR SELECT TO authenticated USING (true);

-- Profiles
CREATE POLICY "Allow profiles select to admin/super_admin or self" ON public.profiles
    FOR SELECT TO authenticated
    USING (
        auth.uid() = id OR 
        public.has_permission('manage_admins') OR 
        public.has_permission('manage_customers') OR 
        public.has_permission('manage_service_professionals')
    );

CREATE POLICY "Allow profile management to super_admin" ON public.profiles
    FOR ALL TO authenticated
    USING (public.has_permission('manage_admins'))
    WITH CHECK (public.has_permission('manage_admins'));

-- Profile Permissions
CREATE POLICY "Allow read access to profile permissions" ON public.profile_permissions
    FOR SELECT TO authenticated USING (true);

CREATE POLICY "Allow profile permissions management to super_admin" ON public.profile_permissions
    FOR ALL TO authenticated
    USING (public.has_permission('manage_admins'))
    WITH CHECK (public.has_permission('manage_admins'));

-- Admin Activity Logs
CREATE POLICY "Allow select admin activity logs to super_admin" ON public.admin_activity_logs
    FOR SELECT TO authenticated
    USING (public.has_permission('manage_admins'));

CREATE POLICY "Allow insert admin activity logs to authenticated admins" ON public.admin_activity_logs
    FOR INSERT TO authenticated
    WITH CHECK (auth.uid() = admin_id);

-- Secure SQL Function to create admin users (without service role exposed client-side)
CREATE OR REPLACE FUNCTION public.create_admin_user(
  admin_email text,
  admin_password text,
  admin_full_name text,
  role_name text,
  permission_ids uuid[]
)
RETURNS uuid AS $$
DECLARE
  new_user_id uuid;
  role_uuid uuid;
  perm_id uuid;
BEGIN
  -- Security check: only super_admin can call this
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    JOIN public.roles r ON p.role_id = r.id
    WHERE p.id = auth.uid() AND r.name = 'super_admin'
  ) THEN
    RAISE EXCEPTION 'Access denied: Only super_admin can create admin accounts';
  END IF;

  -- Get role id
  SELECT id INTO role_uuid FROM public.roles WHERE name = role_name;
  IF role_uuid IS NULL THEN
    RAISE EXCEPTION 'Role not found: %', role_name;
  END IF;

  -- Create user in auth.users
  INSERT INTO auth.users (
    instance_id,
    id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_app_meta_data,
    raw_user_meta_data,
    created_at,
    updated_at,
    confirmation_token,
    email_change,
    email_change_token_new,
    recovery_token
  ) VALUES (
    '00000000-0000-0000-0000-000000000000',
    gen_random_uuid(),
    'authenticated',
    'authenticated',
    admin_email,
    crypt(admin_password, gen_salt('bf')),
    now(),
    '{"provider": "email", "providers": ["email"]}',
    jsonb_build_object('full_name', admin_full_name),
    now(),
    now(),
    '',
    '',
    '',
    ''
  ) RETURNING id INTO new_user_id;

  -- Insert into public.profiles
  INSERT INTO public.profiles (id, email, full_name, role_id, status, created_at, updated_at)
  VALUES (new_user_id, admin_email, admin_full_name, role_uuid, 'active', now(), now());

  -- Insert granular permissions
  IF permission_ids IS NOT NULL THEN
    FOREACH perm_id IN ARRAY permission_ids
    LOOP
      INSERT INTO public.profile_permissions (profile_id, permission_id)
      VALUES (new_user_id, perm_id)
      ON CONFLICT DO NOTHING;
    END LOOP;
  END IF;

  -- Log action
  INSERT INTO public.admin_activity_logs (admin_id, action, entity_type, entity_id, description, created_at)
  VALUES (
    auth.uid(),
    'CREATE',
    'admin',
    new_user_id::text,
    'Created admin account ' || admin_email,
    now()
  );

  RETURN new_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to automatically create profile on normal auth signup (e.g. customers, pros)
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger AS $$
DECLARE
  default_role_id uuid;
  default_role_name text;
BEGIN
  -- We default normal signups to customer
  SELECT id INTO default_role_id FROM public.roles WHERE name = 'customer';
  
  INSERT INTO public.profiles (id, email, full_name, role_id, status, created_at, updated_at)
  VALUES (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    default_role_id,
    'active',
    now(),
    now()
  );
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Seed Roles & Permissions
INSERT INTO public.roles (name, description) VALUES
('super_admin', 'Highest-level administrative role with all permissions'),
('admin', 'Staff member with granular permissions assigned by super_admin'),
('customer', 'End customer requesting home services'),
('service_professional', 'Backend-ready technician or service provider')
ON CONFLICT (name) DO NOTHING;

INSERT INTO public.permissions (name, description) VALUES
('view_dashboard', 'View the admin web dashboard homepage'),
('manage_customers', 'View, add, edit, and deactivate customers'),
('manage_service_categories', 'Create, update, and delete service categories'),
('manage_services', 'Create, update, and delete services under categories'),
('manage_requests', 'View and handle service requests'),
('manage_quotations', 'Create, edit, and approve service quotations'),
('manage_bookings', 'Schedule, cancel, or modify customer bookings'),
('manage_service_professionals', 'Approve, assign, or suspend service professionals'),
('manage_payments', 'View transactions, process refunds, and manage payouts'),
('manage_reviews', 'Approve, delete, or reply to service reviews'),
('manage_notifications', 'Send pushes, emails, or updates to users'),
('view_reports', 'Access system revenue, usage, and operations reports'),
('manage_settings', 'Modify system settings, configuration, and defaults'),
('manage_admins', 'Manage administrators accounts, permissions, and status')
ON CONFLICT (name) DO NOTHING;
