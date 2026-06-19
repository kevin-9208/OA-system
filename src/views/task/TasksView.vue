<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">任务管理</h1>
      <button @click="openModal()" class="btn-primary flex items-center gap-2">
        <Plus class="w-4 h-4" />创建任务
      </button>
    </div>

    <!-- Filters -->
    <div class="flex items-center gap-3 flex-wrap">
      <div class="relative">
        <Search class="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-400" />
        <input v-model="search" @input="debounceLoad" placeholder="搜索任务..." class="input-field pl-9 w-48" />
      </div>
      <select v-model="filterAssignee" @change="load" class="input-field w-36">
        <option value="">全部成员</option>
        <option value="me">仅我的</option>
      </select>
      <select v-model="filterPriority" @change="load" class="input-field w-32">
        <option value="">全部优先级</option>
        <option value="urgent">紧急</option>
        <option value="high">高</option>
        <option value="normal">普通</option>
        <option value="low">低</option>
      </select>
      <div class="ml-auto flex gap-1 bg-slate-100 p-1 rounded-lg">
        <button @click="viewMode='kanban'" :class="['px-3 py-1 rounded text-sm font-medium transition-colors', viewMode==='kanban' ? 'bg-white shadow-sm text-slate-900' : 'text-slate-500']">
          <LayoutGrid class="w-4 h-4" />
        </button>
        <button @click="viewMode='list'" :class="['px-3 py-1 rounded text-sm font-medium transition-colors', viewMode==='list' ? 'bg-white shadow-sm text-slate-900' : 'text-slate-500']">
          <List class="w-4 h-4" />
        </button>
      </div>
    </div>

    <!-- Kanban view -->
    <div v-if="viewMode === 'kanban'" class="grid grid-cols-4 gap-4 items-start">
      <div v-for="col in columns" :key="col.key"
        class="bg-slate-100 rounded-2xl p-3 min-h-64"
        @dragover.prevent
        @drop="onDrop($event, col.key)">
        <div class="flex items-center justify-between mb-3">
          <div class="flex items-center gap-2">
            <div :class="['w-2 h-2 rounded-full', col.color]"></div>
            <span class="text-sm font-semibold text-slate-700">{{ col.label }}</span>
            <span class="text-xs text-slate-400 bg-slate-200 px-1.5 py-0.5 rounded-full">{{ tasksByStatus(col.key).length }}</span>
          </div>
          <button @click="openModal(null, col.key)" class="w-6 h-6 rounded-lg bg-slate-200 hover:bg-slate-300 flex items-center justify-center text-slate-500 transition-colors">
            <Plus class="w-3 h-3" />
          </button>
        </div>
        <div class="space-y-2">
          <div
            v-for="task in tasksByStatus(col.key)" :key="task.id"
            class="bg-white rounded-xl p-3 shadow-sm cursor-pointer hover:shadow-md transition-shadow"
            draggable="true"
            @dragstart="onDragStart($event, task)"
            @click="openDetail(task)">
            <!-- Priority indicator -->
            <div class="flex items-start justify-between mb-2">
              <span :class="['text-xs font-medium px-1.5 py-0.5 rounded', priorityClass(task.priority)]">{{ priorityLabel(task.priority) }}</span>
              <span v-if="task.due_date" :class="['text-xs', isOverdue(task) ? 'text-red-500 font-medium' : 'text-slate-400']">
                {{ formatDate(task.due_date) }}
              </span>
            </div>
            <p class="text-sm font-medium text-slate-800 leading-snug mb-2">{{ task.title }}</p>
            <p v-if="task.description" class="text-xs text-slate-400 line-clamp-2 mb-2">{{ task.description }}</p>
            <div class="flex items-center justify-between">
              <div v-if="task.assignee" class="flex items-center gap-1.5">
                <div class="w-5 h-5 rounded-full bg-blue-100 flex items-center justify-center text-xs font-medium text-blue-600 overflow-hidden">
                  <img v-if="task.assignee.avatar_url" :src="task.assignee.avatar_url" class="w-full h-full object-cover" />
                  <span v-else>{{ task.assignee.name?.charAt(0) }}</span>
                </div>
                <span class="text-xs text-slate-400">{{ task.assignee.name }}</span>
              </div>
              <div v-else class="text-xs text-slate-300">未分配</div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- List view -->
    <div v-else class="card">
      <div class="table-wrapper border-0 rounded-none">
        <table>
          <thead>
            <tr>
              <th>任务标题</th><th>优先级</th><th>负责人</th><th>状态</th><th>截止日期</th><th>创建人</th><th>操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="loading"><td colspan="7" class="text-center py-10 text-slate-400">加载中...</td></tr>
            <tr v-else-if="tasks.length === 0"><td colspan="7" class="text-center py-10 text-slate-400">暂无任务</td></tr>
            <tr v-for="task in tasks" :key="task.id" class="cursor-pointer" @click="openDetail(task)">
              <td class="font-medium max-w-xs truncate">{{ task.title }}</td>
              <td><span :class="priorityClass(task.priority)">{{ priorityLabel(task.priority) }}</span></td>
              <td>
                <div v-if="task.assignee" class="flex items-center gap-2">
                  <div class="w-6 h-6 rounded-full bg-blue-100 flex items-center justify-center text-xs text-blue-600">{{ task.assignee.name?.charAt(0) }}</div>
                  <span class="text-sm">{{ task.assignee.name }}</span>
                </div>
                <span v-else class="text-slate-300 text-sm">未分配</span>
              </td>
              <td><span :class="statusClass(task.status)">{{ statusLabel(task.status) }}</span></td>
              <td :class="['text-sm', isOverdue(task) ? 'text-red-500 font-medium' : 'text-slate-500']">{{ task.due_date || '—' }}</td>
              <td class="text-sm text-slate-400">{{ task.creator?.name }}</td>
              <td>
                <button @click.stop="openModal(task)" class="text-blue-500 hover:text-blue-700 text-xs font-medium">编辑</button>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- Create/Edit Modal -->
    <Modal v-model="showModal" :title="editingTask ? '编辑任务' : '创建任务'" size="lg">
      <form @submit.prevent="saveTask" class="space-y-4">
        <div>
          <label class="label">任务标题 *</label>
          <input v-model="form.title" class="input-field" placeholder="请输入任务标题" required />
        </div>
        <div>
          <label class="label">任务描述</label>
          <textarea v-model="form.description" class="input-field" rows="3" placeholder="详细描述任务内容..."></textarea>
        </div>
        <div class="grid grid-cols-2 gap-4">
          <div>
            <label class="label">负责人</label>
            <select v-model="form.assignee_id" class="input-field">
              <option value="">请选择</option>
              <option v-for="e in employees" :key="e.id" :value="e.id">{{ e.name }}</option>
            </select>
          </div>
          <div>
            <label class="label">优先级</label>
            <select v-model="form.priority" class="input-field">
              <option value="low">低</option>
              <option value="normal">普通</option>
              <option value="high">高</option>
              <option value="urgent">紧急</option>
            </select>
          </div>
          <div>
            <label class="label">状态</label>
            <select v-model="form.status" class="input-field">
              <option value="pending">待处理</option>
              <option value="in_progress">进行中</option>
              <option value="completed">已完成</option>
              <option value="cancelled">已取消</option>
            </select>
          </div>
          <div>
            <label class="label">截止日期</label>
            <input v-model="form.due_date" type="date" class="input-field" />
          </div>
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
import { ref, reactive, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { taskApi } from '@/api/index'
import { employeesApi } from '@/api/org'
import dayjs from 'dayjs'
import { Plus, Search, LayoutGrid, List, Loader2 } from '@lucide/vue'
import Modal from '@/components/common/Modal.vue'

const router = useRouter()
const authStore = useAuthStore()
const appStore = useAppStore()

const tasks = ref([])
const employees = ref([])
const loading = ref(false)
const showModal = ref(false)
const editingTask = ref(null)
const saving = ref(false)
const viewMode = ref('kanban')
const search = ref('')
const filterAssignee = ref('')
const filterPriority = ref('')
let draggedTask = null

const form = reactive({ title:'', description:'', assignee_id:'', priority:'normal', status:'pending', due_date:'' })

const columns = [
  { key:'pending', label:'待处理', color:'bg-slate-400' },
  { key:'in_progress', label:'进行中', color:'bg-blue-500' },
  { key:'completed', label:'已完成', color:'bg-emerald-500' },
  { key:'cancelled', label:'已取消', color:'bg-slate-300' },
]

const tasksByStatus = s => tasks.value.filter(t => t.status === s)
const priorityLabel = p => ({ low:'低', normal:'普通', high:'高', urgent:'紧急' }[p] || p)
const priorityClass = p => ({ low:'badge-gray', normal:'badge-primary', high:'badge-warning', urgent:'badge-danger' }[p] || 'badge-gray')
const statusLabel = s => ({ pending:'待处理', in_progress:'进行中', completed:'已完成', cancelled:'已取消' }[s] || s)
const statusClass = s => ({ pending:'badge-gray', in_progress:'badge-primary', completed:'badge-success', cancelled:'badge-danger' }[s] || 'badge-gray')
const formatDate = d => dayjs(d).format('MM/DD')
const isOverdue = t => t.due_date && t.status !== 'completed' && dayjs(t.due_date).isBefore(dayjs(), 'day')

let searchTimer = null
function debounceLoad() { clearTimeout(searchTimer); searchTimer = setTimeout(load, 400) }

async function load() {
  loading.value = true
  const params = { search: search.value || undefined, priority: filterPriority.value || undefined }
  if (filterAssignee.value === 'me') params.assigneeId = authStore.employee?.id
  const { data } = await taskApi.list(params)
  tasks.value = data || []
  loading.value = false
}

function openModal(task = null, defaultStatus = 'pending') {
  editingTask.value = task
  Object.assign(form, task
    ? { title:task.title, description:task.description||'', assignee_id:task.assignee_id||'', priority:task.priority, status:task.status, due_date:task.due_date||'' }
    : { title:'', description:'', assignee_id:'', priority:'normal', status:defaultStatus, due_date:'' })
  showModal.value = true
}

function openDetail(task) {
  router.push('/tasks/' + task.id)
}

async function saveTask() {
  saving.value = true
  try {
    const payload = { ...form, assignee_id: form.assignee_id || null, due_date: form.due_date || null, creator_id: authStore.employee?.id }
    if (editingTask.value) {
      await taskApi.update(editingTask.value.id, payload)
      appStore.success('任务已更新')
    } else {
      await taskApi.create(payload)
      appStore.success('任务已创建')
    }
    showModal.value = false
    await load()
  } catch (e) { appStore.error(e.message) } finally { saving.value = false }
}

// Drag & Drop
function onDragStart(e, task) { draggedTask = task; e.dataTransfer.effectAllowed = 'move' }
async function onDrop(e, newStatus) {
  if (!draggedTask || draggedTask.status === newStatus) return
  try {
    await taskApi.update(draggedTask.id, { status: newStatus })
    draggedTask.status = newStatus
    appStore.success('任务状态已更新')
  } catch (err) { appStore.error(err.message) }
  draggedTask = null
}

onMounted(async () => {
  const { data } = await employeesApi.list({ pageSize: 200 })
  employees.value = data || []
  await load()
})
</script>
