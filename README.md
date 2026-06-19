# 企业OA管理系统

基于 Vue3 + Vite + Pinia + Supabase + TailwindCSS 构建的完整企业办公自动化系统。

## 技术栈

| 技术 | 版本 | 用途 |
|------|------|------|
| Vue 3 | ^3.5 | 前端框架 (Composition API) |
| Vite | ^6.x | 构建工具 |
| Vue Router | ^4.x | 路由管理 |
| Pinia | ^3.x | 状态管理 |
| Supabase | ^2.x | 后端即服务 (Auth + DB + Storage) |
| TailwindCSS | ^4.x | UI样式 |
| Day.js | ^1.x | 日期处理 |
| @lucide/vue | latest | 图标库 |

## 功能模块

### 用户中心
- 注册 / 登录 / 退出
- 修改密码
- 编辑个人资料
- 上传头像 (Supabase Storage)

### 组织架构
- **部门管理**：树形结构，支持多级嵌套
- **职位管理**：职级体系
- **员工管理**：完整档案，归属部门/职位/角色

### 考勤管理
- 上班/下班打卡（自动计算迟到/早退）
- 月度考勤记录查看
- 考勤统计报表（管理员/HR）

### 请假管理
- 支持年假、病假、事假、调休
- 两级审批流程：部门主管 → 人事
- 申请/审批/撤销

### 审批中心
- 动态审批：请假、报销、出差、采购
- 审批流程可视化时间线
- 多步骤审批状态追踪

### 公告管理
- 发布/编辑/删除/撤回
- 类型分类：通知、紧急、政策、活动
- 置顶、过期时间设置

### 任务管理
- 看板视图（拖拽改状态）+ 列表视图
- 优先级、负责人、截止日期
- 任务评论

### 日报周报
- 日报/周报提交与历史查看
- 管理者查看下属报告
- 心情指数

### 文件中心
- 文件上传（Supabase Storage）
- 分类管理、搜索
- 安全下载（签名URL）

### 权限系统 (RBAC)
| 角色 | 权限范围 |
|------|---------|
| 超级管理员 | 全部功能 |
| HR (人事) | 组织管理、考勤、请假最终审批 |
| 部门经理 | 部门员工管理、请假初审、下属报告 |
| 普通员工 | 打卡、请假申请、任务、报告、文件 |

## 快速开始

### 1. 克隆项目
```bash
git clone <repo-url>
cd oa-system
npm install
```

### 2. 配置 Supabase

登录 [supabase.com](https://supabase.com)，创建新项目，然后：

```bash
cp .env.example .env
```

编辑 `.env` 填入你的项目 URL 和 anon key：
```
VITE_SUPABASE_URL=https://xxxx.supabase.co
VITE_SUPABASE_ANON_KEY=eyJxxxxx
```

### 3. 初始化数据库

在 Supabase Dashboard → SQL Editor 中依次执行：
1. `supabase/schema.sql` — 建表 + RLS策略 + 默认角色
2. 在前端「注册」页面注册一个账号（如 admin@company.com）
3. 打开 `supabase/setup_admin.sql`，将其中的 `YOUR_AUTH_USER_ID` 替换为
   该账号在 Authentication → Users 中的 UUID，然后执行该脚本
   （会创建对应的 employees 记录、绑定超级管理员角色，并自动创建
   Storage Bucket 与示例部门/职位数据）

### 4. 配置 Storage（如未通过 setup_admin.sql 自动创建）

在 Supabase Dashboard → Storage 中创建两个 Bucket：
- `avatars`（Public）
- `oa-files`（Private）

### 5. 启动开发服务器
```bash
npm run dev
```

打开 http://localhost:5173

### 6. 构建生产版本
```bash
npm run build
npm run preview
```

## 项目结构

```
src/
├── api/                    # API 封装层
│   ├── index.js            # Leave / Approval / Announcement / Task / Report / Files
│   ├── org.js              # Employees / Departments / Positions
│   └── attendance.js       # Attendance clock & stats
├── components/
│   ├── common/             # 通用组件
│   │   ├── Modal.vue
│   │   ├── Pagination.vue
│   │   ├── StatusBadge.vue
│   │   ├── EmptyState.vue
│   │   ├── ConfirmDialog.vue
│   │   ├── DeptTree.vue
│   │   └── DeptTreeNode.vue
│   └── layout/
│       └── AppLayout.vue   # 主布局（侧边栏 + Header）
├── composables/
│   ├── usePermission.js    # RBAC 权限钩子
│   ├── usePagination.js    # 分页钩子
│   └── useDebounce.js      # 防抖钩子
├── lib/
│   └── supabase.js         # Supabase 客户端
├── router/
│   └── index.js            # 路由 + 导航守卫
├── stores/
│   ├── auth.js             # 认证 store
│   └── app.js              # 全局 UI store（Toast等）
├── utils/
│   └── format.js           # 格式化工具
└── views/
    ├── auth/               # 登录 / 注册 / 个人资料
    ├── dashboard/          # 工作台
    ├── org/                # 组织架构
    ├── attendance/         # 考勤
    ├── leave/              # 请假
    ├── approval/           # 审批
    ├── announcement/       # 公告
    ├── task/               # 任务
    ├── report/             # 日报周报
    ├── files/              # 文件中心
    └── admin/              # 系统管理
```

## 数据库表

| 表名 | 说明 |
|------|------|
| roles | 角色 |
| departments | 部门（树形） |
| positions | 职位 |
| employees | 员工档案 |
| attendance_records | 考勤记录 |
| leave_requests | 请假申请 |
| approval_flows | 审批流程定义 |
| approval_records | 审批记录 |
| announcements | 公告 |
| tasks | 任务 |
| task_comments | 任务评论 |
| daily_reports | 日报 |
| weekly_reports | 周报 |
| files | 文件元数据 |

所有表均已配置 **RLS（行级安全策略）**。

## 环境变量

| 变量 | 说明 |
|------|------|
| VITE_SUPABASE_URL | Supabase 项目 URL |
| VITE_SUPABASE_ANON_KEY | Supabase 匿名 Key |

## License

MIT
