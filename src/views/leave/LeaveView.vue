<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">我的请假</h1>
      <router-link to="/leave/apply" class="btn-primary flex items-center gap-2"><Plus class="w-4 h-4" />申请请假</router-link>
    </div>

    <!-- Stats -->
    <div class="grid grid-cols-4 gap-4">
      <div v-for="t in leaveTypes" :key="t.key" class="card p-4">
        <p class="text-sm text-slate-500 mb-1">{{ t.label }}</p>
        <p class="text-2xl font-bold" :class="t.color">{{ usedDays(t.key) }} <span class="text-sm font-normal text-slate-400">天</span></p>
        <p class="text-xs text-slate-400 mt-0.5">今年已用</p>
      </div>
    </div>

    <!-- Leave list -->
    <div class="card">
      <div class="flex items-center gap-3 p-4 border-b border-slate-100">
        <select v-model="filterStatus" @change="load" class="input-field w-36">
          <option value="">全部状态</option>
          <option value="pending">待审批</option>
          <option value="dept_approved">部门已批</option>
          <option value="hr_approved">已批准</option>
          <option value="rejected">已拒绝</option>
          <option value="cancelled">已取消</option>
        </select>
        <select v-model="filterType" @change="load" class="input-field w-36">
          <option value="">全部类型</option>
          <option value="annual">年假</option>
          <option value="sick">病假</option>
          <option value="personal">事假</option>
          <option value="compensatory">调休</option>
        </select>
      </div>
      <div class="table-wrapper border-0 rounded-none">
        <table>
          <thead><tr><th>类型</th><th>开始日期</th><th>结束日期</th><th>天数</th><th>原因</th><th>状态</th><th>提交时间</th><th>操作</th></tr></thead>
          <tbody>
            <tr v-if="loading"><td colspan="8" class="text-center py-8 text-slate-400">加载中...</td></tr>
            <tr v-else-if="leaves.length === 0"><td colspan="8" class="text-center py-8 text-slate-400">暂无请假记录</td></tr>
            <tr v-for="l in leaves" :key="l.id">
              <td><span class="badge-primary">{{ typeLabel(l.leave_type) }}</span></td>
              <td class="font-mono text-xs">{{ l.start_date }}</td>
              <td class="font-mono text-xs">{{ l.end_date }}</td>
              <td class="font-semibold">{{ l.days }}天</td>
              <td class="max-w-40 truncate text-slate-600 text-sm" :title="l.reason">{{ l.reason }}</td>
              <td><StatusBadge type="leave_status" :value="l.status" /></td>
              <td class="text-xs text-slate-400">{{ fmtDate(l.created_at) }}</td>
              <td>
                <button v-if="l.status === 'pending'" @click="cancel(l)" class="text-red-400 hover:text-red-600 text-xs">撤销</button>
                <span v-else class="text-slate-300 text-xs">—</span>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { leaveApi } from '@/api/index'
import dayjs from 'dayjs'
import { Plus } from '@lucide/vue'
import StatusBadge from '@/components/common/StatusBadge.vue'

const authStore = useAuthStore()
const appStore = useAppStore()
const leaves = ref([])
const loading = ref(false)
const filterStatus = ref('')
const filterType = ref('')

const leaveTypes = [
  { key:'annual', label:'年假', color:'text-blue-600' },
  { key:'sick', label:'病假', color:'text-red-500' },
  { key:'personal', label:'事假', color:'text-amber-500' },
  { key:'compensatory', label:'调休', color:'text-purple-500' },
]

function typeLabel(t) { return { annual:'年假', sick:'病假', personal:'事假', compensatory:'调休' }[t] || t }
function fmtDate(d) { return dayjs(d).format('MM-DD HH:mm') }
function usedDays(type) {
  return leaves.value.filter(l => l.leave_type === type && ['dept_approved','hr_approved'].includes(l.status))
    .reduce((s, l) => s + Number(l.days), 0)
}

async function load() {
  loading.value = true
  const { data } = await leaveApi.myLeaves(authStore.employee?.id, filterStatus.value || undefined)
  leaves.value = (data || []).filter(l => !filterType.value || l.leave_type === filterType.value)
  loading.value = false
}

async function cancel(l) {
  if (!confirm('确认撤销该请假申请？')) return
  const { error } = await leaveApi.cancel(l.id)
  if (error) { appStore.error(error.message); return }
  appStore.success('已撤销')
  await load()
}

onMounted(load)
</script>
