<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">职位管理</h1>
      <button @click="openModal()" class="btn-primary flex items-center gap-2"><Plus class="w-4 h-4" />新增职位</button>
    </div>

    <div class="card">
      <div class="flex items-center gap-3 p-4 border-b border-slate-100">
        <select v-model="filterDept" @change="load" class="input-field w-48">
          <option value="">全部部门</option>
          <option v-for="d in departments" :key="d.id" :value="d.id">{{ d.name }}</option>
        </select>
      </div>
      <div class="table-wrapper border-0 rounded-none">
        <table>
          <thead>
            <tr>
              <th>职位名称</th><th>编码</th><th>所属部门</th><th>职级</th><th>状态</th><th>操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="loading"><td colspan="6" class="text-center py-8 text-slate-400">加载中...</td></tr>
            <tr v-else-if="positions.length === 0"><td colspan="6" class="text-center py-8 text-slate-400">暂无数据</td></tr>
            <tr v-for="pos in positions" :key="pos.id">
              <td class="font-medium">{{ pos.name }}</td>
              <td class="text-slate-500">{{ pos.code || '—' }}</td>
              <td>{{ pos.departments?.name || '—' }}</td>
              <td><span class="badge-primary">P{{ pos.level }}</span></td>
              <td><span :class="pos.is_active ? 'badge-success' : 'badge-gray'">{{ pos.is_active ? '启用' : '停用' }}</span></td>
              <td>
                <div class="flex items-center gap-2">
                  <button @click="openModal(pos)" class="text-blue-500 hover:text-blue-700 text-xs font-medium">编辑</button>
                  <button @click="deletePos(pos)" class="text-red-400 hover:text-red-600 text-xs font-medium">删除</button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <Modal v-model="showModal" :title="editing ? '编辑职位' : '新增职位'">
      <form @submit.prevent="save" class="space-y-4">
        <div class="grid grid-cols-2 gap-4">
          <div>
            <label class="label">职位名称 *</label>
            <input v-model="form.name" class="input-field" required />
          </div>
          <div>
            <label class="label">职位编码</label>
            <input v-model="form.code" class="input-field" placeholder="如: POS001" />
          </div>
          <div>
            <label class="label">所属部门</label>
            <select v-model="form.department_id" class="input-field">
              <option value="">请选择</option>
              <option v-for="d in departments" :key="d.id" :value="d.id">{{ d.name }}</option>
            </select>
          </div>
          <div>
            <label class="label">职级 (1-10)</label>
            <input v-model.number="form.level" type="number" min="1" max="10" class="input-field" />
          </div>
          <div class="col-span-2">
            <label class="label">描述</label>
            <textarea v-model="form.description" class="input-field" rows="2"></textarea>
          </div>
          <div class="col-span-2 flex items-center gap-2">
            <input type="checkbox" v-model="form.is_active" id="pos_active" />
            <label for="pos_active" class="text-sm text-slate-700">启用</label>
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
import { ref, reactive, onMounted } from 'vue'
import { positionsApi, departmentsApi } from '@/api/org'
import { useAppStore } from '@/stores/app'
import { Plus, Loader2 } from '@lucide/vue'
import Modal from '@/components/common/Modal.vue'

const appStore = useAppStore()
const positions = ref([])
const departments = ref([])
const loading = ref(false)
const showModal = ref(false)
const editing = ref(null)
const saving = ref(false)
const filterDept = ref('')
const form = reactive({ name: '', code: '', department_id: '', level: 1, description: '', is_active: true })

async function load() {
  loading.value = true
  const { data } = await positionsApi.list(filterDept.value || undefined)
  positions.value = data || []
  loading.value = false
}

function openModal(pos = null) {
  editing.value = pos
  Object.assign(form, pos ? { name: pos.name, code: pos.code||'', department_id: pos.department_id||'', level: pos.level||1, description: pos.description||'', is_active: pos.is_active } : { name:'', code:'', department_id:'', level:1, description:'', is_active:true })
  showModal.value = true
}

async function save() {
  saving.value = true
  try {
    const payload = { ...form, department_id: form.department_id || null }
    if (editing.value) { await positionsApi.update(editing.value.id, payload); appStore.success('职位更新成功') }
    else { await positionsApi.create(payload); appStore.success('职位创建成功') }
    showModal.value = false
    await load()
  } catch (e) { appStore.error(e.message) } finally { saving.value = false }
}

async function deletePos(pos) {
  if (!confirm(`确认删除职位「${pos.name}」？`)) return
  try { await positionsApi.delete(pos.id); appStore.success('删除成功'); await load() }
  catch (e) { appStore.error(e.message) }
}

onMounted(async () => {
  const { data } = await departmentsApi.list()
  departments.value = data || []
  await load()
})
</script>
