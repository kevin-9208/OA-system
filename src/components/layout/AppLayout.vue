<template>
  <div class="flex h-screen overflow-hidden bg-slate-50">
    <!-- Sidebar -->
    <aside
      :class="['flex-shrink-0 flex flex-col bg-[#0f172a] transition-all duration-300', appStore.sidebarCollapsed ? 'w-16' : 'w-60']"
    >
      <!-- Logo -->
      <div class="flex items-center h-16 px-4 border-b border-slate-700/50 gap-3">
        <div class="w-8 h-8 rounded-lg bg-blue-500 flex items-center justify-center flex-shrink-0">
          <span class="text-white font-bold text-sm">OA</span>
        </div>
        <span v-if="!appStore.sidebarCollapsed" class="text-white font-semibold text-sm truncate">企业OA管理系统</span>
      </div>

      <!-- Nav -->
      <nav class="flex-1 overflow-y-auto py-4 px-2">
        <template v-for="item in navItems" :key="item.name">
          <!-- Group label -->
          <div v-if="item.group && !appStore.sidebarCollapsed" class="px-3 pt-4 pb-1">
            <span class="text-xs font-semibold text-slate-500 uppercase tracking-wider">{{ item.label }}</span>
          </div>
          
          <!-- Single item -->
          <router-link
            v-if="!item.children"
            :to="item.path"
            :title="appStore.sidebarCollapsed ? item.name : ''"
            :class="['flex items-center gap-3 px-3 py-2 rounded-lg mb-0.5 transition-colors text-sm font-medium',
              isActive(item.path)
                ? 'bg-blue-600 text-white'
                : 'text-slate-400 hover:text-white hover:bg-slate-700/50']"
          >
            <component :is="getIcon(item.icon)" class="w-5 h-5 flex-shrink-0" />
            <span v-if="!appStore.sidebarCollapsed">{{ item.name }}</span>
          </router-link>
          
          <!-- Group with children -->
          <template v-if="item.children">
            <div v-for="child in item.children" :key="child.path">
              <router-link
                :to="child.path"
                :title="appStore.sidebarCollapsed ? child.name : ''"
                :class="['flex items-center gap-3 px-3 py-2 rounded-lg mb-0.5 transition-colors text-sm font-medium',
                  isActive(child.path)
                    ? 'bg-blue-600 text-white'
                    : 'text-slate-400 hover:text-white hover:bg-slate-700/50']"
              >
                <component :is="getIcon(child.icon)" class="w-4 h-4 flex-shrink-0 ml-1" />
                <span v-if="!appStore.sidebarCollapsed">{{ child.name }}</span>
              </router-link>
            </div>
          </template>
        </template>
      </nav>

      <!-- User info -->
      <div class="border-t border-slate-700/50 p-3">
        <div class="flex items-center gap-3">
          <div class="w-8 h-8 rounded-full bg-blue-500 flex items-center justify-center flex-shrink-0 overflow-hidden">
            <img v-if="authStore.avatarUrl" :src="authStore.avatarUrl" class="w-full h-full object-cover" />
            <span v-else class="text-white text-xs font-medium">{{ authStore.displayName.charAt(0) }}</span>
          </div>
          <div v-if="!appStore.sidebarCollapsed" class="flex-1 min-w-0">
            <div class="text-sm font-medium text-white truncate">{{ authStore.displayName }}</div>
            <div class="text-xs text-slate-400 truncate">{{ authStore.role?.display_name }}</div>
          </div>
          <button
            v-if="!appStore.sidebarCollapsed"
            @click="handleLogout"
            class="text-slate-400 hover:text-white transition-colors flex-shrink-0"
            title="退出登录"
          >
            <LogOut class="w-4 h-4" />
          </button>
        </div>
      </div>
    </aside>

    <!-- Main -->
    <div class="flex-1 flex flex-col overflow-hidden">
      <!-- Topbar -->
      <header class="h-16 bg-white border-b border-slate-200 flex items-center justify-between px-6 flex-shrink-0">
        <div class="flex items-center gap-4">
          <button @click="appStore.toggleSidebar()" class="text-slate-500 hover:text-slate-700">
            <Menu class="w-5 h-5" />
          </button>
          <!-- Breadcrumb -->
          <nav class="text-sm text-slate-500">
            <span>{{ currentPageTitle }}</span>
          </nav>
        </div>
        <div class="flex items-center gap-3">
          <!-- Clock -->
          <span class="text-sm text-slate-500 font-mono">{{ currentTime }}</span>
          <!-- Profile link -->
          <router-link to="/profile" class="flex items-center gap-2 hover:opacity-80 transition-opacity">
            <div class="w-8 h-8 rounded-full bg-blue-500 flex items-center justify-center overflow-hidden">
              <img v-if="authStore.avatarUrl" :src="authStore.avatarUrl" class="w-full h-full object-cover" />
              <span v-else class="text-white text-xs font-medium">{{ authStore.displayName.charAt(0) }}</span>
            </div>
          </router-link>
        </div>
      </header>

      <!-- Page content -->
      <main class="flex-1 overflow-y-auto p-6">
        <router-view />
      </main>
    </div>

    <!-- Toast notifications -->
    <div class="fixed bottom-6 right-6 flex flex-col gap-2 z-50">
      <TransitionGroup name="toast">
        <div
          v-for="toast in appStore.toasts"
          :key="toast.id"
          :class="['flex items-center gap-3 px-4 py-3 rounded-xl shadow-lg text-sm font-medium min-w-64 max-w-sm',
            toast.type === 'success' ? 'bg-emerald-500 text-white' :
            toast.type === 'error' ? 'bg-red-500 text-white' :
            toast.type === 'warning' ? 'bg-amber-400 text-white' :
            'bg-slate-800 text-white']"
        >
          <CheckCircle v-if="toast.type === 'success'" class="w-4 h-4 flex-shrink-0" />
          <XCircle v-else-if="toast.type === 'error'" class="w-4 h-4 flex-shrink-0" />
          <AlertCircle v-else class="w-4 h-4 flex-shrink-0" />
          <span>{{ toast.message }}</span>
          <button @click="appStore.removeToast(toast.id)" class="ml-auto opacity-70 hover:opacity-100">
            <X class="w-3 h-3" />
          </button>
        </div>
      </TransitionGroup>
    </div>
  </div>
