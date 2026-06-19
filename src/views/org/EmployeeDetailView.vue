<template>
  <div class="space-y-6 max-w-4xl">
    <div class="flex items-center gap-3">
      <button @click="$router.back()" class="text-slate-400 hover:text-slate-600"><ArrowLeft class="w-5 h-5" /></button>
      <h1 class="page-title">员工详情</h1>
    </div>

    <div v-if="loading" class="card p-10 text-center text-slate-400">加载中...</div>
    <template v-else-if="employee">
      <!-- Header card -->
      <div class="card p-6">
        <div class="flex items-start gap-6">
          <div class="w-20 h-20 rounded-2xl bg-blue-100 flex items-center justify-center overflow-hidden flex-shrink-0">
            <img v-if="employee.avatar_url" :src="employee.avatar_url" class="w-full h-full object-cover" />
            <span v-else class="text-blue-600 font-bold text-2xl">{{ employee.name?.charAt(0) }}</span>
          </div>
          <div class="flex-1">
            <div class="flex items-start justify-between">
              <div>
                <h2 class="text-xl font-bold text-slate-900">{{ employee.name }}</h2>
                <p class="text-slate-500 text-sm mt-0.5">{{ employee.positions?.name }} · {{ employee.departments?.name }}</p>
                <div class="flex items-center gap-2 mt-2">
                  <span class="badge-primary">{{ employee.roles?.display_name || '未分配角色' }}</span>
                  <span :class="{'active':'badge-success','inactive':'badge-gray','resigned':'badge-danger'}[employee.status]">
                    {{ {'active':'在职','inactive':'停用','resigned':'离职'}[employee.status] }}
                  </span>
                </div>
              </div>
              <span class="text-slate-400 font-mono text-sm">{{ employee.employee_no }}</span>
            </div>
          </div>
        </div>
      </div>

      <!-- Info grid -->
      <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
        <div class="card p-5">
          <h3 class="font-semibold text-slate-800 mb-4 flex items-center gap-2"><User class="w-4 h-4" />基本信息</h3>
          <dl class="space-y-3 text-sm">
            <div class="flex justify-between"><dt class="text-slate-400">性别</dt><dd>{{ {male:'男',female:'女'}[employee.gender] || '未填写' }}</dd></div>
            <div class="flex justify-between"><dt class="text-slate-400">手机</dt><dd>{{ employee.phone || '未填写' }}</dd></div>
            <div class="flex justify-between"><dt class="text-slate-400">邮箱</dt><dd>{{ employee.email || '未填写' }}</dd></div>
            <div class="flex justify-between"><dt class="text-slate-400">工作地点</dt><dd>{{ employee.work_location || '未填写' }}</dd></div>
            <div class="flex justify-between"><dt class="text-slate-400">紧急联系人</dt><dd>{{ employee.emergency_contact || '未填写' }}</dd></div>
          </dl>
        </div>
        <div class="card p-5">
          <h3 class="font-semibold text-slate-800 mb-4 flex items-center gap-2"><Briefcase class="w-4 h-4" />工作信息</h3>
          <dl class="space-y-3 text-sm">
            <div class="flex justify-between"><dt class="text-slate-400">上级主管</dt><dd>{{ employee.manager?.name || '暂无' }}</dd></div>
            <div class="flex justify-between"><dt class="text-slate-400">入职日期</dt><dd>{{ employee.hire_date || '—' }}</dd></div>
            <div class="flex justify-between"><dt class="text-slate-400">合同到期</dt><dd>{{ employee.contract_end || '—' }}</dd></div>
            <div class="flex justify-between"><dt class="text-slate-400">年假天数</dt><dd>{{ employee.annual_leave_days }} 天</dd></div>
            <div class="flex justify-between"><dt class="text-slate-400">雇佣类型</dt><dd>{{ {full_time:'全职',part_time:'兼职',contract:'合同'}[employee.employment_type] || '—' }}</dd></div>
          </dl>
        </div>
      </div>

      <!-- Recent attendance -->
      <div class="card p-5">
        <h3 class="font-semibold text-slate-800 mb-4 flex items-center gap-2"><Clock class="w-4 h-4" />本月考勤概览</h3>
        <div class="grid grid-cols-5 gap-3">
          <div v-for="s in statsItems" :key="s.label" class="text-center p-3 rounded-xl" :class="s.bg">
            <p class="text-2xl font-bold" :class="s.color">{{ s.value }}</p>
            <p class="text-xs text-slate-500 mt-1">{{ s.label }}</p>
          </div>
        </div>
      </div>
    </template>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { employeesApi } from '@/api/org'
import { attendanceApi } from '@/api/attendance'
import { ArrowLeft, User, Briefcase, Clock } from '@lucide/vue'

const route = useRoute()
const employee = ref(null)
const loading = ref(true)
const stats = ref({})

const statsItems = computed(() => [
  { label:'出勤', value: stats.value.total||0, bg:'bg-blue-50', color:'text-blue-600' },
  { label:'正常', value: stats.value.normal||0, bg:'bg-emerald-50', color:'text-emerald-600' },
  { label:'迟到', value: stats.value.late||0, bg:'bg-amber-50', color:'text-amber-600' },
  { label:'早退', value: stats.value.early_leave||0, bg:'bg-orange-50', color:'text-orange-600' },
  { label:'缺勤', value: stats.value.absent||0, bg:'bg-red-50', color:'text-red-600' },
])

onMounted(async () => {
  const { data } = await employeesApi.get(route.params.id)
  employee.value = data
  loading.value = false
  if (data) {
    const now = new Date()
    stats.value = await attendanceApi.getStats(data.id, now.getFullYear(), now.getMonth() + 1)
  }
})
</script>
