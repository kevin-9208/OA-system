<template>
  <div class="max-w-xl space-y-6">
    <div class="flex items-center gap-3">
      <button @click="$router.back()" class="text-slate-400 hover:text-slate-600"><ArrowLeft class="w-5 h-5" /></button>
      <h1 class="page-title">发起申请</h1>
    </div>

    <!-- Type selection -->
    <div class="grid grid-cols-2 gap-3">
      <button v-for="t in applyTypes" :key="t.key" @click="selectType(t)"
        :class="['card p-4 text-left transition-all hover:shadow-md', selectedType?.key === t.key ? 'ring-2 ring-blue-500 bg-blue-50' : '']">
        <div :class="['w-10 h-10 rounded-xl flex items-center justify-center mb-3', t.bg]">
          <component :is="t.icon" :class="['w-5 h-5', t.color]" />
        </div>
        <p class="font-semibold text-slate-800 text-sm">{{ t.label }}</p>
        <p class="text-xs text-slate-400 mt-0.5">{{ t.desc }}</p>
      </button>
    </div>

    <!-- Dynamic form -->
    <div v-if="selectedType" class="card p-6">
      <h3 class="font-semibold text-slate-800 mb-5">{{ selectedType.label }}</h3>
      <form @submit.prevent="submit" class="space-y-4">
        <div>
          <label class="label">申请标题 *</label>
          <input v-model="form.title" class="input-field" :placeholder="`${selectedType.label}申请`" required />
        </div>

        <!-- Leave fields -->
        <template v-if="selectedType.key === 'leave'">
          <div class="grid grid-cols-2 gap-4">
            <div>
              <label class="label">假期类型</label>
              <select v-model="form.content.leave_type" class="input-field">
                <option value="annual">年假</option>
                <option value="sick">病假</option>
                <option value="personal">事假</option>
                <option value="compensatory">调休</option>
              </select>
            </div>
            <div>
              <label class="label">天数</label>
              <input v-model.number="form.content.days" type="number" min="0.5" step="0.5" class="input-field" />
            </div>
            <div>
              <label class="label">开始日期</label>
              <input v-model="form.content.start_date" type="date" class="input-field" />
            </div>
            <div>
              <label class="label">结束日期</label>
              <input v-model="form.content.end_date" type="date" class="input-field" />
            </div>
          </div>
        </template>

        <!-- Expense fields -->
        <template v-if="selectedType.key === 'expense'">
          <div class="grid grid-cols-2 gap-4">
            <div>
              <label class="label">报销类型</label>
              <select v-model="form.content.expense_type" class="input-field">
                <option value="travel">差旅费</option>
                <option value="meals">餐费</option>
                <option value="office">办公用品</option>
                <option value="other">其他</option>
              </select>
            </div>
            <div>
              <label class="label">金额（元）</label>
              <input v-model.number="form.content.amount" type="number" min="0" step="0.01" class="input-field" />
            </div>
            <div>
              <label class="label">发生日期</label>
              <input v-model="form.content.expense_date" type="date" class="input-field" />
            </div>
          </div>
        </template>

        <!-- Business trip fields -->
        <template v-if="selectedType.key === 'business_trip'">
          <div class="grid grid-cols-2 gap-4">
            <div>
              <label class="label">出发地</label>
              <input v-model="form.content.from_city" class="input-field" placeholder="如：北京" />
            </div>
            <div>
              <label class="label">目的地</label>
              <input v-model="form.content.to_city" class="input-field" placeholder="如：上海" />
            </div>
            <div>
              <label class="label">出发日期</label>
              <input v-model="form.content.start_date" type="date" class="input-field" />
            </div>
            <div>
              <label class="label">返回日期</label>
              <input v-model="form.content.end_date" type="date" class="input-field" />
            </div>
            <div>
              <label class="label">预计费用（元）</label>
              <input v-model.number="form.content.budget" type="number" class="input-field" />
            </div>
          </div>
        </template>

        <!-- Purchase fields -->
        <template v-if="selectedType.key === 'purchase'">
          <div class="grid grid-cols-2 gap-4">
            <div class="col-span-2">
              <label class="label">采购物品</label>
              <input v-model="form.content.item_name" class="input-field" placeholder="物品名称" />
            </div>
            <div>
              <label class="label">数量</label>
              <input v-model.number="form.content.quantity" type="number" min="1" class="input-field" />
            </div>
            <div>
              <label class="label">预计金额（元）</label>
              <input v-model.number="form.content.amount" type="number" class="input-field" />
            </div>
            <div>
              <label class="label">供应商</label>
              <input v-model="form.content.supplier" class="input-field" />
            </div>
          </div>
        </template>

        <div>
          <label class="label">说明备注</label>
          <textarea v-model="form.content.remark" class="input-field" rows="3" placeholder="补充说明..."></textarea>
        </div>

        <div class="flex justify-end gap-3 pt-2">
          <button type="button" @click="$router.back()" class="btn-secondary">取消</button>
          <button type="submit" :disabled="saving" class="btn-primary flex items-center gap-2">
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
import { approvalApi } from '@/api/index'
import { ArrowLeft, Loader2, CalendarOff, Receipt, Plane, ShoppingCart } from '@lucide/vue'

const router = useRouter()
const authStore = useAuthStore()
const appStore = useAppStore()
const saving = ref(false)
const selectedType = ref(null)

const applyTypes = [
  { key:'leave', label:'请假申请', desc:'事假、年假、病假、调休', icon: CalendarOff, bg:'bg-blue-50', color:'text-blue-500' },
  { key:'expense', label:'报销申请', desc:'差旅、餐饮、办公用品', icon: Receipt, bg:'bg-emerald-50', color:'text-emerald-500' },
  { key:'business_trip', label:'出差申请', desc:'国内外出差审批', icon: Plane, bg:'bg-purple-50', color:'text-purple-500' },
  { key:'purchase', label:'采购申请', desc:'物料、设备采购审批', icon: ShoppingCart, bg:'bg-amber-50', color:'text-amber-500' },
]

const form = reactive({ title: '', content: {} })

function selectType(t) {
  selectedType.value = t
  form.title = ''
  form.content = {}
}

async function submit() {
  if (!authStore.employee || !selectedType.value) return
  saving.value = true
  try {
    const { error } = await approvalApi.create({
      applicant_id: authStore.employee.id,
      type: selectedType.value.key,
      title: form.title || selectedType.value.label,
      content: form.content,
      total_steps: 2,
      current_step: 1,
      status: 'processing',
      approvals: [],
    })
    if (error) throw error
    appStore.success('申请已提交，等待审批')
    router.push('/approval')
  } catch (e) {
    appStore.error('提交失败：' + e.message)
  } finally {
    saving.value = false
  }
}
</script>
