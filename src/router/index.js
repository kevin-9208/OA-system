import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const routes = [
  {
    path: '/auth',
    component: () => import('@/views/auth/AuthLayout.vue'),
    children: [
      { path: 'login', name: 'Login', component: () => import('@/views/auth/LoginView.vue') },
      { path: 'register', name: 'Register', component: () => import('@/views/auth/RegisterView.vue') },
    ],
    meta: { guest: true }
  },
  {
    path: '/',
    component: () => import('@/components/layout/AppLayout.vue'),
    meta: { requiresAuth: true },
    children: [
      { path: '', redirect: '/dashboard' },
      {
        path: 'dashboard',
        name: 'Dashboard',
        component: () => import('@/views/dashboard/DashboardView.vue'),
        meta: { title: '工作台', icon: 'LayoutDashboard' }
      },
      // Profile
      {
        path: 'profile',
        name: 'Profile',
        component: () => import('@/views/auth/ProfileView.vue'),
        meta: { title: '个人资料' }
      },
      // Org
      {
        path: 'org',
        meta: { title: '组织架构', icon: 'Building2', group: 'org' },
        children: [
          { path: 'departments', name: 'Departments', component: () => import('@/views/org/DepartmentsView.vue'), meta: { title: '部门管理', roles: ['super_admin','hr'] } },
          { path: 'positions', name: 'Positions', component: () => import('@/views/org/PositionsView.vue'), meta: { title: '职位管理', roles: ['super_admin','hr'] } },
          { path: 'employees', name: 'Employees', component: () => import('@/views/org/EmployeesView.vue'), meta: { title: '员工管理', roles: ['super_admin','hr','dept_manager'] } },
          { path: 'employees/:id', name: 'EmployeeDetail', component: () => import('@/views/org/EmployeeDetailView.vue'), meta: { title: '员工详情' } },
        ]
      },
      // Attendance
      {
        path: 'attendance',
        meta: { title: '考勤管理', icon: 'Clock', group: 'attendance' },
        children: [
          { path: '', name: 'Attendance', component: () => import('@/views/attendance/AttendanceView.vue'), meta: { title: '打卡记录' } },
          { path: 'stats', name: 'AttendanceStats', component: () => import('@/views/attendance/AttendanceStatsView.vue'), meta: { title: '考勤统计' } },
        ]
      },
      // Leave
      {
        path: 'leave',
        meta: { title: '请假管理', icon: 'CalendarOff', group: 'leave' },
        children: [
          { path: '', name: 'Leave', component: () => import('@/views/leave/LeaveView.vue'), meta: { title: '我的请假' } },
          { path: 'apply', name: 'LeaveApply', component: () => import('@/views/leave/LeaveApplyView.vue'), meta: { title: '申请请假' } },
          { path: 'approve', name: 'LeaveApprove', component: () => import('@/views/leave/LeaveApproveView.vue'), meta: { title: '审批请假', roles: ['super_admin','hr','dept_manager'] } },
        ]
      },
      // Approval
      {
        path: 'approval',
        meta: { title: '审批中心', icon: 'CheckSquare', group: 'approval' },
        children: [
          { path: '', name: 'Approval', component: () => import('@/views/approval/ApprovalView.vue'), meta: { title: '我的审批' } },
          { path: 'apply', name: 'ApprovalApply', component: () => import('@/views/approval/ApprovalApplyView.vue'), meta: { title: '发起申请' } },
          { path: ':id', name: 'ApprovalDetail', component: () => import('@/views/approval/ApprovalDetailView.vue'), meta: { title: '申请详情' } },
        ]
      },
      // Announcements
      {
        path: 'announcements',
        meta: { title: '公告管理', icon: 'Megaphone', group: 'announcement' },
        children: [
          { path: '', name: 'Announcements', component: () => import('@/views/announcement/AnnouncementsView.vue'), meta: { title: '公告列表' } },
          { path: ':id', name: 'AnnouncementDetail', component: () => import('@/views/announcement/AnnouncementDetailView.vue'), meta: { title: '公告详情' } },
          { path: 'manage', name: 'AnnouncementManage', component: () => import('@/views/announcement/AnnouncementManageView.vue'), meta: { title: '管理公告', roles: ['super_admin','hr'] } },
        ]
      },
      // Tasks
      {
        path: 'tasks',
        meta: { title: '任务管理', icon: 'ListTodo', group: 'task' },
        children: [
          { path: '', name: 'Tasks', component: () => import('@/views/task/TasksView.vue'), meta: { title: '任务看板' } },
          { path: ':id', name: 'TaskDetail', component: () => import('@/views/task/TaskDetailView.vue'), meta: { title: '任务详情' } },
        ]
      },
      // Reports
      {
        path: 'reports',
        meta: { title: '日报周报', icon: 'FileText', group: 'report' },
        children: [
          { path: 'daily', name: 'DailyReport', component: () => import('@/views/report/DailyReportView.vue'), meta: { title: '日报' } },
          { path: 'weekly', name: 'WeeklyReport', component: () => import('@/views/report/WeeklyReportView.vue'), meta: { title: '周报' } },
          { path: 'subordinates', name: 'SubordinateReports', component: () => import('@/views/report/SubordinateReportsView.vue'), meta: { title: '下属报告', roles: ['super_admin','hr','dept_manager'] } },
        ]
      },
      // Files
      {
        path: 'files',
        name: 'Files',
        component: () => import('@/views/files/FilesView.vue'),
        meta: { title: '文件中心', icon: 'FolderOpen', group: 'file' }
      },
      // Admin
      {
        path: 'admin',
        meta: { title: '系统设置', icon: 'Settings', group: 'admin', roles: ['super_admin'] },
        children: [
          { path: 'roles', name: 'AdminRoles', component: () => import('@/views/admin/RolesView.vue'), meta: { title: '角色权限' } },
          { path: 'approval-flows', name: 'ApprovalFlows', component: () => import('@/views/admin/ApprovalFlowsView.vue'), meta: { title: '审批流程' } },
        ]
      },
    ]
  },
  { path: '/:pathMatch(.*)*', redirect: '/dashboard' }
]

const router = createRouter({
  history: createWebHistory(),
  routes,
  scrollBehavior: () => ({ top: 0 })
})

router.beforeEach(async (to, from, next) => {
  const authStore = useAuthStore()

  if (!authStore.initialized) {
    await authStore.init()
  }

  if (to.meta.requiresAuth && !authStore.isLoggedIn) {
    return next({ name: 'Login', query: { redirect: to.fullPath } })
  }

  if (to.meta.guest && authStore.isLoggedIn) {
    return next({ path: '/dashboard' })
  }

  // Role-based access
  if (to.meta.roles && authStore.role) {
    if (!to.meta.roles.includes(authStore.role.name) && authStore.role.name !== 'super_admin') {
      return next({ path: '/dashboard' })
    }
  }

  next()
})

export default router
