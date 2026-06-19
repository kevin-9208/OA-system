<template>
  <div class="max-w-xl space-y-6">
    <div class="flex items-center gap-3">
      <button @click="$router.back()" class="text-slate-400 hover:text-slate-600"><ArrowLeft class="w-5 h-5" /></button>
      <h1 class="page-title">申请请假</h1>
    </div>

    <div class="card p-6">
      <form @submit.prevent="submit" class="space-y-5">
        <div>
          <label class="label">请假类型 *</label>
          <div class="grid grid-cols-4 gap-2">
            <button v-for="t in leaveTypes" :key="t.key" type="button"
              @click="form.leave_type = t.key"
              :class="['py-2.5 rounded-xl border text-sm font-medium transition-all',
                form.leave_type === t.key
                  ? 'border-blue-500 bg-blue-50 text-blue-700'
                  : 'border-slate-200 text-slate-600 hover:border-slate-300']">
              {{ t.label }}
            </button>
          </div>
        </div>

        <div class="grid grid-cols-2 gap-4">
          <div>
            <label class="label">开始日期 *</label>
            <input v-model="form.start_date" type="date" class="input-field" required @change="calcDays" />
          </div>
          <div>
            <label class="label">结束日期 *</label>
            <input v-model="form.end_date" type="date" class="input-field" required @change="calcDays" />
          </div>
        </div>

        <div class="bg-blue-50 rounded-xl p-4 text-center">
          <span class="text-3xl font-bold text-blue-600">{{ form.days }}</span>
          <span class="text-blue-400 text-sm ml-1">天</span>
          <p class="text-xs text-blue-400 mt-0.5">请假时长（仅工作日）</p>
        </div>

        <div>
          <label class="label">请假原因 *</label>
          <textarea v-model="form.reason" class="input-field" rows="4" placeholder="请详细说明请假原因..." required></textarea>
        </div>

        <div>
          <label class="label">附件（可选）</label>
          <input type="file" @change="handleFile" class="input-field text-sm" />
          <p class="text-xs text-slate-400 mt-1">支持 PDF、图片，最大 10MB</p>
        </div>

        <div class="bg-amber-50 rounded-xl p-3 text-sm text-amber-700">
          <p class="font-medium mb-1">审批流程</p>
          <div class="flex items-center gap-2 text-xs">
            <span class="bg-amber-100 px-2 py-1 rounded">员工申请</span>
            <span>→</span>
            <span class="bg-amber-100 px-2 py-1 rounded">部门主管审批</span>
            <span>→</span>
            <span class="bg-amber-100 px-2 py-1 rounded">人事审批</span>
            <span>→</span>
            <span class="bg-amber-100 px-2 py-1 rounded">完成</span>
          </div>
        </div>

        <div class="flex justify-end gap-3 pt-2">
          <button type="button" @click="$router.back()" class="btn-secondary">取消</button>
          <button type="submit" :disabled="saving || form.days <= 0" class="btn-primary flex items-center gap-2">
            <Loader2 v-if="saving" class="w-4 h-4 animate-spin" />提交申请
          </button>
        </div>
      </form>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { leaveApi } from '@/api/index'
import dayjs from 'dayjs'
import { ArrowLeft, Loader2 } from '@lucide/vue'

const router = useRouter()
const authStore = useAuthStore()
const appStore = useAppStore()
const saving = ref(false)

const leaveTypes = [
  { key: 'annual', label: '年假' },
  { key: 'sick', label: '病假' },
  { key: 'personal', label: '事假' },
  { key: 'compensatory', label: '调休' },
]

const form = reactive({ leave_type: 'annual', start_date: '', end_date: '', days: 0, reason: '', attachment_url: '' })

function calcDays() {
  if (!form.start_date || !form.end_date) return
  const start = dayjs(form.start_date), end = dayjs(form.end_date)
  if (end.isBefore(start)) { form.days = 0; return }
  // Count working days (Mon-Fri)
  let days = 0, cur = start
  while (!cur.isAfter(end)) {
    const d = cur.day()
    if (d !== 0 && d !== 6) days++
    cur = cur.add(1, 'day')
  }
  form.days = days
}

function handleFile(e) {
  // File upload handled on submit
}

async function submit() {
  if (!authStore.employee) return
  saving.value = true
  try {
    const { error } = await leaveApi.apply({
      employee_id: authStore.employee.id,
      leave_type: form.leave_type,
      start_date: form.start_date,
      end_date: form.end_date,
      days: form.days,
      reason: form.reason,
      status: 'pending',
    })
    if (error) throw error
    appStore.success('请假申请已提交，等待审批')
    router.push('/leave')
  } catch (e) {
    appStore.error('提交失败：' + e.message)
  } finally {
    saving.value = false
  }
}
</script>
