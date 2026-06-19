-- ============================================================
-- SETUP: 创建第一个超级管理员
-- ============================================================
-- 使用说明：
-- 1. 先在前端注册页面 (或 Supabase Dashboard > Authentication > Users > Add User)
--    创建一个账号，例如 admin@company.com / Admin123!
-- 2. 复制该用户的 UUID (在 Authentication > Users 列表中可见)
-- 3. 将下方 YOUR_AUTH_USER_ID 替换为实际 UUID，执行本脚本
-- ============================================================

-- 查看刚注册的用户 UUID（也可以直接在 Dashboard 中复制）
-- SELECT id, email FROM auth.users ORDER BY created_at DESC LIMIT 5;

DO $$
DECLARE
  v_role_id UUID;
  v_dept_id UUID;
  v_pos_id UUID;
BEGIN
  -- 获取超级管理员角色 ID
  SELECT id INTO v_role_id FROM roles WHERE name = 'super_admin';

  -- 创建总部部门（如果不存在）
  INSERT INTO departments (name, code, level, description)
  VALUES ('总公司', 'HQ', 1, '公司总部')
  ON CONFLICT (code) DO NOTHING;

  SELECT id INTO v_dept_id FROM departments WHERE code = 'HQ';

  -- 创建总经理职位
  INSERT INTO positions (name, code, department_id, level)
  VALUES ('总经理', 'CEO', v_dept_id, 10)
  ON CONFLICT (code) DO NOTHING;

  SELECT id INTO v_pos_id FROM positions WHERE code = 'CEO';

  -- 创建员工档案，关联到 auth.users
  -- !!! 请替换下面的 UUID 为你实际注册账号的 auth.users.id !!!
  INSERT INTO employees (
    user_id, employee_no, name, email, department_id, position_id, role_id,
    hire_date, status, annual_leave_days
  ) VALUES (
    'YOUR_AUTH_USER_ID'::uuid,   -- <<< 替换为实际 UUID
    'EMP0001',
    '系统管理员',
    'admin@company.com',
    v_dept_id,
    v_pos_id,
    v_role_id,
    CURRENT_DATE,
    'active',
    10
  );
END $$;

-- ============================================================
-- 可选：创建更多示例部门和职位，便于演示
-- ============================================================
INSERT INTO departments (name, code, parent_id, level) VALUES
('技术部', 'TECH', (SELECT id FROM departments WHERE code='HQ'), 2),
('人力资源部', 'HR', (SELECT id FROM departments WHERE code='HQ'), 2),
('市场部', 'MKT', (SELECT id FROM departments WHERE code='HQ'), 2),
('财务部', 'FIN', (SELECT id FROM departments WHERE code='HQ'), 2)
ON CONFLICT (code) DO NOTHING;

INSERT INTO positions (name, code, department_id, level) VALUES
('前端工程师', 'TECH-FE', (SELECT id FROM departments WHERE code='TECH'), 4),
('后端工程师', 'TECH-BE', (SELECT id FROM departments WHERE code='TECH'), 4),
('技术经理', 'TECH-MGR', (SELECT id FROM departments WHERE code='TECH'), 7),
('HR专员', 'HR-SPEC', (SELECT id FROM departments WHERE code='HR'), 3),
('市场经理', 'MKT-MGR', (SELECT id FROM departments WHERE code='MKT'), 7)
ON CONFLICT (code) DO NOTHING;

-- ============================================================
-- 创建 Storage Buckets (在 Supabase SQL Editor 中执行)
-- ============================================================
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public)
VALUES ('oa-files', 'oa-files', false)
ON CONFLICT (id) DO NOTHING;

-- Storage RLS policies
CREATE POLICY "avatars_public_read" ON storage.objects FOR SELECT
  USING (bucket_id = 'avatars');

CREATE POLICY "avatars_upload_own" ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'avatars');

CREATE POLICY "avatars_update_own" ON storage.objects FOR UPDATE TO authenticated
  USING (bucket_id = 'avatars');

CREATE POLICY "files_upload_auth" ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'oa-files');

CREATE POLICY "files_read_auth" ON storage.objects FOR SELECT TO authenticated
  USING (bucket_id = 'oa-files');

CREATE POLICY "files_delete_auth" ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'oa-files');

-- ============================================================
-- 辅助函数：增加公告浏览次数（被 announcementApi.get() 调用）
-- ============================================================
CREATE OR REPLACE FUNCTION increment_view_count(announcement_id UUID)
RETURNS VOID AS $$
  UPDATE announcements SET view_count = view_count + 1 WHERE id = announcement_id;
$$ LANGUAGE SQL SECURITY DEFINER;