</template>

<script setup>
import { computed, ref, onMounted, onUnmounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import {
  LayoutDashboard, Building2, Clock, CalendarOff, CheckSquare,
  Megaphone, ListTodo, FileText, FolderOpen, Settings,
  Users, Briefcase, UserCheck, BarChart3, Send, GitBranch,
  Menu, LogOut, CheckCircle, XCircle, AlertCircle, X
} from '@lucide/vue'

const route = useRoute()
const router = useRouter()
const authStore = useAuthStore()
const appStore = useAppStore()

const icons = {
  LayoutDashboard, Building2, Clock, CalendarOff, CheckSquare,
  Megaphone, ListTodo, FileText, FolderOpen, Settings,
  Users, Briefcase, UserCheck, BarChart3, Send, GitBranch
}

function getIcon(name) {
  return icons[name] || LayoutDashboard
}

const currentTime = ref('')
let timer = null

onMounted(() => {
  timer = setInterval(() => {
    currentTime.value = new Date().toLocaleTimeString('zh-CN', { hour12: false })
  }, 1000)
  currentTime.value = new Date().toLocaleTimeString('zh-CN', { hour12: false })
})

onUnmounted(() => clearInterval(timer))

const currentPageTitle = computed(() => route.meta?.title || '')

function isActive(path) {
  return route.path === path || route.path.startsWith(path + '/')
}

const navItems = computed(() => {
  const isAdmin = authStore.isAdmin
  const isHR = authStore.isHR
  const isManager = authStore.isManager

  const items = [
    { name: '工作台', path: '/dashboard', icon: 'LayoutDashboard' },
    {
      group: true, label: '组织管理',
      children: [
        ...(isHR ? [{ name: '部门管理', path: '/org/departments', icon: 'Building2' }] : []),
        ...(isHR ? [{ name: '职位管理', path: '/org/positions', icon: 'Briefcase' }] : []),
        ...(isManager ? [{ name: '员工管理', path: '/org/employees', icon: 'Users' }] : []),
      ]
    },
    {
      group: true, label: '日常事务',
      children: [
        { name: '考勤打卡', path: '/attendance', icon: 'Clock' },
        { name: '请假申请', path: '/leave', icon: 'CalendarOff' },
        { name: '审批中心', path: '/approval', icon: 'CheckSquare' },
      ]
    },
    {
      group: true, label: '协作办公',
      children: [
        { name: '公告通知', path: '/announcements', icon: 'Megaphone' },
        { name: '任务管理', path: '/tasks', icon: 'ListTodo' },
        { name: '日报周报', path: '/reports/daily', icon: 'FileText' },
        { name: '文件中心', path: '/files', icon: 'FolderOpen' },
      ]
    },
    ...(isAdmin ? [{
      group: true, label: '系统管理',
      children: [
        { name: '角色权限', path: '/admin/roles', icon: 'UserCheck' },
        { name: '审批流程', path: '/admin/approval-flows', icon: 'GitBranch' },
      ]
    }] : [])
  ]
  
  return items.filter(item => {
    if (item.children) {
      item.children = item.children.filter(c => c)
      return item.children.length > 0
    }
    return true
  })
})

async function handleLogout() {
  await authStore.logout()
  router.push('/auth/login')
}
</script>

<style scoped>
.toast-enter-active, .toast-leave-active { transition: all 0.3s ease; }
.toast-enter-from { opacity: 0; transform: translateX(100%); }
.toast-leave-to { opacity: 0; transform: translateX(100%); }
</style>
