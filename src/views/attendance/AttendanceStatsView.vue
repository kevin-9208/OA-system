<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">考勤统计</h1>
      <div class="flex items-center gap-2">
        <button @click="prevMonth" class="btn-secondary py-1.5 px-2"><ChevronLeft class="w-4 h-4" /></button>
        <span class="text-sm font-medium w-24 text-center">{{ year }}年{{ month }}月</span>
        <button @click="nextMonth" class="btn-secondary py-1.5 px-2"><ChevronRight class="w-4 h-4" /></button>
      </div>
    </div>

    <!-- Overview stats -->
    <div class="grid grid-cols-2 lg:grid-cols-5 gap-4">
      <div v-for="s in overviewStats" :key="s.label" class="card p-4 text-center">
        <p class="text-2xl font-bold" :class="s.color">{{ s.value }}</p>
        <p class="text-xs text-slate-400 mt-1">{{ s.label }}</p>
      </div>
    </div>

    <!-- Department filter & table -->
    <div class="card">
      <div class="flex items-center gap-3 p-4 border-b border-slate-100">
        <select v-model="filterDept" @change="loadStats" class="input-field w-48">
          <option value="">全部部门</option>
          <option v-for="d in departments" :key="d.id" :value="d.id">{{ d.name }}</option>
        </select>
        <input v-model="filterName" @input="debounceFilter" placeholder="搜索员工..." class="input-field w-40" />
      </div>
      <div class="table-wrapper border-0 rounded-none">
        <table>
          <thead><tr>
            <th>员工</th><th>部门</th><th>出勤天数</th><th>正常</th>
            <th>迟到</th><th>早退</th><th>缺勤</th><th>平均工时</th>
          </tr></thead>
          <tbody>
            <tr v-if="loading"><td colspan="8" class="text-center py-8 text-slate-400">加载中...</td></tr>
            <tr v-else-if="summaries.length === 0"><td colspan="8" class="text-center py-8 text-slate-400">暂无数据</td></tr>
            <tr v-for="s in filteredSummaries" :key="s.employee_id">
              <td>
                <div class="flex items-center gap-2">
                  <div class="w-7 h-7 rounded-full bg-blue-100 flex items-center justify-center text-xs font-medium text-blue-600">
                    {{ s.name?.charAt(0) }}
                  </div>
                  <span class="font-medium text-sm">{{ s.name }}</span>
                </div>
              </td>
              <td class="text-slate-500 text-sm">{{ s.dept }}</td>
              <td class="text-center font-semibold">{{ s.total }}</td>
              <td class="text-center text-emerald-600">{{ s.normal }}</td>
              <td class="text-center" :class="s.late > 0 ? 'text-amber-500 font-medium' : 'text-slate-400'">{{ s.late }}</td>
              <td class="text-center" :class="s.early_leave > 0 ? 'text-orange-500 font-medium' : 'text-slate-400'">{{ s.early_leave }}</td>
              <td class="text-center" :class="s.absent > 0 ? 'text-red-500 font-medium' : 'text-slate-400'">{{ s.absent }}</td>
              <td class="text-center text-sm">{{ s.avg_hours }}h</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { supabase } from '@/lib/supabase'
import { departmentsApi } from '@/api/org'
import dayjs from 'dayjs'
import { ChevronLeft, ChevronRight } from '@lucide/vue'

const year = ref(new Date().getFullYear())
const month = ref(new Date().getMonth() + 1)
const departments = ref([])
const filterDept = ref('')
const filterName = ref('')
const loading = ref(false)
const allRecords = ref([])
const summaries = ref([])

const overviewStats = computed(() => {
  const s = summaries.value
  const total = s.reduce((a, x) => a + x.total, 0)
  return [
    { label:'总出勤', value: total, color:'text-blue-600' },
    { label:'正常出勤', value: s.reduce((a,x)=>a+x.normal,0), color:'text-emerald-600' },
    { label:'迟到次数', value: s.reduce((a,x)=>a+x.late,0), color:'text-amber-500' },
    { label:'早退次数', value: s.reduce((a,x)=>a+x.early_leave,0), color:'text-orange-500' },
    { label:'缺勤次数', value: s.reduce((a,x)=>a+x.absent,0), color:'text-red-500' },
  ]
})

const filteredSummaries = computed(() => {
  let s = summaries.value
  if (filterName.value) s = s.filter(x => x.name.includes(filterName.value))
  return s
})

let debTimer = null
function debounceFilter() { clearTimeout(debTimer); debTimer = setTimeout(() => {}, 300) }

async function loadStats() {
  loading.value = true
  const start = dayjs(`${year.value}-${String(month.value).padStart(2,'0')}-01`).format('YYYY-MM-DD')
  const end = dayjs(start).endOf('month').format('YYYY-MM-DD')

  let q = supabase.from('attendance_records')
    .select('*, employees(name, department_id, departments(name))')
    .gte('work_date', start).lte('work_date', end)
  if (filterDept.value) q = q.eq('employees.department_id', filterDept.value)

  const { data } = await q
  allRecords.value = data || []

  // Group by employee
  const map = {}
  for (const r of (data || [])) {
    const eid = r.employee_id
    if (!map[eid]) map[eid] = {
      employee_id: eid, name: r.employees?.name, dept: r.employees?.departments?.name,
      total: 0, normal: 0, late: 0, early_leave: 0, absent: 0, total_hours: 0
    }
    map[eid].total++
    map[eid][r.status] = (map[eid][r.status] || 0) + 1
    map[eid].total_hours += Number(r.work_hours) || 0
  }
  summaries.value = Object.values(map).map(s => ({ ...s, avg_hours: (s.total_hours / (s.total || 1)).toFixed(1) }))
  loading.value = false
}

function prevMonth() { if (month.value === 1) { month.value = 12; year.value-- } else month.value--; loadStats() }
function nextMonth() { if (month.value === 12) { month.value = 1; year.value++ } else month.value++; loadStats() }

onMounted(async () => {
  const { data } = await departmentsApi.list()
  departments.value = data || []
  await loadStats()
})
</script>
