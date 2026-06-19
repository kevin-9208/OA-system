<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">角色权限管理</h1>
      <button @click="openModal()" class="btn-primary flex items-center gap-2"><Plus class="w-4 h-4" />新增角色</button>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
      <!-- Roles list -->
      <div class="card p-4 space-y-2">
        <h3 class="font-semibold text-slate-700 text-sm px-1 mb-3">系统角色</h3>
        <button v-for="r in roles" :key="r.id" @click="selectedRole = r"
          :class="['w-full text-left p-3 rounded-xl transition-colors', selectedRole?.id === r.id ? 'bg-blue-50 border border-blue-200' : 'hover:bg-slate-50']">
          <div class="flex items-center justify-between">
            <div>
              <p class="font-medium text-sm text-slate-800">{{ r.display_name }}</p>
              <p class="text-xs text-slate-400 mt-0.5">{{ r.name }}</p>
            </div>
            <div class="flex items-center gap-1">
              <span class="text-xs text-slate-400">{{ getPermCount(r) }}项权限</span>
              <ChevronRight class="w-4 h-4 text-slate-300" />
            </div>
          </div>
        </button>
      </div>

      <!-- Role detail -->
      <div class="lg:col-span-2 card p-5">
        <div v-if="!selectedRole" class="flex flex-col items-center justify-center h-64 text-slate-400">
          <Shield class="w-12 h-12 mb-2 opacity-30" />
          <p class="text-sm">点击左侧角色查看权限配置</p>
        </div>
        <template v-else>
          <div class="flex items-start justify-between mb-5">
            <div>
              <h2 class="text-lg font-bold text-slate-900">{{ selectedRole.display_name }}</h2>
              <p class="text-sm text-slate-400">{{ selectedRole.description }}</p>
            </div>
            <div class="flex gap-2">
              <button @click="openModal(selectedRole)" class="btn-secondary text-xs py-1.5 flex items-center gap-1"><Pencil class="w-3 h-3" />编辑</button>
            </div>
          </div>

          <!-- Permissions -->
          <div v-if="isAllPerms(selectedRole)" class="bg-amber-50 border border-amber-200 rounded-xl p-3 mb-4 flex items-center gap-2 text-amber-700 text-sm">
            <Star class="w-4 h-4" />超级管理员拥有全部权限
          </div>
          <div v-else class="space-y-4">
            <div v-for="pg in permGroups" :key="pg.key">
              <p class="text-xs font-semibold text-slate-500 uppercase tracking-wide mb-2">{{ pg.label }}</p>
              <div class="flex flex-wrap gap-2">
                <div v-for="p in pg.perms" :key="p.key"
                  :class="['px-2.5 py-1 rounded-lg text-xs font-medium', hasRolePerm(selectedRole, p.key) ? 'bg-blue-100 text-blue-700' : 'bg-slate-100 text-slate-400']">
                  {{ p.label }}
                </div>
              </div>
            </div>
          </div>
        </template>
      </div>
    </div>

    <!-- Modal -->
    <Modal v-model="showModal" :title="editingRole ? '编辑角色' : '新增角色'" size="lg">
      <form @submit.prevent="save" class="space-y-4">
        <div class="grid grid-cols-2 gap-4">
          <div>
            <label class="label">角色名称 (英文) *</label>
            <input v-model="form.name" class="input-field" placeholder="如: dept_manager" required :disabled="!!editingRole" />
          </div>
          <div>
            <label class="label">显示名称 *</label>
            <input v-model="form.display_name" class="input-field" placeholder="如: 部门经理" required />
          </div>
          <div class="col-span-2">
            <label class="label">描述</label>
            <input v-model="form.description" class="input-field" placeholder="角色描述..." />
          </div>
        </div>
        <div>
          <label class="label mb-3 block">权限配置</label>
          <div class="space-y-4 max-h-64 overflow-y-auto p-1">
            <div v-for="pg in permGroups" :key="pg.key">
              <p class="text-xs font-semibold text-slate-500 uppercase mb-2">{{ pg.label }}</p>
              <div class="flex flex-wrap gap-2">
                <label v-for="p in pg.perms" :key="p.key" class="flex items-center gap-1.5 cursor-pointer">
                  <input type="checkbox" :value="p.key" v-model="form.permissions" class="rounded text-blue-600" />
                  <span class="text-xs text-slate-700">{{ p.label }}</span>
                </label>
              </div>
            </div>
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
import { useAppStore } from '@/stores/app'
import { supabase } from '@/lib/supabase'
import { Plus, ChevronRight, Shield, Pencil, Star, Loader2 } from '@lucide/vue'
import Modal from '@/components/common/Modal.vue'

