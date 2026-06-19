<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">日报</h1>
      <div class="flex items-center gap-2">
        <button @click="prevDay" class="btn-secondary py-1.5 px-2"><ChevronLeft class="w-4 h-4" /></button>
        <input v-model="selectedDate" type="date" class="input-field w-40" @change="loadReport" />
        <button @click="nextDay" class="btn-secondary py-1.5 px-2"><ChevronRight class="w-4 h-4" /></button>
      </div>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-5 gap-6">
      <!-- Editor -->
      <div class="lg:col-span-3 space-y-4">
        <div class="card p-6">
          <div class="flex items-center justify-between mb-4">
            <h3 class="font-semibold text-slate-800">{{ selectedDate }} 日报</h3>
            <div class="flex items-center gap-2">
              <span class="text-xs text-slate-400">今日心情</span>
              <div class="flex gap-1">
                <button v-for="n in 5" :key="n" @click="form.mood = n" :class="['text-lg transition-all', form.mood >= n ? 'grayscale-0' : 'grayscale opacity-30']">
                  {{ ['😫','😕','😐','😊','😄'][n-1] }}
                </button>
              </div>
            </div>
          </div>
          <div class="space-y-4">
            <div>
              <label class="label flex items-center gap-1"><CheckCircle class="w-3.5 h-3.5 text-emerald-500" />今日完成工作 *</label>
              <textarea v-model="form.content" class="input-field" rows="6" placeholder="描述今日完成的工作内容...&#10;- 完成了xxx需求的开发&#10;- 参加了xxx会议&#10;- 解决了xxx问题"></textarea>
            </div>
            <div>
              <label class="label flex items-center gap-1"><ArrowRight class="w-3.5 h-3.5 text-blue-500" />明日计划</label>
              <textarea v-model="form.tomorrow_plan" class="input-field" rows="3" placeholder="明天计划做什么..."></textarea>
            </div>
            <div>
              <label class="label flex items-center gap-1"><AlertCircle class="w-3.5 h-3.5 text-amber-500" />遇到的问题</label>
              <textarea v-model="form.problems" class="input-field" rows="2" placeholder="遇到什么困难或需要协助的事项..."></textarea>
            </div>
          </div>
          <div class="flex justify-end gap-3 mt-5 pt-4 border-t border-slate-100">
            <button type="button" @click="clearForm" class="btn-secondary">清空</button>
            <button @click="submitReport" :disabled="saving || !form.content.trim()" class="btn-primary flex items-center gap-2">
              <Loader2 v-if="saving" class="w-4 h-4 animate-spin" />
              {{ existingReport ? '更新日报' : '提交日报' }}
            </button>
          </div>
        </div>
      </div>

      <!-- My recent reports -->
      <div class="lg:col-span-2">
        <div class="card p-5">
          <h3 class="font-semibold text-slate-800 mb-4">最近日报</h3>
          <div v-if="recentReports.length === 0" class="text-slate-400 text-sm text-center py-6">暂无记录</div>
          <div v-else class="space-y-2">
            <button
              v-for="r in recentReports" :key="r.id"
              @click="selectReport(r)"
              :class="['w-full text-left p-3 rounded-xl transition-colors', r.report_date === selectedDate ? 'bg-blue-50 border border-blue-200' : 'hover:bg-slate-50']">
              <div class="flex items-center justify-between mb-1">
                <span class="text-sm font-medium text-slate-800">{{ r.report_date }}</span>
                <span class="text-base">{{ ['😫','😕','😐','😊','😄'][(r.mood||3)-1] }}</span>
              </div>
              <p class="text-xs text-slate-400 line-clamp-2">{{ r.content }}</p>
            </button>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { reportApi } from '@/api/index'
import dayjs from 'dayjs'
import { ChevronLeft, ChevronRight, CheckCircle, ArrowRight, AlertCircle, Loader2 } from '@lucide/vue'

const authStore = useAuthStore()
const appStore = useAppStore()

const selectedDate = ref(dayjs().format('YYYY-MM-DD'))
const existingReport = ref(null)
const recentReports = ref([])
const saving = ref(false)
const form = reactive({ content: '', tomorrow_plan: '', problems: '', mood: 3 })

async function loadReport() {
  if (!authStore.employee) return
  const { data } = await reportApi.getDailyReport(authStore.employee.id, selectedDate.value)
  existingReport.value = data
  if (data) {
    form.content = data.content || ''
    form.tomorrow_plan = data.tomorrow_plan || ''
    form.problems = data.problems || ''
    form.mood = data.mood || 3
  } else {
    clearForm()
  }
}

async function loadRecent() {
  if (!authStore.employee) return
  const { data } = await reportApi.listDaily({ employeeId: authStore.employee.id, pageSize: 10 })
  recentReports.value = data || []
}

function clearForm() {
  form.content = ''; form.tomorrow_plan = ''; form.problems = ''; form.mood = 3
}

async function submitReport() {
  if (!authStore.employee || !form.content.trim()) return
  saving.value = true
  try {
    await reportApi.submitDaily({
      employee_id: authStore.employee.id,
      report_date: selectedDate.value,
      content: form.content,
      tomorrow_plan: form.tomorrow_plan,
      problems: form.problems,
      mood: form.mood,
    })
    appStore.success(existingReport.value ? '日报已更新' : '日报提交成功')
    await loadReport()
    await loadRecent()
  } catch (e) { appStore.error(e.message) } finally { saving.value = false }
}

function selectReport(r) {
  selectedDate.value = r.report_date
  loadReport()
}

function prevDay() { selectedDate.value = dayjs(selectedDate.value).subtract(1, 'day').format('YYYY-MM-DD'); loadReport() }
function nextDay() { selectedDate.value = dayjs(selectedDate.value).add(1, 'day').format('YYYY-MM-DD'); loadReport() }

onMounted(async () => { await loadReport(); await loadRecent() })
</script>
