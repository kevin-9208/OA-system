<template>
  <div class="max-w-3xl mx-auto space-y-6">
    <div class="page-header">
      <h1 class="page-title">个人资料</h1>
    </div>

    <!-- Avatar & Basic info -->
    <div class="card p-6">
      <div class="flex items-start gap-6">
        <!-- Avatar -->
        <div class="flex-shrink-0">
          <div class="relative group">
            <div class="w-24 h-24 rounded-full bg-blue-100 flex items-center justify-center overflow-hidden border-4 border-white shadow-md">
              <img v-if="authStore.avatarUrl" :src="authStore.avatarUrl" class="w-full h-full object-cover" />
              <span v-else class="text-3xl font-bold text-blue-500">{{ authStore.displayName.charAt(0) }}</span>
            </div>
            <label class="absolute inset-0 rounded-full flex items-center justify-center bg-black/40 text-white opacity-0 group-hover:opacity-100 cursor-pointer transition-opacity">
              <Camera class="w-6 h-6" />
              <input type="file" accept="image/*" class="hidden" @change="handleAvatarChange" />
            </label>
          </div>
          <p class="text-xs text-slate-400 text-center mt-2">点击更换头像</p>
        </div>

        <!-- Info -->
        <div class="flex-1">
          <h2 class="text-xl font-semibold text-slate-900">{{ authStore.employee?.name || '未设置姓名' }}</h2>
          <p class="text-slate-500 text-sm mt-0.5">{{ authStore.role?.display_name }}</p>
          <div class="flex flex-wrap gap-3 mt-3 text-sm text-slate-600">
            <span class="flex items-center gap-1"><Building2 class="w-4 h-4" />{{ authStore.employee?.departments?.name || '未分配部门' }}</span>
            <span class="flex items-center gap-1"><Briefcase class="w-4 h-4" />{{ authStore.employee?.positions?.name || '未分配职位' }}</span>
            <span class="flex items-center gap-1"><Mail class="w-4 h-4" />{{ authStore.user?.email }}</span>
          </div>
        </div>
      </div>
    </div>

    <!-- Edit Profile -->
    <div class="card p-6">
      <h3 class="font-semibold text-slate-900 mb-4">基本信息</h3>
      <form @submit.prevent="handleUpdateProfile" class="grid grid-cols-2 gap-4">
        <div>
          <label class="label">姓名</label>
          <input v-model="profileForm.name" class="input-field" placeholder="请输入姓名" />
        </div>
        <div>
          <label class="label">手机号</label>
          <input v-model="profileForm.phone" class="input-field" placeholder="请输入手机号" />
        </div>
        <div>
          <label class="label">性别</label>
          <select v-model="profileForm.gender" class="input-field">
            <option value="">请选择</option>
            <option value="male">男</option>
            <option value="female">女</option>
          </select>
        </div>
        <div>
          <label class="label">紧急联系人</label>
          <input v-model="profileForm.emergency_contact" class="input-field" placeholder="紧急联系人姓名" />
        </div>
        <div class="col-span-2">
          <label class="label">个人简介</label>
          <textarea v-model="profileForm.bio" class="input-field" rows="3" placeholder="介绍一下自己..."></textarea>
        </div>
        <div class="col-span-2 flex justify-end">
          <button type="submit" :disabled="saving" class="btn-primary flex items-center gap-2">
            <Loader2 v-if="saving" class="w-4 h-4 animate-spin" />
            保存修改
          </button>
        </div>
      </form>
    </div>

    <!-- Change Password -->
    <div class="card p-6">
      <h3 class="font-semibold text-slate-900 mb-4">修改密码</h3>
      <form @submit.prevent="handleChangePassword" class="space-y-4 max-w-sm">
        <div>
          <label class="label">新密码</label>
          <input v-model="passForm.newPassword" type="password" class="input-field" placeholder="至少8位" minlength="8" />
        </div>
        <div>
          <label class="label">确认新密码</label>
          <input v-model="passForm.confirmPassword" type="password" class="input-field" placeholder="再次输入新密码" />
        </div>
        <div v-if="passError" class="text-red-500 text-sm">{{ passError }}</div>
        <div v-if="passSuccess" class="text-emerald-500 text-sm">{{ passSuccess }}</div>
        <button type="submit" :disabled="changingPass" class="btn-primary flex items-center gap-2">
          <Loader2 v-if="changingPass" class="w-4 h-4 animate-spin" />
          修改密码
        </button>
      </form>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { Camera, Building2, Briefcase, Mail, Loader2 } from '@lucide/vue'

const authStore = useAuthStore()
const appStore = useAppStore()

const saving = ref(false)
const changingPass = ref(false)
const passError = ref('')
const passSuccess = ref('')

const profileForm = reactive({
  name: '',
  phone: '',
  gender: '',
  emergency_contact: '',
  bio: ''
})

const passForm = reactive({ newPassword: '', confirmPassword: '' })

onMounted(() => {
  const e = authStore.employee
  if (e) {
    profileForm.name = e.name || ''
    profileForm.phone = e.phone || ''
    profileForm.gender = e.gender || ''
    profileForm.emergency_contact = e.emergency_contact || ''
    profileForm.bio = e.bio || ''
  }
})

async function handleAvatarChange(e) {
  const file = e.target.files[0]
  if (!file) return
  try {
    await authStore.uploadAvatar(file)
    appStore.success('头像更新成功')
  } catch (err) {
    appStore.error('头像上传失败: ' + err.message)
  }
}

async function handleUpdateProfile() {
  saving.value = true
  try {
    await authStore.updateProfile(profileForm)
    appStore.success('资料更新成功')
  } catch (err) {
    appStore.error('更新失败: ' + err.message)
  } finally {
    saving.value = false
  }
}

async function handleChangePassword() {
  passError.value = ''
  passSuccess.value = ''
  if (passForm.newPassword !== passForm.confirmPassword) {
    passError.value = '两次密码不一致'
    return
  }
  changingPass.value = true
  try {
    await authStore.updatePassword(passForm.newPassword)
    passSuccess.value = '密码修改成功'
    passForm.newPassword = ''
    passForm.confirmPassword = ''
  } catch (err) {
    passError.value = err.message
  } finally {
    changingPass.value = false
  }
}
</script>
