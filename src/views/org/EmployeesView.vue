<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">员工管理</h1>
      <button @click="openModal()" class="btn-primary flex items-center gap-2"><Plus class="w-4 h-4" />新增员工</button>
    </div>

    <!-- Filters -->
    <div class="card p-4 flex flex-wrap items-center gap-3">
      <div class="relative">
        <Search class="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-400" />
        <input v-model="filters.search" @input="debouncedLoad" placeholder="搜索姓名..." class="input-field pl-9 w-48" />
      </div>
      <select v-model="filters.department_id" @change="load" class="input-field w-40">
        <option value="">全部部门</option>
        <option v-for="d in departments" :key="d.id" :value="d.id">{{ d.name }}</option>
      </select>
      <select v-model="filters.status" @change="load" class="input-field w-32">
        <option value="">全部状态</option>
        <option value="active">在职</option>
        <option value="inactive">停用</option>
        <option value="resigned">离职</option>
      </select>
    </div>

    <!-- Table -->
    <div class="card">
      <div class="table-wrapper border-0 rounded-none">
        <table>
          <thead>
            <tr>
              <th>员工</th><th>工号</th><th>部门</th><th>职位</th><th>角色</th><th>入职日期</th><th>状态</th><th>操作</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="loading"><td colspan="8" class="text-center py-10 text-slate-400">加载中...</td></tr>
            <tr v-else-if="employees.length === 0"><td colspan="8" class="text-center py-10 text-slate-400">暂无员工数据</td></tr>
            <tr v-for="emp in employees" :key="emp.id">
              <td>
                <div class="flex items-center gap-3">
                  <div class="w-8 h-8 rounded-full bg-blue-100 flex items-center justify-center overflow-hidden flex-shrink-0">
                    <img v-if="emp.avatar_url" :src="emp.avatar_url" class="w-full h-full object-cover" />
                    <span v-else class="text-blue-600 font-medium text-sm">{{ emp.name?.charAt(0) }}</span>
                  </div>
                  <div>
                    <p class="font-medium text-slate-800">{{ emp.name }}</p>
                    <p class="text-xs text-slate-400">{{ emp.email }}</p>
                  </div>
                </div>
              </td>
              <td class="text-slate-500 font-mono text-xs">{{ emp.employee_no }}</td>
              <td>{{ emp.departments?.name || '—' }}</td>
              <td>{{ emp.positions?.name || '—' }}</td>
              <td><span class="badge-primary">{{ emp.roles?.display_name || '—' }}</span></td>
              <td class="text-slate-500 text-xs">{{ emp.hire_date || '—' }}</td>
              <td>
                <span :class="{'active':'badge-success','inactive':'badge-gray','resigned':'badge-danger'}[emp.status] || 'badge-gray'">
                  {{ {'active':'在职','inactive':'停用','resigned':'离职'}[emp.status] || emp.status }}
                </span>
              </td>
              <td>
                <div class="flex items-center gap-2">
                  <router-link :to="'/org/employees/' + emp.id" class="text-blue-500 hover:text-blue-700 text-xs font-medium">详情</router-link>
                  <button @click="openModal(emp)" class="text-slate-500 hover:text-slate-700 text-xs font-medium">编辑</button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
      <Pagination :page="page" :total="total" :page-size="pageSize" @change="changePage" />
    </div>

    <!-- Modal -->
    <Modal v-model="showModal" :title="editing ? '编辑员工' : '新增员工'" size="lg">
      <form @submit.prevent="save" class="grid grid-cols-2 gap-4">
        <div><label class="label">姓名 *</label><input v-model="form.name" class="input-field" required /></div>
        <div><label class="label">工号 *</label><input v-model="form.employee_no" class="input-field" required /></div>
        <div><label class="label">邮箱</label><input v-model="form.email" type="email" class="input-field" /></div>
        <div><label class="label">手机</label><input v-model="form.phone" class="input-field" /></div>
        <div>
          <label class="label">部门</label>
          <select v-model="form.department_id" class="input-field">
            <option value="">请选择</option>
            <option v-for="d in departments" :key="d.id" :value="d.id">{{ d.name }}</option>
          </select>
        </div>
        <div>
          <label class="label">职位</label>
          <select v-model="form.position_id" class="input-field">
            <option value="">请选择</option>
            <option v-for="p in positions" :key="p.id" :value="p.id">{{ p.name }}</option>
          </select>
        </div>
        <div>
          <label class="label">角色</label>
          <select v-model="form.role_id" class="input-field">
            <option value="">请选择</option>
            <option v-for="r in roles" :key="r.id" :value="r.id">{{ r.display_name }}</option>
          </select>
        </div>
        <div>
          <label class="label">性别</label>
          <select v-model="form.gender" class="input-field">
            <option value="">请选择</option>
            <option value="male">男</option>
            <option value="female">女</option>
          </select>
        </div>
        <div><label class="label">入职日期</label><input v-model="form.hire_date" type="date" class="input-field" /></div>
        <div><label class="label">年假天数</label><input v-model.number="form.annual_leave_days" type="number" class="input-field" /></div>
        <div>
          <label class="label">在职状态</label>
          <select v-model="form.status" class="input-field">
            <option value="active">在职</option>
            <option value="inactive">停用</option>
            <option value="resigned">离职</option>
          </select>
        </div>
        <div><label class="label">工作地点</label><input v-model="form.work_location" class="input-field" /></div>
        <div class="col-span-2 flex justify-end gap-3 pt-2 border-t border-slate-100">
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
import { employeesApi, departmentsApi, positionsApi } from '@/api/org'
import { supabase } from '@/lib/supabase'
import { useAppStore } from '@/stores/app'
import { Plus, Search, Loader2 } from '@lucide/vue'
import Modal from '@/components/common/Modal.vue'
import Pagination from '@/components/common/Pagination.vue'

