<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">周报</h1>
      <div class="flex items-center gap-2">
        <button @click="prevWeek" class="btn-secondary py-1.5 px-2"><ChevronLeft class="w-4 h-4" /></button>
        <span class="text-sm font-medium px-3 py-1.5 bg-white border border-slate-200 rounded-lg w-48 text-center">
          {{ currentWeekLabel }}
        </span>
        <button @click="nextWeek" class="btn-secondary py-1.5 px-2"><ChevronRight class="w-4 h-4" /></button>
      </div>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-5 gap-6">
      <!-- Editor -->
      <div class="lg:col-span-3">
        <div class="card p-6">
          <h3 class="font-semibold text-slate-800 mb-1">第 {{ currentWeek }} 周周报</h3>
          <p class="text-xs text-slate-400 mb-5">{{ weekStart }} ~ {{ weekEnd }}</p>
          <div class="space-y-4">
            <div>
              <label class="label flex items-center gap-1"><Star class="w-3.5 h-3.5 text-amber-400" />本周主要成果 *</label>
              <textarea v-model="form.achievements" class="input-field" rows="4" placeholder="本周完成了哪些重要工作..."></textarea>
            </div>
            <div>
              <label class="label flex items-center gap-1"><FileText class="w-3.5 h-3.5 text-blue-500" />本周工作详情 *</label>
              <textarea v-model="form.content" class="input-field" rows="6" placeholder="详细描述本周工作内容..."></textarea>
            </div>
            <div>
              <label class="label flex items-center gap-1"><ArrowRight class="w-3.5 h-3.5 text-emerald-500" />下周计划</label>
              <textarea v-model="form.next_week_plan" class="input-field" rows="3" placeholder="下周计划做什么..."></textarea>
            </div>
            <div>
              <label class="label flex items-center gap-1"><AlertTriangle class="w-3.5 h-3.5 text-red-400" />问题与风险</label>
              <textarea v-model="form.blockers" class="input-field" rows="2" placeholder="遇到什么阻碍或风险..."></textarea>
            </div>
          </div>
          <div class="flex justify-end gap-3 mt-5 pt-4 border-t border-slate-100">
            <button @click="submitWeekly" :disabled="saving || !form.content.trim()" class="btn-primary flex items-center gap-2">
              <Loader2 v-if="saving" class="w-4 h-4 animate-spin" />
              {{ existingReport ? '更新周报' : '提交周报' }}
            </button>
          </div>
        </div>
      </div>

      <!-- History -->
      <div class="lg:col-span-2">
        <div class="card p-5">
          <h3 class="font-semibold text-slate-800 mb-4">历史周报</h3>
          <div v-if="recentReports.length === 0" class="text-slate-400 text-sm text-center py-6">暂无记录</div>
          <div v-else class="space-y-2">
            <button v-for="r in recentReports" :key="r.id" @click="selectReport(r)"
              :class="['w-full text-left p-3 rounded-xl transition-colors', r.year === currentYear && r.week === currentWeek ? 'bg-blue-50 border border-blue-200' : 'hover:bg-slate-50']">
              <div class="flex items-center justify-between mb-1">
                <span class="text-sm font-medium text-slate-800">第 {{ r.week }} 周</span>
                <span class="text-xs text-slate-400">{{ r.year }}</span>
              </div>
              <p class="text-xs text-slate-400">{{ r.week_start }} ~ {{ r.week_end }}</p>
              <p class="text-xs text-slate-500 line-clamp-1 mt-0.5">{{ r.achievements }}</p>
            </button>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive, computed, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { reportApi } from '@/api/index'
import dayjs from 'dayjs'
import isoWeek from 'dayjs/plugin/isoWeek'
import { ChevronLeft, ChevronRight, Star, FileText, ArrowRight, AlertTriangle, Loader2 } from '@lucide/vue'

dayjs.extend(isoWeek)

const authStore = useAuthStore()
const appStore = useAppStore()

const baseDate = ref(dayjs())
const existingReport = ref(null)
const recentReports = ref([])
const saving = ref(false)
const form = reactive({ content: '', achievements: '', next_week_plan: '', blockers: '' })

const currentYear = computed(() => baseDate.value.isoWeekYear())
const currentWeek = computed(() => baseDate.value.isoWeek())
const weekStart = computed(() => baseDate.value.startOf('isoWeek').format('YYYY-MM-DD'))
const weekEnd = computed(() => baseDate.value.endOf('isoWeek').format('YYYY-MM-DD'))
const currentWeekLabel = computed(() => `${currentYear.value} 第${currentWeek.value}周`)

async function loadReport() {
  if (!authStore.employee) return
  const { data } = await reportApi.listWeekly({ employeeId: authStore.employee.id, pageSize: 1 })
  const found = (data || []).find(r => r.year === currentYear.value && r.week === currentWeek.value)
  existingReport.value = found || null
  if (found) {
    form.content = found.content || ''
    form.achievements = found.achievements || ''
    form.next_week_plan = found.next_week_plan || ''
    form.blockers = found.blockers || ''
  } else {
    form.content = ''; form.achievements = ''; form.next_week_plan = ''; form.blockers = ''
  }
}

async function loadRecent() {
  if (!authStore.employee) return
  const { data } = await reportApi.listWeekly({ employeeId: authStore.employee.id, pageSize: 12 })
  recentReports.value = data || []
}

async function submitWeekly() {
  if (!authStore.employee) return
  saving.value = true
  try {
    await reportApi.submitWeekly({
      employee_id: authStore.employee.id,
      year: currentYear.value,
      week: currentWeek.value,
      week_start: weekStart.value,
      week_end: weekEnd.value,
      content: form.content,
      achievements: form.achievements,
      next_week_plan: form.next_week_plan,
      blockers: form.blockers,
    })
    appStore.success(existingReport.value ? '周报已更新' : '周报提交成功')
    await loadReport(); await loadRecent()
  } catch (e) { appStore.error(e.message) } finally { saving.value = false }
}

function selectReport(r) {
  baseDate.value = dayjs(r.week_start)
  loadReport()
}

function prevWeek() { baseDate.value = baseDate.value.subtract(1, 'week'); loadReport() }
function nextWeek() { baseDate.value = baseDate.value.add(1, 'week'); loadReport() }

onMounted(async () => { await loadReport(); await loadRecent() })
</script>
