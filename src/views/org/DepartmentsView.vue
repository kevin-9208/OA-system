<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">部门管理</h1>
      <button @click="openModal()" class="btn-primary flex items-center gap-2">
        <Plus class="w-4 h-4" /> 新增部门
      </button>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
      <!-- Tree -->
      <div class="card p-5">
        <h3 class="font-semibold text-slate-700 mb-4">部门树</h3>
        <div v-if="loading" class="text-slate-400 text-sm">加载中...</div>
        <DeptTree v-else :nodes="deptTree" @select="onSelectDept" :selected="selectedDept?.id" />
      </div>

      <!-- Detail / Edit -->
      <div class="card p-5">
        <div v-if="!selectedDept" class="flex flex-col items-center justify-center h-64 text-slate-400">
          <Building2 class="w-12 h-12 mb-2 opacity-30" />
          <p class="text-sm">点击左侧部门查看详情</p>
        </div>
        <template v-else>
          <div class="flex items-start justify-between mb-4">
            <div>
              <h3 class="font-semibold text-slate-900 text-lg">{{ selectedDept.name }}</h3>
              <p class="text-slate-400 text-sm">编码: {{ selectedDept.code || '未设置' }}</p>
            </div>
            <div class="flex gap-2">
              <button @click="openModal(selectedDept)" class="btn-secondary text-xs py-1.5 flex items-center gap-1">
                <Pencil class="w-3 h-3" />编辑
              </button>
              <button @click="deleteDept(selectedDept)" class="btn-danger text-xs py-1.5 flex items-center gap-1">
                <Trash2 class="w-3 h-3" />删除
              </button>
            </div>
          </div>
          <div class="space-y-3 text-sm">
            <div class="flex gap-2"><span class="text-slate-400 w-20">上级部门</span><span>{{ selectedDept.parent?.name || '顶级部门' }}</span></div>
            <div class="flex gap-2"><span class="text-slate-400 w-20">部门主管</span><span>{{ selectedDept.manager?.name || '未指定' }}</span></div>
            <div class="flex gap-2"><span class="text-slate-400 w-20">层级</span><span>第 {{ selectedDept.level }} 级</span></div>
            <div class="flex gap-2"><span class="text-slate-400 w-20">状态</span>
              <span :class="selectedDept.is_active ? 'badge-success' : 'badge-gray'">{{ selectedDept.is_active ? '启用' : '停用' }}</span>
            </div>
            <div v-if="selectedDept.description" class="flex gap-2"><span class="text-slate-400 w-20">描述</span><span>{{ selectedDept.description }}</span></div>
          </div>
        </template>
      </div>
    </div>

    <!-- Modal -->
    <Modal v-model="showModal" :title="editingDept ? '编辑部门' : '新增部门'">
      <form @submit.prevent="saveDept" class="space-y-4">
        <div class="grid grid-cols-2 gap-4">
          <div>
            <label class="label">部门名称 *</label>
            <input v-model="form.name" class="input-field" placeholder="请输入部门名称" required />
          </div>
          <div>
            <label class="label">部门编码</label>
            <input v-model="form.code" class="input-field" placeholder="如: DEPT001" />
          </div>
          <div>
            <label class="label">上级部门</label>
            <select v-model="form.parent_id" class="input-field">
              <option value="">顶级部门</option>
              <option v-for="d in flatDepts.filter(d => d.id !== editingDept?.id)" :key="d.id" :value="d.id">{{ '　'.repeat(d.level - 1) }}{{ d.name }}</option>
            </select>
          </div>
          <div>
            <label class="label">排序</label>
            <input v-model.number="form.sort_order" type="number" class="input-field" placeholder="0" />
          </div>
          <div class="col-span-2">
            <label class="label">描述</label>
            <textarea v-model="form.description" class="input-field" rows="2"></textarea>
          </div>
          <div class="col-span-2 flex items-center gap-2">
            <input type="checkbox" v-model="form.is_active" id="is_active" class="rounded" />
            <label for="is_active" class="text-sm text-slate-700">启用</label>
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
import { departmentsApi } from '@/api/org'
import { useAppStore } from '@/stores/app'
import { Plus, Building2, Pencil, Trash2, Loader2 } from '@lucide/vue'
import Modal from '@/components/common/Modal.vue'
import DeptTree from '@/components/common/DeptTree.vue'

const appStore = useAppStore()
const departments = ref([])
const loading = ref(false)
const showModal = ref(false)
const editingDept = ref(null)
const selectedDept = ref(null)
const saving = ref(false)

const form = reactive({ name: '', code: '', parent_id: '', description: '', sort_order: 0, is_active: true })

const flatDepts = computed(() => departments.value)
const deptTree = computed(() => departmentsApi.buildTree(departments.value))

async function load() {
  loading.value = true
  const { data } = await departmentsApi.list()
  departments.value = data || []
  loading.value = false
}

function onSelectDept(dept) {
  selectedDept.value = dept
}

function openModal(dept = null) {
  editingDept.value = dept
  if (dept) {
    Object.assign(form, { name: dept.name, code: dept.code || '', parent_id: dept.parent_id || '', description: dept.description || '', sort_order: dept.sort_order || 0, is_active: dept.is_active })
  } else {
    Object.assign(form, { name: '', code: '', parent_id: '', description: '', sort_order: 0, is_active: true })
  }
  showModal.value = true
}

async function saveDept() {
  saving.value = true
  try {
    const payload = {
      ...form,
      parent_id: form.parent_id || null,
      level: form.parent_id ? (flatDepts.value.find(d => d.id === form.parent_id)?.level || 0) + 1 : 1
    }
    if (editingDept.value) {
      await departmentsApi.update(editingDept.value.id, payload)
      appStore.success('部门更新成功')
    } else {
      await departmentsApi.create(payload)
      appStore.success('部门创建成功')
    }
    showModal.value = false
    await load()
  } catch (err) {
    appStore.error(err.message)
  } finally {
    saving.value = false
  }
}

async function deleteDept(dept) {
  if (!confirm(`确认删除部门「${dept.name}」？此操作不可恢复。`)) return
  try {
    await departmentsApi.delete(dept.id)
    appStore.success('删除成功')
    selectedDept.value = null
    await load()
  } catch (err) {
    appStore.error(err.message)
  }
}

onMounted(load)
</script>