const appStore = useAppStore()
const employees = ref([])
const departments = ref([])
const positions = ref([])
const roles = ref([])
const loading = ref(false)
const showModal = ref(false)
const editing = ref(null)
const saving = ref(false)
const page = ref(1)
const total = ref(0)
const pageSize = 20
const filters = reactive({ search: '', department_id: '', status: '' })

const form = reactive({ name:'', employee_no:'', email:'', phone:'', department_id:'', position_id:'', role_id:'', gender:'', hire_date:'', annual_leave_days:5, status:'active', work_location:'' })

let searchTimer = null
function debouncedLoad() { clearTimeout(searchTimer); searchTimer = setTimeout(load, 400) }

async function load() {
  loading.value = true
  const { data, count } = await employeesApi.list({ ...filters, page: page.value, pageSize })
  employees.value = data || []
  total.value = count || 0
  loading.value = false
}

function changePage(p) { page.value = p; load() }

function openModal(emp = null) {
  editing.value = emp
  Object.assign(form, emp ? {
    name: emp.name||'', employee_no: emp.employee_no||'', email: emp.email||'', phone: emp.phone||'',
    department_id: emp.department_id||'', position_id: emp.position_id||'', role_id: emp.role_id||'',
    gender: emp.gender||'', hire_date: emp.hire_date||'', annual_leave_days: emp.annual_leave_days||5,
    status: emp.status||'active', work_location: emp.work_location||''
  } : { name:'', employee_no:'', email:'', phone:'', department_id:'', position_id:'', role_id:'', gender:'', hire_date:'', annual_leave_days:5, status:'active', work_location:'' })
  showModal.value = true
}

async function save() {
  saving.value = true
  try {
    const payload = { ...form, department_id: form.department_id||null, position_id: form.position_id||null, role_id: form.role_id||null, hire_date: form.hire_date||null }
    if (editing.value) { await employeesApi.update(editing.value.id, payload); appStore.success('员工信息更新成功') }
    else { await employeesApi.create(payload); appStore.success('员工创建成功') }
    showModal.value = false; await load()
  } catch (e) { appStore.error(e.message) } finally { saving.value = false }
}

onMounted(async () => {
  const [{ data: d }, { data: p }, { data: r }] = await Promise.all([
    departmentsApi.list(), positionsApi.list(),
    supabase.from('roles').select('*')
  ])
  departments.value = d || []; positions.value = p || []; roles.value = r || []
  await load()
})
</script>
