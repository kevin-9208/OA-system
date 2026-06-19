<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">考勤打卡</h1>
      <span class="text-slate-400 text-sm">{{ today }}</span>
    </div>

    <!-- Clock card -->
    <div class="card p-8 text-center max-w-md mx-auto">
      <div class="text-5xl font-mono font-bold text-slate-900 mb-1">{{ currentTime }}</div>
      <div class="text-slate-400 text-sm mb-8">{{ today }}</div>

      <div class="flex gap-4 justify-center mb-8">
        <button @click="clockIn" :disabled="!!todayRecord?.clock_in || loading"
          :class="['flex-1 py-3 rounded-xl font-semibold text-sm flex items-center justify-center gap-2 transition-all',
            todayRecord?.clock_in
              ? 'bg-slate-100 text-slate-400 cursor-not-allowed'
              : 'bg-blue-600 text-white hover:bg-blue-700 shadow-lg shadow-blue-200']">
          <LogIn class="w-5 h-5" />
          {{ todayRecord?.clock_in ? '已上班打卡' : '上班打卡' }}
        </button>
        <button @click="clockOut" :disabled="!todayRecord?.clock_in || !!todayRecord?.clock_out || loading"
          :class="['flex-1 py-3 rounded-xl font-semibold text-sm flex items-center justify-center gap-2 transition-all',
            !todayRecord?.clock_in || todayRecord?.clock_out
              ? 'bg-slate-100 text-slate-400 cursor-not-allowed'
              : 'bg-emerald-600 text-white hover:bg-emerald-700 shadow-lg shadow-emerald-200']">
          <LogOut class="w-5 h-5" />
          {{ todayRecord?.clock_out ? '已下班打卡' : '下班打卡' }}
        </button>
      </div>

      <!-- Today status -->
      <div class="grid grid-cols-3 gap-4 text-sm">
        <div class="bg-slate-50 rounded-xl p-3">
          <p class="text-slate-400 text-xs mb-1">上班时间</p>
          <p class="font-semibold text-slate-800">{{ todayRecord?.clock_in ? fmtTime(todayRecord.clock_in) : '—' }}</p>
        </div>
        <div class="bg-slate-50 rounded-xl p-3">
          <p class="text-slate-400 text-xs mb-1">下班时间</p>
          <p class="font-semibold text-slate-800">{{ todayRecord?.clock_out ? fmtTime(todayRecord.clock_out) : '—' }}</p>
        </div>
        <div class="bg-slate-50 rounded-xl p-3">
          <p class="text-slate-400 text-xs mb-1">工作时长</p>
          <p class="font-semibold text-slate-800">{{ todayRecord?.work_hours ? todayRecord.work_hours + 'h' : '—' }}</p>
        </div>
      </div>

      <div v-if="todayRecord?.status && todayRecord.status !== 'normal'" class="mt-4">
        <StatusBadge type="attendance" :value="todayRecord.status" />
        <span v-if="todayRecord.late_minutes > 0" class="text-xs text-slate-400 ml-2">迟到 {{ todayRecord.late_minutes }} 分钟</span>
        <span v-if="todayRecord.early_leave_minutes > 0" class="text-xs text-slate-400 ml-2">早退 {{ todayRecord.early_leave_minutes }} 分钟</span>
      </div>
    </div>

    <!-- Monthly records -->
    <div class="card">
      <div class="flex items-center justify-between p-4 border-b border-slate-100">
        <h3 class="font-semibold text-slate-800">本月打卡记录</h3>
        <div class="flex items-center gap-2">
          <button @click="prevMonth" class="p-1 hover:bg-slate-100 rounded"><ChevronLeft class="w-4 h-4" /></button>
          <span class="text-sm font-medium w-24 text-center">{{ year }}年{{ month }}月</span>
          <button @click="nextMonth" class="p-1 hover:bg-slate-100 rounded"><ChevronRight class="w-4 h-4" /></button>
        </div>
      </div>
      <!-- Stats bar -->
      <div class="grid grid-cols-5 gap-0 border-b border-slate-100">
        <div v-for="s in monthStats" :key="s.label" class="text-center py-3 border-r border-slate-100 last:border-r-0">
          <p class="text-lg font-bold" :class="s.color">{{ s.value }}</p>
          <p class="text-xs text-slate-400">{{ s.label }}</p>
        </div>
      </div>
      <div class="table-wrapper border-0 rounded-none">
        <table>
          <thead><tr><th>日期</th><th>上班打卡</th><th>下班打卡</th><th>工时</th><th>迟到</th><th>早退</th><th>状态</th></tr></thead>
          <tbody>
            <tr v-if="records.length === 0"><td colspan="7" class="text-center py-8 text-slate-400">暂无记录</td></tr>
            <tr v-for="r in records" :key="r.id">
              <td class="font-mono text-xs">{{ r.work_date }}</td>
              <td>{{ r.clock_in ? fmtTime(r.clock_in) : '—' }}</td>
              <td>{{ r.clock_out ? fmtTime(r.clock_out) : '—' }}</td>
              <td>{{ r.work_hours ? r.work_hours + 'h' : '—' }}</td>
              <td :class="r.late_minutes > 0 ? 'text-amber-500' : ''">{{ r.late_minutes > 0 ? r.late_minutes + '分钟' : '—' }}</td>
              <td :class="r.early_leave_minutes > 0 ? 'text-amber-500' : ''">{{ r.early_leave_minutes > 0 ? r.early_leave_minutes + '分钟' : '—' }}</td>
              <td><StatusBadge type="attendance" :value="r.status" /></td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, onUnmounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { attendanceApi } from '@/api/attendance'
