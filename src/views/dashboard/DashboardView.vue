<template>
  <div class="space-y-6">
    <!-- Welcome header -->
    <div class="card p-6 bg-gradient-to-r from-blue-600 to-indigo-600 text-white border-0">
      <div class="flex items-start justify-between">
        <div>
          <h2 class="text-xl font-semibold">{{ greeting }}，{{ authStore.displayName }} 👋</h2>
          <p class="text-blue-100 text-sm mt-1">{{ today }} · {{ authStore.role?.display_name }}</p>
        </div>
        <div class="text-right">
          <p class="text-blue-100 text-xs">今日出勤</p>
          <p class="text-2xl font-bold">{{ todayAttendance }}</p>
        </div>
      </div>

      <!-- Quick clock in/out -->
      <div class="flex items-center gap-3 mt-4">
        <button
          @click="handleClockIn"
          :disabled="!!todayRecord?.clock_in || clockLoading"
          :class="['flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-medium transition-colors',
            todayRecord?.clock_in
              ? 'bg-white/20 text-white/50 cursor-not-allowed'
              : 'bg-white text-blue-600 hover:bg-blue-50']"
        >
          <LogIn class="w-4 h-4" />
          {{ todayRecord?.clock_in ? '已上班打卡 ' + formatTime(todayRecord.clock_in) : '上班打卡' }}
        </button>
        <button
          @click="handleClockOut"
          :disabled="!todayRecord?.clock_in || !!todayRecord?.clock_out || clockLoading"
          :class="['flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-medium transition-colors',
            !todayRecord?.clock_in || todayRecord?.clock_out
              ? 'bg-white/20 text-white/50 cursor-not-allowed'
              : 'bg-white text-blue-600 hover:bg-blue-50']"
        >
          <LogOut class="w-4 h-4" />
          {{ todayRecord?.clock_out ? '已下班打卡 ' + formatTime(todayRecord.clock_out) : '下班打卡' }}
        </button>
      </div>
    </div>

    <!-- Stats row -->
    <div class="grid grid-cols-2 lg:grid-cols-4 gap-4">
      <div v-for="stat in stats" :key="stat.label" class="card p-4">
        <div class="flex items-center justify-between mb-2">
          <span class="text-sm text-slate-500">{{ stat.label }}</span>
          <div :class="['w-8 h-8 rounded-lg flex items-center justify-center', stat.bg]">
            <component :is="stat.icon" :class="['w-4 h-4', stat.color]" />
          </div>
        </div>
        <p class="text-2xl font-bold text-slate-900">{{ stat.value }}</p>
        <p class="text-xs text-slate-400 mt-0.5">{{ stat.sub }}</p>
      </div>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
      <!-- Pending tasks -->
      <div class="card p-5 lg:col-span-2">
        <div class="flex items-center justify-between mb-4">
          <h3 class="font-semibold text-slate-900">我的任务</h3>
          <router-link to="/tasks" class="text-blue-600 text-sm hover:underline">查看全部</router-link>
        </div>
        <div v-if="myTasks.length === 0" class="text-slate-400 text-sm text-center py-8">暂无待处理任务</div>
        <div v-else class="space-y-3">
          <div v-for="task in myTasks" :key="task.id" class="flex items-center gap-3 p-3 rounded-lg hover:bg-slate-50 cursor-pointer" @click="router.push('/tasks/' + task.id)">
            <div :class="['w-2 h-2 rounded-full flex-shrink-0', priorityColor(task.priority)]"></div>
            <div class="flex-1 min-w-0">
              <p class="text-sm font-medium text-slate-800 truncate">{{ task.title }}</p>
              <p class="text-xs text-slate-400">{{ task.due_date ? '截止 ' + task.due_date : '无截止日期' }}</p>
            </div>
            <span :class="['text-xs px-2 py-0.5 rounded-full', statusBadge(task.status)]">{{ statusText(task.status) }}</span>
          </div>
        </div>
      </div>

      <!-- Announcements -->
      <div class="card p-5">
        <div class="flex items-center justify-between mb-4">
          <h3 class="font-semibold text-slate-900">最新公告</h3>
          <router-link to="/announcements" class="text-blue-600 text-sm hover:underline">更多</router-link>
        </div>
        <div v-if="latestAnnouncements.length === 0" class="text-slate-400 text-sm text-center py-8">暂无公告</div>
        <div v-else class="space-y-3">
          <router-link
            v-for="a in latestAnnouncements"
            :key="a.id"
            :to="'/announcements/' + a.id"
            class="block p-3 rounded-lg hover:bg-slate-50 group"
          >
            <div class="flex items-start gap-2">
              <Pin v-if="a.is_pinned" class="w-3 h-3 text-red-400 flex-shrink-0 mt-0.5" />
              <p class="text-sm text-slate-800 group-hover:text-blue-600 line-clamp-2 transition-colors">{{ a.title }}</p>
            </div>
            <p class="text-xs text-slate-400 mt-1">{{ formatDate(a.published_at) }}</p>
          </router-link>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { attendanceApi } from '@/api/attendance'
