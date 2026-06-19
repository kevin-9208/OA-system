-- ============================================================
-- OA System Database Schema + RLS Policies
-- ============================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================
-- 1. ROLES
-- ============================================================
CREATE TABLE IF NOT EXISTS roles (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(50) UNIQUE NOT NULL,          -- 'super_admin','hr','dept_manager','employee'
  display_name VARCHAR(100) NOT NULL,
  description TEXT,
  permissions JSONB DEFAULT '[]',            -- array of permission keys
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_roles_name ON roles(name);

-- ============================================================
-- 2. DEPARTMENTS
-- ============================================================
CREATE TABLE IF NOT EXISTS departments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(100) NOT NULL,
  code VARCHAR(50) UNIQUE,
  parent_id UUID REFERENCES departments(id) ON DELETE SET NULL,
  manager_id UUID,                           -- FK to employees, set later
  level INT DEFAULT 1,
  sort_order INT DEFAULT 0,
  description TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_departments_parent ON departments(parent_id);
CREATE INDEX idx_departments_code ON departments(code);

-- ============================================================
-- 3. POSITIONS
-- ============================================================
CREATE TABLE IF NOT EXISTS positions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(100) NOT NULL,
  code VARCHAR(50) UNIQUE,
  department_id UUID REFERENCES departments(id) ON DELETE SET NULL,
  level INT DEFAULT 1,                       -- 职级 1-10
  description TEXT,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_positions_dept ON positions(department_id);

-- ============================================================
-- 4. EMPLOYEES (extends auth.users)
-- ============================================================
CREATE TABLE IF NOT EXISTS employees (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  employee_no VARCHAR(50) UNIQUE NOT NULL,   -- 工号
  name VARCHAR(100) NOT NULL,
  gender VARCHAR(10),                        -- 'male','female','other'
  avatar_url TEXT,
  phone VARCHAR(20),
  email VARCHAR(255),
  id_card VARCHAR(20),                       -- 身份证号
  department_id UUID REFERENCES departments(id) ON DELETE SET NULL,
  position_id UUID REFERENCES positions(id) ON DELETE SET NULL,
  role_id UUID REFERENCES roles(id) ON DELETE SET NULL,
  manager_id UUID REFERENCES employees(id) ON DELETE SET NULL,  -- 直属上级
  hire_date DATE,
  contract_end DATE,
  employment_type VARCHAR(20) DEFAULT 'full_time',  -- full_time,part_time,contract
  work_location VARCHAR(100),
  emergency_contact VARCHAR(100),
  emergency_phone VARCHAR(20),
  bank_account VARCHAR(50),
  annual_leave_days INT DEFAULT 5,           -- 年假天数
  status VARCHAR(20) DEFAULT 'active',       -- active,inactive,resigned
  bio TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_employees_user ON employees(user_id);
CREATE INDEX idx_employees_dept ON employees(department_id);
CREATE INDEX idx_employees_no ON employees(employee_no);
CREATE INDEX idx_employees_manager ON employees(manager_id);

-- Update departments.manager_id FK
ALTER TABLE departments ADD CONSTRAINT fk_dept_manager
  FOREIGN KEY (manager_id) REFERENCES employees(id) ON DELETE SET NULL;

-- ============================================================
-- 5. ATTENDANCE RECORDS
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_records (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
  work_date DATE NOT NULL,
  clock_in TIMESTAMPTZ,
  clock_out TIMESTAMPTZ,
  clock_in_location TEXT,
  clock_out_location TEXT,
  clock_in_ip VARCHAR(50),
  status VARCHAR(20) DEFAULT 'normal',       -- normal,late,early_leave,absent,leave
  late_minutes INT DEFAULT 0,
  early_leave_minutes INT DEFAULT 0,
  work_hours NUMERIC(5,2),
  note TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(employee_id, work_date)
);

CREATE INDEX idx_attendance_emp ON attendance_records(employee_id);
CREATE INDEX idx_attendance_date ON attendance_records(work_date);
CREATE INDEX idx_attendance_status ON attendance_records(status);

-- ============================================================
-- 6. LEAVE REQUESTS
-- ============================================================
CREATE TABLE IF NOT EXISTS leave_requests (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
  leave_type VARCHAR(20) NOT NULL,           -- annual,sick,personal,compensatory
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  days NUMERIC(4,1) NOT NULL,
  reason TEXT NOT NULL,
  status VARCHAR(20) DEFAULT 'pending',      -- pending,dept_approved,hr_approved,rejected,cancelled
  dept_approver_id UUID REFERENCES employees(id),
  dept_approved_at TIMESTAMPTZ,
  dept_note TEXT,
  hr_approver_id UUID REFERENCES employees(id),
  hr_approved_at TIMESTAMPTZ,
  hr_note TEXT,
  attachment_url TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_leave_emp ON leave_requests(employee_id);
CREATE INDEX idx_leave_status ON leave_requests(status);
CREATE INDEX idx_leave_type ON leave_requests(leave_type);

-- ============================================================
-- 7. APPROVAL FLOWS (Dynamic workflow definition)
-- ============================================================
CREATE TABLE IF NOT EXISTS approval_flows (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(100) NOT NULL,
  type VARCHAR(50) NOT NULL,                 -- leave,expense,business_trip,purchase
  steps JSONB NOT NULL DEFAULT '[]',         -- [{step:1,role:'hr',name:'HR审批'}]
  is_active BOOLEAN DEFAULT TRUE,
  created_by UUID REFERENCES employees(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- 8. APPROVAL RECORDS
-- ============================================================
CREATE TABLE IF NOT EXISTS approval_records (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  flow_id UUID REFERENCES approval_flows(id),
  applicant_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
  type VARCHAR(50) NOT NULL,                 -- leave,expense,business_trip,purchase
  title VARCHAR(200) NOT NULL,
  content JSONB NOT NULL DEFAULT '{}',       -- 申请内容
  attachments JSONB DEFAULT '[]',
  current_step INT DEFAULT 1,
  total_steps INT DEFAULT 1,
  status VARCHAR(20) DEFAULT 'pending',      -- pending,processing,approved,rejected,cancelled
  approvals JSONB DEFAULT '[]',             -- [{step,approver_id,status,note,time}]
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_approval_applicant ON approval_records(applicant_id);
CREATE INDEX idx_approval_type ON approval_records(type);
CREATE INDEX idx_approval_status ON approval_records(status);

-- ============================================================
-- 9. ANNOUNCEMENTS
-- ============================================================
CREATE TABLE IF NOT EXISTS announcements (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title VARCHAR(200) NOT NULL,
  content TEXT NOT NULL,
  type VARCHAR(30) DEFAULT 'general',        -- general,urgent,policy,activity
  author_id UUID REFERENCES employees(id),
  target_dept_ids JSONB DEFAULT '[]',        -- [] means all
  is_pinned BOOLEAN DEFAULT FALSE,
  is_published BOOLEAN DEFAULT FALSE,
  published_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ,
  view_count INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_announce_author ON announcements(author_id);
CREATE INDEX idx_announce_pub ON announcements(is_published, published_at DESC);
CREATE INDEX idx_announce_pin ON announcements(is_pinned);

-- ============================================================
-- 10. TASKS
-- ============================================================
CREATE TABLE IF NOT EXISTS tasks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  title VARCHAR(200) NOT NULL,
  description TEXT,
  creator_id UUID NOT NULL REFERENCES employees(id),
  assignee_id UUID REFERENCES employees(id),
  department_id UUID REFERENCES departments(id),
  priority VARCHAR(20) DEFAULT 'normal',     -- low,normal,high,urgent
  status VARCHAR(20) DEFAULT 'pending',      -- pending,in_progress,completed,cancelled
  due_date DATE,
  completed_at TIMESTAMPTZ,
  tags JSONB DEFAULT '[]',
  attachments JSONB DEFAULT '[]',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_tasks_creator ON tasks(creator_id);
CREATE INDEX idx_tasks_assignee ON tasks(assignee_id);
CREATE INDEX idx_tasks_status ON tasks(status);
CREATE INDEX idx_tasks_due ON tasks(due_date);

-- ============================================================
-- 11. TASK COMMENTS
-- ============================================================
CREATE TABLE IF NOT EXISTS task_comments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  author_id UUID NOT NULL REFERENCES employees(id),
  content TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_task_comments_task ON task_comments(task_id);

-- ============================================================
-- 12. DAILY REPORTS
-- ============================================================
CREATE TABLE IF NOT EXISTS daily_reports (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
  report_date DATE NOT NULL,
  content TEXT NOT NULL,
  tomorrow_plan TEXT,
  problems TEXT,
  mood INT DEFAULT 3,                        -- 1-5 心情指数
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(employee_id, report_date)
);

CREATE INDEX idx_daily_emp ON daily_reports(employee_id);
CREATE INDEX idx_daily_date ON daily_reports(report_date DESC);

-- ============================================================
-- 13. WEEKLY REPORTS
-- ============================================================
CREATE TABLE IF NOT EXISTS weekly_reports (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
  year INT NOT NULL,
  week INT NOT NULL,                         -- ISO week number
  week_start DATE NOT NULL,
  week_end DATE NOT NULL,
  content TEXT NOT NULL,
  next_week_plan TEXT,
  achievements TEXT,
  blockers TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(employee_id, year, week)
);

CREATE INDEX idx_weekly_emp ON weekly_reports(employee_id);
CREATE INDEX idx_weekly_year_week ON weekly_reports(year DESC, week DESC);

-- ============================================================
-- 14. FILES
-- ============================================================
CREATE TABLE IF NOT EXISTS files (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  original_name VARCHAR(255) NOT NULL,
  file_path TEXT NOT NULL,                   -- Supabase Storage path
  file_url TEXT,
  file_size BIGINT,
  mime_type VARCHAR(100),
  category VARCHAR(50) DEFAULT 'general',    -- general,contract,report,policy,other
  description TEXT,
  uploader_id UUID REFERENCES employees(id),
  department_id UUID REFERENCES departments(id),
  is_public BOOLEAN DEFAULT FALSE,
  download_count INT DEFAULT 0,
  tags JSONB DEFAULT '[]',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_files_uploader ON files(uploader_id);
CREATE INDEX idx_files_category ON files(category);
CREATE INDEX idx_files_dept ON files(department_id);
CREATE FULLTEXT INDEX IF NOT EXISTS idx_files_search ON files USING gin(to_tsvector('simple', name || ' ' || COALESCE(description, '')));

-- ============================================================
-- SEED: Default Roles
-- ============================================================
INSERT INTO roles (name, display_name, description, permissions) VALUES
('super_admin', '超级管理员', '系统最高权限，可操作所有功能', '["*"]'),
('hr', '人事专员', '负责人事管理、审批请假等', '["user:*","dept:read","pos:*","attendance:*","leave:*","report:read"]'),
('dept_manager', '部门经理', '负责部门内员工管理和任务分配', '["task:*","attendance:read","leave:approve_dept","report:read:subordinate"]'),
('employee', '普通员工', '基础员工权限', '["attendance:self","leave:self","task:self","report:self","announcement:read","file:read"]')
ON CONFLICT (name) DO NOTHING;

-- ============================================================
-- RLS POLICIES
-- ============================================================

-- Enable RLS on all tables
ALTER TABLE roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE departments ENABLE ROW LEVEL SECURITY;
ALTER TABLE positions ENABLE ROW LEVEL SECURITY;
ALTER TABLE employees ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE leave_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE approval_flows ENABLE ROW LEVEL SECURITY;
ALTER TABLE approval_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE task_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE weekly_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE files ENABLE ROW LEVEL SECURITY;

-- Helper function: get current employee
CREATE OR REPLACE FUNCTION get_current_employee_id()
RETURNS UUID AS $$
  SELECT id FROM employees WHERE user_id = auth.uid() LIMIT 1;
$$ LANGUAGE SQL SECURITY DEFINER STABLE;

-- Helper function: get current role
CREATE OR REPLACE FUNCTION get_current_role()
RETURNS TEXT AS $$
  SELECT r.name FROM employees e
  JOIN roles r ON r.id = e.role_id
  WHERE e.user_id = auth.uid() LIMIT 1;
$$ LANGUAGE SQL SECURITY DEFINER STABLE;

-- Helper function: is admin or HR
CREATE OR REPLACE FUNCTION is_admin_or_hr()
RETURNS BOOLEAN AS $$
  SELECT get_current_role() IN ('super_admin', 'hr');
$$ LANGUAGE SQL SECURITY DEFINER STABLE;

-- Helper function: is dept manager
CREATE OR REPLACE FUNCTION is_dept_manager()
RETURNS BOOLEAN AS $$
  SELECT get_current_role() IN ('super_admin', 'hr', 'dept_manager');
$$ LANGUAGE SQL SECURITY DEFINER STABLE;

-- ---- ROLES ----
CREATE POLICY "roles_read_all" ON roles FOR SELECT TO authenticated USING (true);
CREATE POLICY "roles_admin_write" ON roles FOR ALL TO authenticated
  USING (get_current_role() = 'super_admin');

-- ---- DEPARTMENTS ----
CREATE POLICY "depts_read_all" ON departments FOR SELECT TO authenticated USING (true);
CREATE POLICY "depts_admin_write" ON departments FOR ALL TO authenticated
  USING (is_admin_or_hr());

-- ---- POSITIONS ----
CREATE POLICY "pos_read_all" ON positions FOR SELECT TO authenticated USING (true);
CREATE POLICY "pos_admin_write" ON positions FOR ALL TO authenticated
  USING (is_admin_or_hr());

-- ---- EMPLOYEES ----
CREATE POLICY "emp_read_self" ON employees FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR is_dept_manager());
CREATE POLICY "emp_insert_admin" ON employees FOR INSERT TO authenticated
  WITH CHECK (is_admin_or_hr());
CREATE POLICY "emp_update_self_or_admin" ON employees FOR UPDATE TO authenticated
  USING (user_id = auth.uid() OR is_admin_or_hr());
CREATE POLICY "emp_delete_admin" ON employees FOR DELETE TO authenticated
  USING (get_current_role() = 'super_admin');

-- ---- ATTENDANCE ----
CREATE POLICY "att_read_self_or_mgr" ON attendance_records FOR SELECT TO authenticated
  USING (
    employee_id = get_current_employee_id()
    OR is_dept_manager()
  );
CREATE POLICY "att_insert_self" ON attendance_records FOR INSERT TO authenticated
  WITH CHECK (employee_id = get_current_employee_id());
CREATE POLICY "att_update_admin" ON attendance_records FOR UPDATE TO authenticated
  USING (is_admin_or_hr());

-- ---- LEAVE REQUESTS ----
CREATE POLICY "leave_read" ON leave_requests FOR SELECT TO authenticated
  USING (
    employee_id = get_current_employee_id()
    OR is_dept_manager()
  );
CREATE POLICY "leave_insert_self" ON leave_requests FOR INSERT TO authenticated
  WITH CHECK (employee_id = get_current_employee_id());
CREATE POLICY "leave_update" ON leave_requests FOR UPDATE TO authenticated
  USING (
    employee_id = get_current_employee_id()
    OR is_dept_manager()
  );

-- ---- APPROVAL FLOWS ----
CREATE POLICY "flow_read_all" ON approval_flows FOR SELECT TO authenticated USING (true);
CREATE POLICY "flow_write_admin" ON approval_flows FOR ALL TO authenticated
  USING (is_admin_or_hr());

-- ---- APPROVAL RECORDS ----
CREATE POLICY "approval_read" ON approval_records FOR SELECT TO authenticated
  USING (
    applicant_id = get_current_employee_id()
    OR is_dept_manager()
  );
CREATE POLICY "approval_insert_self" ON approval_records FOR INSERT TO authenticated
  WITH CHECK (applicant_id = get_current_employee_id());
CREATE POLICY "approval_update" ON approval_records FOR UPDATE TO authenticated
  USING (is_dept_manager());

-- ---- ANNOUNCEMENTS ----
CREATE POLICY "announce_read_published" ON announcements FOR SELECT TO authenticated
  USING (is_published = true OR is_admin_or_hr());
CREATE POLICY "announce_write_admin" ON announcements FOR ALL TO authenticated
  USING (is_admin_or_hr());

-- ---- TASKS ----
CREATE POLICY "tasks_read" ON tasks FOR SELECT TO authenticated
  USING (
    creator_id = get_current_employee_id()
    OR assignee_id = get_current_employee_id()
    OR is_dept_manager()
  );
CREATE POLICY "tasks_insert" ON tasks FOR INSERT TO authenticated
  WITH CHECK (creator_id = get_current_employee_id());
CREATE POLICY "tasks_update" ON tasks FOR UPDATE TO authenticated
  USING (
    creator_id = get_current_employee_id()
    OR assignee_id = get_current_employee_id()
    OR is_dept_manager()
  );
CREATE POLICY "tasks_delete" ON tasks FOR DELETE TO authenticated
  USING (creator_id = get_current_employee_id() OR is_admin_or_hr());

-- ---- TASK COMMENTS ----
CREATE POLICY "comments_read" ON task_comments FOR SELECT TO authenticated USING (true);
CREATE POLICY "comments_insert" ON task_comments FOR INSERT TO authenticated
  WITH CHECK (author_id = get_current_employee_id());
CREATE POLICY "comments_delete" ON task_comments FOR DELETE TO authenticated
  USING (author_id = get_current_employee_id() OR is_admin_or_hr());

-- ---- DAILY REPORTS ----
CREATE POLICY "daily_read" ON daily_reports FOR SELECT TO authenticated
  USING (
    employee_id = get_current_employee_id()
    OR is_dept_manager()
  );
CREATE POLICY "daily_write_self" ON daily_reports FOR INSERT TO authenticated
  WITH CHECK (employee_id = get_current_employee_id());
CREATE POLICY "daily_update_self" ON daily_reports FOR UPDATE TO authenticated
  USING (employee_id = get_current_employee_id());

-- ---- WEEKLY REPORTS ----
CREATE POLICY "weekly_read" ON weekly_reports FOR SELECT TO authenticated
  USING (
    employee_id = get_current_employee_id()
    OR is_dept_manager()
  );
CREATE POLICY "weekly_write_self" ON weekly_reports FOR INSERT TO authenticated
  WITH CHECK (employee_id = get_current_employee_id());
CREATE POLICY "weekly_update_self" ON weekly_reports FOR UPDATE TO authenticated
  USING (employee_id = get_current_employee_id());

-- ---- FILES ----
CREATE POLICY "files_read" ON files FOR SELECT TO authenticated
  USING (is_public = true OR uploader_id = get_current_employee_id() OR is_dept_manager());
CREATE POLICY "files_insert" ON files FOR INSERT TO authenticated
  WITH CHECK (uploader_id = get_current_employee_id());
CREATE POLICY "files_delete" ON files FOR DELETE TO authenticated
  USING (uploader_id = get_current_employee_id() OR is_admin_or_hr());

-- ============================================================
-- Storage Buckets (run in Supabase Dashboard or via API)
-- ============================================================
-- INSERT INTO storage.buckets (id, name, public) VALUES ('avatars', 'avatars', true);
-- INSERT INTO storage.buckets (id, name, public) VALUES ('oa-files', 'oa-files', false);

-- Storage RLS
-- CREATE POLICY "avatars_public_read" ON storage.objects FOR SELECT USING (bucket_id = 'avatars');
-- CREATE POLICY "avatars_upload_self" ON storage.objects FOR INSERT TO authenticated
--   WITH CHECK (bucket_id = 'avatars' AND auth.uid()::text = (storage.foldername(name))[1]);
-- CREATE POLICY "files_upload_auth" ON storage.objects FOR INSERT TO authenticated
--   WITH CHECK (bucket_id = 'oa-files');
-- CREATE POLICY "files_read_auth" ON storage.objects FOR SELECT TO authenticated
--   USING (bucket_id = 'oa-files');
