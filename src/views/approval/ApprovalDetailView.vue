<template>
  <div class="max-w-2xl space-y-6">
    <div class="flex items-center gap-3">
      <button @click="$router.back()" class="text-slate-400 hover:text-slate-600"><ArrowLeft class="w-5 h-5" /></button>
      <h1 class="page-title">申请详情</h1>
    </div>

    <div v-if="loading" class="card p-10 text-center text-slate-400">加载中...</div>
    <template v-else-if="record">
      <!-- Header -->
      <div class="card p-5">
        <div class="flex items-start justify-between">
          <div>
            <h2 class="font-bold text-slate-900 text-lg">{{ record.title }}</h2>
            <p class="text-slate-400 text-sm mt-0.5">{{ typeLabel(record.type) }} · {{ fmtDate(record.created_at) }}</p>
          </div>
          <StatusBadge type="approval" :value="record.status" />
        </div>
      </div>

      <!-- Content -->
      <div class="card p-5">
        <h3 class="font-semibold text-slate-800 mb-4">申请内容</h3>
        <dl class="grid grid-cols-2 gap-3 text-sm">
          <template v-for="(val, key) in record.content" :key="key">
            <div v-if="val">
              <dt class="text-slate-400">{{ fieldLabel(key) }}</dt>
              <dd class="font-medium text-slate-800 mt-0.5">{{ val }}</dd>
            </div>
          </template>
        </dl>
      </div>

      <!-- Approval timeline -->
      <div class="card p-5">
        <h3 class="font-semibold text-slate-800 mb-4">审批进度</h3>
        <div class="space-y-4">
          <!-- Steps -->
          <div v-for="i in record.total_steps" :key="i" class="flex gap-4">
            <div class="flex flex-col items-center">
              <div :class="['w-8 h-8 rounded-full flex items-center justify-center text-xs font-bold flex-shrink-0',
                getStepStatus(i) === 'approved' ? 'bg-emerald-500 text-white' :
                getStepStatus(i) === 'rejected' ? 'bg-red-500 text-white' :
                getStepStatus(i) === 'current' ? 'bg-blue-500 text-white' :
                'bg-slate-100 text-slate-400']">
                <Check v-if="getStepStatus(i) === 'approved'" class="w-4 h-4" />
                <X v-else-if="getStepStatus(i) === 'rejected'" class="w-4 h-4" />
                <span v-else>{{ i }}</span>
              </div>
              <div v-if="i < record.total_steps" class="w-px h-6 bg-slate-200 mt-1"></div>
            </div>
            <div class="flex-1 pb-4">
              <p class="font-medium text-slate-800 text-sm">第{{ i }}级审批</p>
              <div v-if="getStepRecord(i)" class="mt-1">
                <p class="text-xs text-slate-400">{{ fmtDate(getStepRecord(i).time) }}</p>
                <p v-if="getStepRecord(i).note" class="text-sm text-slate-600 mt-1 bg-slate-50 rounded-lg px-3 py-2">{{ getStepRecord(i).note }}</p>
              </div>
              <p v-else-if="getStepStatus(i) === 'current'" class="text-xs text-amber-500 mt-1">等待审批中...</p>
              <p v-else class="text-xs text-slate-300 mt-1">待审批</p>
            </div>
          </div>
        </div>
      </div>

      <!-- Approve actions (for approvers) -->
      <div v-if="canApprove" class="card p-5">
        <h3 class="font-semibold text-slate-800 mb-4">审批操作</h3>
        <div class="space-y-3">
          <div>
            <label class="label">审批意见</label>
            <textarea v-model="approveNote" class="input-field" rows="3" placeholder="请输入审批意见..."></textarea>
          </div>
          <div class="flex gap-3">
            <button @click="doApprove(true)" :disabled="saving" class="btn-primary flex items-center gap-2">
              <Loader2 v-if="saving" class="w-4 h-4 animate-spin" /><Check class="w-4 h-4" />批准
            </button>
            <button @click="doApprove(false)" :disabled="saving" class="btn-danger flex items-center gap-2">
              <X class="w-4 h-4" />拒绝
            </button>
          </div>
        </div>
      </div>
    </template>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { approvalApi } from '@/api/index'
import { supabase } from '@/lib/supabase'
import dayjs from 'dayjs'
import { ArrowLeft, Check, X, Loader2 } from '@lucide/vue'
import StatusBadge from '@/components/common/StatusBadge.vue'

const route = useRoute()
const authStore = useAuthStore()
const appStore = useAppStore()
const record = ref(null)
const loading = ref(true)
const saving = ref(false)
const approveNote = ref('')

const typeLabel = t => ({ leave:'请假申请', expense:'报销申请', business_trip:'出差申请', purchase:'采购申请' }[t] || t)
const fmtDate = d => dayjs(d).format('MM-DD HH:mm')
const fieldLabel = k => ({ leave_type:'假期类型', days:'天数', start_date:'开始日期', end_date:'结束日期', amount:'金额', expense_type:'报销类型', expense_date:'发生日期', from_city:'出发地', to_city:'目的地', budget:'预计费用', item_name:'采购物品', quantity:'数量', supplier:'供应商', remark:'备注' }[k] || k)

const getStepRecord = i => record.value?.approvals?.find(a => a.step === i)
const getStepStatus = i => {
  const r = record.value
  const sr = getStepRecord(i)
  if (sr) return sr.status
  if (i === r?.current_step && r?.status === 'processing') return 'current'
  return 'pending'
}

const canApprove = computed(() => {
  if (!record.value || !authStore.isManager) return false
  return record.value.status === 'processing' && record.value.current_step <= record.value.total_steps
})

async function doApprove(approved) {
  saving.value = true
  try {
    await approvalApi.approve(record.value.id, record.value.current_step, authStore.employee.id, approveNote.value, approved)
    appStore.success(approved ? '已批准' : '已拒绝')
    await load()
  } catch (e) { appStore.error(e.message) } finally { saving.value = false }
}

async function load() {
  const { data } = await supabase.from('approval_records').select('*, employees:applicant_id(name)').eq('id', route.params.id).single()
  record.value = data
  loading.value = false
}

onMounted(load)
</script>
