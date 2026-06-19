<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">审批中心</h1>
      <router-link to="/approval/apply" class="btn-primary flex items-center gap-2"><Plus class="w-4 h-4" />发起申请</router-link>
    </div>

    <!-- Tabs -->
    <div class="flex gap-1 bg-slate-100 p-1 rounded-xl w-fit">
      <button v-for="t in tabs" :key="t.key" @click="tab = t.key"
        :class="['px-4 py-1.5 rounded-lg text-sm font-medium transition-all', tab===t.key ? 'bg-white text-slate-900 shadow-sm' : 'text-slate-500 hover:text-slate-700']">
        {{ t.label }}
        <span v-if="t.key !== 'all' && countByStatus(t.key) > 0" class="ml-1 text-xs text-blue-600">({{ countByStatus(t.key) }})</span>
      </button>
    </div>

    <div class="space-y-3">
      <div v-if="loading" class="card p-10 text-center text-slate-400">加载中...</div>
      <div v-else-if="filtered.length === 0" class="card p-10 text-center text-slate-400">暂无申请记录</div>
      <div v-for="a in filtered" :key="a.id" class="card p-5 hover:shadow-md transition-shadow cursor-pointer" @click="$router.push('/approval/' + a.id)">
        <div class="flex items-start justify-between">
          <div class="flex items-start gap-3">
            <div :class="['w-10 h-10 rounded-xl flex items-center justify-center flex-shrink-0', typeColor(a.type).bg]">
              <component :is="typeIcon(a.type)" :class="['w-5 h-5', typeColor(a.type).text]" />
            </div>
            <div>
              <p class="font-semibold text-slate-800">{{ a.title }}</p>
              <p class="text-sm text-slate-400 mt-0.5">{{ typeLabel(a.type) }} · {{ fmtDate(a.created_at) }}</p>
            </div>
          </div>
          <div class="flex items-center gap-3">
            <!-- Progress -->
            <div class="flex items-center gap-1">
              <div v-for="i in a.total_steps" :key="i"
                :class="['w-2 h-2 rounded-full', i < a.current_step ? 'bg-blue-500' : i === a.current_step && a.status === 'processing' ? 'bg-amber-400' : 'bg-slate-200']" />
            </div>
            <StatusBadge type="approval" :value="a.status" />
            <ChevronRight class="w-4 h-4 text-slate-300" />
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { approvalApi } from '@/api/index'
import dayjs from 'dayjs'
import { Plus, ChevronRight, CalendarOff, Receipt, Plane, ShoppingCart } from '@lucide/vue'
import StatusBadge from '@/components/common/StatusBadge.vue'

const authStore = useAuthStore()
const approvals = ref([])
const loading = ref(false)
const tab = ref('all')

const tabs = [
  { key: 'all', label: '全部' },
  { key: 'pending', label: '草稿' },
  { key: 'processing', label: '审批中' },
  { key: 'approved', label: '已通过' },
  { key: 'rejected', label: '已拒绝' },
]

const filtered = computed(() => tab.value === 'all' ? approvals.value : approvals.value.filter(a => a.status === tab.value))
const countByStatus = s => approvals.value.filter(a => a.status === s).length

const typeLabel = t => ({ leave:'请假申请', expense:'报销申请', business_trip:'出差申请', purchase:'采购申请' }[t] || t)
const fmtDate = d => dayjs(d).format('MM-DD HH:mm')
const typeIcon = t => ({ leave: CalendarOff, expense: Receipt, business_trip: Plane, purchase: ShoppingCart }[t] || CalendarOff)
const typeColor = t => ({
  leave: { bg:'bg-blue-50', text:'text-blue-500' },
  expense: { bg:'bg-emerald-50', text:'text-emerald-500' },
  business_trip: { bg:'bg-purple-50', text:'text-purple-500' },
  purchase: { bg:'bg-amber-50', text:'text-amber-500' },
}[t] || { bg:'bg-slate-50', text:'text-slate-400' })

onMounted(async () => {
  loading.value = true
  const { data } = await approvalApi.myApprovals(authStore.employee?.id)
  approvals.value = data || []
  loading.value = false
})
</script>
