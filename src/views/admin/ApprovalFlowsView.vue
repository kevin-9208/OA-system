<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">审批流程管理</h1>
      <button @click="openModal()" class="btn-primary flex items-center gap-2"><Plus class="w-4 h-4" />新建流程</button>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-2 gap-4">
      <div v-for="flow in flows" :key="flow.id" class="card p-5">
        <div class="flex items-start justify-between mb-3">
          <div>
            <div class="flex items-center gap-2 mb-1">
              <span :class="flow.is_active ? 'badge-success' : 'badge-gray'">{{ flow.is_active ? '启用' : '停用' }}</span>
              <span class="badge-primary">{{ typeLabel(flow.type) }}</span>
            </div>
            <h3 class="font-semibold text-slate-800">{{ flow.name }}</h3>
          </div>
          <div class="flex gap-2">
            <button @click="openModal(flow)" class="text-blue-500 hover:text-blue-700 text-xs font-medium">编辑</button>
            <button @click="toggleFlow(flow)" :class="flow.is_active ? 'text-amber-500' : 'text-emerald-500'" class="text-xs font-medium hover:opacity-70">
              {{ flow.is_active ? '停用' : '启用' }}
            </button>
          </div>
        </div>
        <!-- Steps visualization -->
        <div class="flex items-center gap-1 mt-3 flex-wrap">
          <div v-for="(step, idx) in flow.steps" :key="idx" class="flex items-center gap-1">
            <div class="bg-blue-50 border border-blue-100 rounded-lg px-2.5 py-1.5 text-xs font-medium text-blue-700 flex items-center gap-1">
              <span class="w-4 h-4 rounded-full bg-blue-600 text-white flex items-center justify-center text-xs flex-shrink-0">{{ step.step }}</span>
              {{ step.name }}
            </div>
            <ChevronRight v-if="idx < flow.steps.length - 1" class="w-3 h-3 text-slate-300" />
          </div>
        </div>
      </div>
      <div v-if="flows.length === 0" class="card p-10 text-center text-slate-400">暂无审批流程</div>
    </div>

    <!-- Modal -->
    <Modal v-model="showModal" :title="editing ? '编辑流程' : '新建审批流程'" size="lg">
      <form @submit.prevent="save" class="space-y-4">
        <div class="grid grid-cols-2 gap-4">
          <div>
            <label class="label">流程名称 *</label>
            <input v-model="form.name" class="input-field" placeholder="如：请假审批流程" required />
          </div>
          <div>
            <label class="label">申请类型 *</label>
            <select v-model="form.type" class="input-field" required>
              <option value="leave">请假申请</option>
              <option value="expense">报销申请</option>
              <option value="business_trip">出差申请</option>
              <option value="purchase">采购申请</option>
            </select>
          </div>
        </div>

        <!-- Steps editor -->
        <div>
          <div class="flex items-center justify-between mb-2">
            <label class="label mb-0">审批步骤</label>
            <button type="button" @click="addStep" class="text-blue-600 text-xs font-medium flex items-center gap-1 hover:text-blue-800">
              <Plus class="w-3 h-3" />添加步骤
            </button>
          </div>
          <div class="space-y-2">
            <div v-for="(step, idx) in form.steps" :key="idx" class="flex items-center gap-3 bg-slate-50 rounded-xl p-3">
              <div class="w-6 h-6 rounded-full bg-blue-600 text-white flex items-center justify-center text-xs font-bold flex-shrink-0">{{ step.step }}</div>
              <input v-model="step.name" class="input-field flex-1" placeholder="步骤名称，如：部门主管审批" />
              <select v-model="step.role" class="input-field w-32">
                <option value="dept_manager">部门经理</option>
                <option value="hr">人事</option>
                <option value="super_admin">管理员</option>
              </select>
              <button type="button" @click="removeStep(idx)" class="text-red-400 hover:text-red-600 flex-shrink-0">
                <X class="w-4 h-4" />
              </button>
            </div>
          </div>
        </div>

        <div class="flex items-center gap-2">
          <input type="checkbox" v-model="form.is_active" id="flow_active" />
          <label for="flow_active" class="text-sm text-slate-700">启用此流程</label>
        </div>

        <div class="flex justify-end gap-3 pt-2">
          <button type="button" @click="showModal = false" class="btn-secondary">取消</button>
          <button type="submit" :disabled="saving" class="btn-primary flex items-center gap-2">
            <Loader2 v-if="saving" class="w-4 h-4 animate-spin" />保存
          </button>
        </div>
      </form>
    </Modal>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { approvalApi } from '@/api/index'
import { Plus, ChevronRight, X, Loader2 } from '@lucide/vue'
import Modal from '@/components/common/Modal.vue'

const authStore = useAuthStore()
const appStore = useAppStore()
const flows = ref([])
const showModal = ref(false)
const editing = ref(null)
const saving = ref(false)
const form = reactive({ name: '', type: 'leave', steps: [], is_active: true })

const typeLabel = t => ({ leave:'请假', expense:'报销', business_trip:'出差', purchase:'采购' }[t] || t)

function addStep() {
  form.steps.push({ step: form.steps.length + 1, name: '', role: 'dept_manager' })
}
function removeStep(idx) {
  form.steps.splice(idx, 1)
  form.steps.forEach((s, i) => s.step = i + 1)
}

async function load() {
  const { data } = await approvalApi.getFlows()
  flows.value = data || []
}

function openModal(flow = null) {
  editing.value = flow
  Object.assign(form, flow
    ? { name: flow.name, type: flow.type, steps: JSON.parse(JSON.stringify(flow.steps)), is_active: flow.is_active }
    : { name: '', type: 'leave', steps: [{ step:1, name:'部门主管审批', role:'dept_manager' },{ step:2, name:'人事审批', role:'hr' }], is_active: true })
  showModal.value = true
}

async function save() {
  saving.value = true
  try {
    const payload = { name: form.name, type: form.type, steps: form.steps, is_active: form.is_active, created_by: authStore.employee?.id }
    if (editing.value) {
      await approvalApi.createFlow({ ...payload })  // upsert via supabase
      appStore.success('流程已更新')
    } else {
      await approvalApi.createFlow(payload)
      appStore.success('流程已创建')
    }
    showModal.value = false; await load()
  } catch (e) { appStore.error(e.message) } finally { saving.value = false }
}

async function toggleFlow(flow) {
  const { supabase } = await import('@/lib/supabase')
  await supabase.from('approval_flows').update({ is_active: !flow.is_active }).eq('id', flow.id)
  appStore.success(flow.is_active ? '已停用' : '已启用')
  await load()
}

onMounted(load)
</script>