const appStore = useAppStore()
const roles = ref([])
const selectedRole = ref(null)
const showModal = ref(false)
const editingRole = ref(null)
const saving = ref(false)
const form = reactive({ name: '', display_name: '', description: '', permissions: [] })

const permGroups = [
  { key:'user', label:'用户管理', perms: [{ key:'user:read', label:'查看' },{ key:'user:write', label:'编辑' },{ key:'user:delete', label:'删除' }] },
  { key:'dept', label:'组织管理', perms: [{ key:'dept:read', label:'查看部门' },{ key:'dept:write', label:'管理部门' },{ key:'pos:read', label:'查看职位' },{ key:'pos:write', label:'管理职位' }] },
  { key:'attendance', label:'考勤管理', perms: [{ key:'attendance:self', label:'自己打卡' },{ key:'attendance:read', label:'查看考勤' },{ key:'attendance:write', label:'修改考勤' }] },
  { key:'leave', label:'请假管理', perms: [{ key:'leave:self', label:'申请请假' },{ key:'leave:approve_dept', label:'部门审批' },{ key:'leave:approve_hr', label:'人事审批' }] },
  { key:'task', label:'任务管理', perms: [{ key:'task:self', label:'个人任务' },{ key:'task:write', label:'创建分配' },{ key:'task:read', label:'查看全部' }] },
  { key:'report', label:'报告管理', perms: [{ key:'report:self', label:'提交报告' },{ key:'report:read', label:'查看下属' },{ key:'report:read:all', label:'查看全部' }] },
  { key:'file', label:'文件管理', perms: [{ key:'file:read', label:'查看文件' },{ key:'file:upload', label:'上传文件' },{ key:'file:delete', label:'删除文件' }] },
  { key:'announcement', label:'公告管理', perms: [{ key:'announcement:read', label:'查看公告' },{ key:'announcement:write', label:'发布公告' }] },
]

const isAllPerms = r => Array.isArray(r.permissions) && r.permissions.includes('*')
const getPermCount = r => isAllPerms(r) ? '全部' : (r.permissions?.length || 0)
const hasRolePerm = (r, key) => {
  const p = r.permissions || []
  return p.includes('*') || p.includes(key) || p.includes(key.split(':')[0] + ':*')
}

async function load() {
  const { data } = await supabase.from('roles').select('*').order('created_at')
  roles.value = data || []
}

function openModal(role = null) {
  editingRole.value = role
  Object.assign(form, role
    ? { name: role.name, display_name: role.display_name, description: role.description||'', permissions: role.permissions || [] }
    : { name: '', display_name: '', description: '', permissions: [] })
  showModal.value = true
}

async function save() {
  saving.value = true
  try {
    const payload = { name: form.name, display_name: form.display_name, description: form.description, permissions: form.permissions }
    if (editingRole.value) {
      await supabase.from('roles').update(payload).eq('id', editingRole.value.id)
      appStore.success('角色已更新')
    } else {
      await supabase.from('roles').insert(payload)
      appStore.success('角色已创建')
    }
    showModal.value = false
    await load()
  } catch (e) { appStore.error(e.message) } finally { saving.value = false }
}

onMounted(load)
</script>