import { taskApi, announcementApi } from '@/api/index'
import dayjs from 'dayjs'
import { LogIn, LogOut, CheckSquare, Clock, FileText, CalendarOff, Pin } from '@lucide/vue'

const router = useRouter()
const authStore = useAuthStore()
const appStore = useAppStore()

const todayRecord = ref(null)
const clockLoading = ref(false)
const myTasks = ref([])
const latestAnnouncements = ref([])
const monthStats = ref({})

const today = dayjs().format('YYYY年MM月DD日 dddd')
const greeting = computed(() => {
  const h = new Date().getHours()
  if (h < 12) return '早上好'
  if (h < 18) return '下午好'
  return '晚上好'
})

const todayAttendance = computed(() => {
  if (!todayRecord.value?.clock_in) return '未打卡'
  if (!todayRecord.value?.clock_out) return '已上班'
  return `${todayRecord.value.work_hours}h`
})

const stats = computed(() => [
  { label: '本月出勤', value: monthStats.value.total || 0, sub: `正常${monthStats.value.normal || 0}天`, icon: Clock, bg: 'bg-blue-50', color: 'text-blue-500' },
  { label: '本月迟到', value: monthStats.value.late || 0, sub: '次', icon: Clock, bg: 'bg-amber-50', color: 'text-amber-500' },
  { label: '待处理任务', value: myTasks.value.filter(t => t.status === 'pending').length, sub: '个', icon: CheckSquare, bg: 'bg-purple-50', color: 'text-purple-500' },
  { label: '年假余额', value: authStore.employee?.annual_leave_days || 0, sub: '天', icon: CalendarOff, bg: 'bg-emerald-50', color: 'text-emerald-500' },
])

function formatTime(ts) { return ts ? dayjs(ts).format('HH:mm') : '' }
function formatDate(ts) { return ts ? dayjs(ts).format('MM-DD') : '' }
function priorityColor(p) {
  return { low: 'bg-slate-300', normal: 'bg-blue-400', high: 'bg-amber-400', urgent: 'bg-red-400' }[p] || 'bg-slate-300'
}
function statusText(s) {
  return { pending: '待处理', in_progress: '进行中', completed: '已完成', cancelled: '已取消' }[s] || s
}
function statusBadge(s) {
  return { pending: 'bg-slate-100 text-slate-600', in_progress: 'bg-blue-100 text-blue-600', completed: 'bg-emerald-100 text-emerald-600', cancelled: 'bg-red-100 text-red-600' }[s] || 'badge-gray'
}

async function handleClockIn() {
  if (!authStore.employee) return
  clockLoading.value = true
  try {
    const { data, error } = await attendanceApi.clockIn(authStore.employee.id)
    if (error) throw error
    todayRecord.value = data
    appStore.success(data.late_minutes > 0 ? `打卡成功，迟到${data.late_minutes}分钟` : '上班打卡成功！')
  } catch (err) {
    appStore.error('打卡失败: ' + err.message)
  } finally {
    clockLoading.value = false
  }
}

async function handleClockOut() {
  if (!authStore.employee) return
  clockLoading.value = true
  try {
    const { data, error } = await attendanceApi.clockOut(authStore.employee.id)
    if (error) throw error
    todayRecord.value = data
    appStore.success('下班打卡成功！')
  } catch (err) {
    appStore.error('打卡失败: ' + err.message)
  } finally {
    clockLoading.value = false
  }
}

onMounted(async () => {
  if (!authStore.employee) return

  // Today's attendance
  const { data } = await attendanceApi.getTodayRecord(authStore.employee.id)
  todayRecord.value = data

  // Month stats
  const now = new Date()
  monthStats.value = await attendanceApi.getStats(authStore.employee.id, now.getFullYear(), now.getMonth() + 1)

  // Tasks
  const { data: tasks } = await taskApi.list({ assigneeId: authStore.employee.id })
  myTasks.value = (tasks || []).filter(t => t.status !== 'completed' && t.status !== 'cancelled').slice(0, 5)

  // Announcements
  const { data: anns } = await announcementApi.list({ published: true, pageSize: 5 })
  latestAnnouncements.value = anns || []
})
</script>
