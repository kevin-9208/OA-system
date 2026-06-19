<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">下属报告</h1>
      <div class="flex gap-1 bg-slate-100 p-1 rounded-lg">
        <button @click="tab='daily'" :class="['px-4 py-1.5 rounded text-sm font-medium transition-colors', tab==='daily' ? 'bg-white shadow-sm text-slate-900' : 'text-slate-500']">日报</button>
        <button @click="tab='weekly'" :class="['px-4 py-1.5 rounded text-sm font-medium transition-colors', tab==='weekly' ? 'bg-white shadow-sm text-slate-900' : 'text-slate-500']">周报</button>
      </div>
    </div>

    <!-- Filters -->
    <div class="flex items-center gap-3">
      <select v-model="filterEmployee" @change="load" class="input-field w-40">
        <option value="">全部成员</option>
        <option v-for="e in subordinates" :key="e.id" :value="e.id">{{ e.name }}</option>
      </select>
      <template v-if="tab === 'daily'">
        <input v-model="dateFilter" type="date" class="input-field w-40" @change="load" />
      </template>
      <template v-else>
        <input v-model="yearFilter" type="number" class="input-field w-28" placeholder="年份" @change="load" />
        <input v-model.number="weekFilter" type="number" class="input-field w-24" placeholder="第几周" min="1" max="53" @change="load" />
      </template>
    </div>

    <!-- Daily reports list -->
    <div v-if="tab === 'daily'" class="space-y-4">
      <div v-if="loading" class="card p-10 text-center text-slate-400">加载中...</div>
      <div v-else-if="dailyReports.length === 0" class="card p-10 text-center text-slate-400">暂无日报记录</div>
      <div v-for="r in dailyReports" :key="r.id" class="card p-5">
        <div class="flex items-start justify-between mb-3">
          <div class="flex items-center gap-3">
            <div class="w-9 h-9 rounded-full bg-blue-100 flex items-center justify-center text-sm font-bold text-blue-600">
              {{ r.employees?.name?.charAt(0) }}
            </div>
            <div>
              <p class="font-semibold text-slate-800">{{ r.employees?.name }}</p>
              <p class="text-xs text-slate-400">{{ r.employees?.departments?.name }} · {{ r.report_date }}</p>
            </div>
          </div>
          <div class="flex items-center gap-2">
            <span class="text-xl">{{ ['😫','😕','😐','😊','😄'][(r.mood||3)-1] }}</span>
          </div>
        </div>
        <div class="space-y-3 text-sm">
          <div><p class="text-xs font-medium text-slate-400 mb-1">今日工作</p><p class="text-slate-700 whitespace-pre-line">{{ r.content }}</p></div>
          <div v-if="r.tomorrow_plan"><p class="text-xs font-medium text-slate-400 mb-1">明日计划</p><p class="text-slate-600">{{ r.tomorrow_plan }}</p></div>
          <div v-if="r.problems"><p class="text-xs font-medium text-amber-500 mb-1">遇到问题</p><p class="text-slate-600">{{ r.problems }}</p></div>
        </div>
      </div>
    </div>

    <!-- Weekly reports list -->
    <div v-if="tab === 'weekly'" class="space-y-4">
      <div v-if="loading" class="card p-10 text-center text-slate-400">加载中...</div>
      <div v-else-if="weeklyReports.length === 0" class="card p-10 text-center text-slate-400">暂无周报记录</div>
      <div v-for="r in weeklyReports" :key="r.id" class="card p-5">
        <div class="flex items-start justify-between mb-4">
          <div class="flex items-center gap-3">
            <div class="w-9 h-9 rounded-full bg-purple-100 flex items-center justify-center text-sm font-bold text-purple-600">
              {{ r.employees?.name?.charAt(0) }}
            </div>
            <div>
              <p class="font-semibold text-slate-800">{{ r.employees?.name }}</p>
              <p class="text-xs text-slate-400">{{ r.year }}年 第{{ r.week }}周 · {{ r.week_start }} ~ {{ r.week_end }}</p>
            </div>
          </div>
        </div>
        <div class="space-y-3 text-sm">
          <div v-if="r.achievements"><p class="text-xs font-medium text-amber-500 mb-1">本周成果</p><p class="text-slate-700">{{ r.achievements }}</p></div>
          <div><p class="text-xs font-medium text-slate-400 mb-1">工作详情</p><p class="text-slate-700 whitespace-pre-line">{{ r.content }}</p></div>
          <div v-if="r.next_week_plan"><p class="text-xs font-medium text-blue-500 mb-1">下周计划</p><p class="text-slate-600">{{ r.next_week_plan }}</p></div>
          <div v-if="r.blockers"><p class="text-xs font-medium text-red-400 mb-1">问题与风险</p><p class="text-slate-600">{{ r.blockers }}</p></div>
        </div>
      </div>
    </div>

    <Pagination :page="page" :total="total" :page-size="pageSize" @change="p => { page = p; load() }" />
  </div>
</template>

<script setup>
import { ref, watch, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { reportApi } from '@/api/index'
import { employeesApi } from '@/api/org'
import dayjs from 'dayjs'
import isoWeek from 'dayjs/plugin/isoWeek'
import Pagination from '@/components/common/Pagination.vue'
dayjs.extend(isoWeek)

const authStore = useAuthStore()
const tab = ref('daily')
const subordinates = ref([])
const dailyReports = ref([])
const weeklyReports = ref([])
const loading = ref(false)
const filterEmployee = ref('')
const dateFilter = ref(dayjs().format('YYYY-MM-DD'))
const yearFilter = ref(dayjs().isoWeekYear())
const weekFilter = ref(dayjs().isoWeek())
const page = ref(1)
const total = ref(0)
const pageSize = 10

watch(tab, () => { page.value = 1; load() })

async function load() {
  loading.value = true
  if (tab.value === 'daily') {
    const { data, count } = await reportApi.listDaily({
      employeeId: filterEmployee.value || undefined,
      startDate: dateFilter.value,
      endDate: dateFilter.value,
      page: page.value, pageSize
    })
    dailyReports.value = data || []
    total.value = count || 0
  } else {
    const { data, count } = await reportApi.listWeekly({
      employeeId: filterEmployee.value || undefined,
      page: page.value, pageSize
    })
    weeklyReports.value = data || []
    total.value = count || 0
  }
  loading.value = false
}

onMounted(async () => {
  if (authStore.employee) {
    const { data } = await employeesApi.getSubordinates(authStore.employee.id)
    subordinates.value = data || []
  }
  await load()
})
</script>
