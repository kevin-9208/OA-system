<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">请假审批</h1>
      <div class="flex gap-2">
        <button @click="tab='dept'" :class="['px-4 py-2 rounded-lg text-sm font-medium transition-colors', tab==='dept' ? 'bg-blue-600 text-white' : 'btn-secondary']">
          部门审批 <span v-if="pendingDept > 0" class="ml-1 bg-red-500 text-white text-xs rounded-full px-1.5">{{ pendingDept }}</span>
        </button>
        <button v-if="authStore.isHR" @click="tab='hr'" :class="['px-4 py-2 rounded-lg text-sm font-medium transition-colors', tab==='hr' ? 'bg-blue-600 text-white' : 'btn-secondary']">
          人事审批 <span v-if="pendingHR > 0" class="ml-1 bg-red-500 text-white text-xs rounded-full px-1.5">{{ pendingHR }}</span>
        </button>
      </div>
    </div>

    <div class="card">
      <div class="table-wrapper border-0 rounded-none">
        <table>
          <thead><tr><th>申请人</th><th>部门</th><th>类型</th><th>时间段</th><th>天数</th><th>原因</th><th>提交时间</th><th>操作</th></tr></thead>
          <tbody>
            <tr v-if="loading"><td colspan="8" class="text-center py-10 text-slate-400">加载中...</td></tr>
            <tr v-else-if="filteredLeaves.length === 0"><td colspan="8" class="text-center py-10 text-slate-400">暂无待审批记录</td></tr>
            <tr v-for="l in filteredLeaves" :key="l.id">
              <td>
                <div class="flex items-center gap-2">
                  <div class="w-7 h-7 rounded-full bg-blue-100 flex items-center justify-center text-xs font-medium text-blue-600">
                    {{ l.employees?.name?.charAt(0) }}
                  </div>
                  <span class="font-medium text-sm">{{ l.employees?.name }}</span>
                </div>
              </td>
              <td class="text-slate-500 text-sm">{{ l.employees?.departments?.name }}</td>
              <td><span class="badge-primary">{{ typeLabel(l.leave_type) }}</span></td>
              <td class="text-xs font-mono text-slate-600">{{ l.start_date }} ~ {{ l.end_date }}</td>
              <td class="font-semibold text-center">{{ l.days }}天</td>
              <td class="text-sm text-slate-600 max-w-40 truncate" :title="l.reason">{{ l.reason }}</td>
              <td class="text-xs text-slate-400">{{ fmtDate(l.created_at) }}</td>
              <td>
                <div class="flex gap-2">
                  <button @click="openApprove(l, true)" class="text-xs bg-emerald-50 text-emerald-700 hover:bg-emerald-100 px-2 py-1 rounded-lg font-medium transition-colors">批准</button>
                  <button @click="openApprove(l, false)" class="text-xs bg-red-50 text-red-600 hover:bg-red-100 px-2 py-1 rounded-lg font-medium transition-colors">拒绝</button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- Approve modal -->
    <Modal v-model="showApprove" :title="approving ? '批准请假' : '拒绝请假'" size="sm">
      <div v-if="currentLeave" class="space-y-4">
        <div class="bg-slate-50 rounded-xl p-3 text-sm space-y-1">
          <div class="flex justify-between"><span class="text-slate-400">申请人</span><span class="font-medium">{{ currentLeave.employees?.name }}</span></div>
          <div class="flex justify-between"><span class="text-slate-400">假期类型</span><span>{{ typeLabel(currentLeave.leave_type) }}</span></div>
          <div class="flex justify-between"><span class="text-slate-400">请假天数</span><span class="font-semibold">{{ currentLeave.days }} 天</span></div>
        </div>
        <div>
          <label class="label">审批意见</label>
          <textarea v-model="approveNote" class="input-field" rows="3" :placeholder="approving ? '同意，祝假期愉快...' : '请说明拒绝原因...'"></textarea>
        </div>
        <div class="flex justify-end gap-3">
          <button @click="showApprove = false" class="btn-secondary">取消</button>
          <button @click="doApprove" :disabled="saving" :class="approving ? 'btn-primary' : 'btn-danger'" class="flex items-center gap-2">
            <Loader2 v-if="saving" class="w-4 h-4 animate-spin" />
            {{ approving ? '确认批准' : '确认拒绝' }}
          </button>
        </div>
      </div>
    </Modal>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { leaveApi } from '@/api/index'
import dayjs from 'dayjs'
import { Loader2 } from '@lucide/vue'
import Modal from '@/components/common/Modal.vue'

const authStore = useAuthStore()
const appStore = useAppStore()
const tab = ref('dept')
const leaves = ref([])
const loading = ref(false)
const showApprove = ref(false)
const currentLeave = ref(null)
const approving = ref(true)
const approveNote = ref('')
const saving = ref(false)

const typeLabel = t => ({ annual:'年假', sick:'病假', personal:'事假', compensatory:'调休' }[t] || t)
const fmtDate = d => dayjs(d).format('MM-DD HH:mm')

const filteredLeaves = computed(() => leaves.value.filter(l => tab.value === 'dept' ? l.status === 'pending' : l.status === 'dept_approved'))
const pendingDept = computed(() => leaves.value.filter(l => l.status === 'pending').length)
const pendingHR = computed(() => leaves.value.filter(l => l.status === 'dept_approved').length)

async function load() {
  loading.value = true
  const { data } = await leaveApi.pendingApprovals()
  leaves.value = data || []
  loading.value = false
}

function openApprove(leave, approved) {
  currentLeave.value = leave
  approving.value = approved
  approveNote.value = ''
  showApprove.value = true
}

async function doApprove() {
  if (!authStore.employee || !currentLeave.value) return
  saving.value = true
  try {
    if (tab.value === 'dept') {
      await leaveApi.deptApprove(currentLeave.value.id, authStore.employee.id, approveNote.value, approving.value)
    } else {
      await leaveApi.hrApprove(currentLeave.value.id, authStore.employee.id, approveNote.value, approving.value)
    }
    appStore.success(approving.value ? '已批准' : '已拒绝')
    showApprove.value = false
    await load()
  } catch (e) { appStore.error(e.message) } finally { saving.value = false }
}

onMounted(load)
</script>