import dayjs from 'dayjs'
import { LogIn, LogOut, ChevronLeft, ChevronRight } from '@lucide/vue'
import StatusBadge from '@/components/common/StatusBadge.vue'

const authStore = useAuthStore()
const appStore = useAppStore()

const todayRecord = ref(null)
const records = ref([])
const loading = ref(false)
const currentTime = ref('')
const year = ref(new Date().getFullYear())
const month = ref(new Date().getMonth() + 1)
const today = dayjs().format('YYYY年MM月DD日 dddd')

let timer = null
onMounted(() => {
  timer = setInterval(() => { currentTime.value = dayjs().format('HH:mm:ss') }, 1000)
  currentTime.value = dayjs().format('HH:mm:ss')
  loadData()
})
onUnmounted(() => clearInterval(timer))

const fmtTime = ts => dayjs(ts).format('HH:mm')

const monthStats = computed(() => {
  const r = records.value
  return [
    { label:'出勤', value: r.length, color:'text-blue-600' },
    { label:'正常', value: r.filter(x=>x.status==='normal').length, color:'text-emerald-600' },
    { label:'迟到', value: r.filter(x=>x.status==='late').length, color:'text-amber-500' },
    { label:'早退', value: r.filter(x=>x.status==='early_leave').length, color:'text-orange-500' },
    { label:'缺勤', value: r.filter(x=>x.status==='absent').length, color:'text-red-500' },
  ]
})

async function loadData() {
  if (!authStore.employee) return
  const [today_, monthly] = await Promise.all([
    attendanceApi.getTodayRecord(authStore.employee.id),
    attendanceApi.getMonthRecords(authStore.employee.id, year.value, month.value)
  ])
  todayRecord.value = today_.data
  records.value = (monthly.data || []).reverse()
}

async function clockIn() {
  loading.value = true
  try {
    const { data, error } = await attendanceApi.clockIn(authStore.employee.id)
    if (error) throw error
    todayRecord.value = data
    appStore.success(data.late_minutes > 0 ? `打卡成功，今日迟到 ${data.late_minutes} 分钟` : '上班打卡成功！')
    await loadData()
  } catch (e) { appStore.error('打卡失败：' + e.message) }
  loading.value = false
}

async function clockOut() {
  loading.value = true
  try {
    const { data, error } = await attendanceApi.clockOut(authStore.employee.id)
    if (error) throw error
    todayRecord.value = data
    appStore.success('下班打卡成功！今日工作 ' + data.work_hours + ' 小时')
    await loadData()
  } catch (e) { appStore.error('打卡失败：' + e.message) }
  loading.value = false
}

function prevMonth() { if (month.value === 1) { month.value = 12; year.value-- } else month.value--; loadData() }
function nextMonth() { if (month.value === 12) { month.value = 1; year.value++ } else month.value++; loadData() }
</script>
