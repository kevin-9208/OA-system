<template>
  <div>
    <h2 class="text-xl font-semibold text-white mb-6 text-center">注册账号</h2>
    <form @submit.prevent="handleRegister" class="space-y-4">
      <div>
        <label class="block text-sm font-medium text-slate-300 mb-1">邮箱</label>
        <input v-model="form.email" type="email" placeholder="请输入邮箱" required
          class="w-full px-4 py-2.5 bg-white/10 border border-white/20 rounded-lg text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm" />
      </div>
      <div>
        <label class="block text-sm font-medium text-slate-300 mb-1">密码</label>
        <input v-model="form.password" type="password" placeholder="至少8位，包含字母和数字" required minlength="8"
          class="w-full px-4 py-2.5 bg-white/10 border border-white/20 rounded-lg text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm" />
      </div>
      <div>
        <label class="block text-sm font-medium text-slate-300 mb-1">确认密码</label>
        <input v-model="form.confirmPassword" type="password" placeholder="再次输入密码" required
          class="w-full px-4 py-2.5 bg-white/10 border border-white/20 rounded-lg text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-blue-500 text-sm" />
      </div>

      <div v-if="error" class="bg-red-500/20 border border-red-500/30 rounded-lg px-3 py-2 text-red-300 text-sm">{{ error }}</div>
      <div v-if="success" class="bg-emerald-500/20 border border-emerald-500/30 rounded-lg px-3 py-2 text-emerald-300 text-sm">{{ success }}</div>

      <button type="submit" :disabled="loading"
        class="w-full py-2.5 bg-blue-600 hover:bg-blue-500 text-white rounded-lg font-medium transition-colors flex items-center justify-center gap-2 text-sm disabled:opacity-50">
        <Loader2 v-if="loading" class="w-4 h-4 animate-spin" />
        {{ loading ? '注册中...' : '注册' }}
      </button>
    </form>
    <div class="mt-6 text-center">
      <span class="text-slate-400 text-sm">已有账号？</span>
      <router-link to="/auth/login" class="text-blue-400 hover:text-blue-300 text-sm font-medium ml-1">立即登录</router-link>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { Loader2 } from '@lucide/vue'

const authStore = useAuthStore()
const form = reactive({ email: '', password: '', confirmPassword: '' })
const loading = ref(false)
const error = ref('')
const success = ref('')

async function handleRegister() {
  error.value = ''
  if (form.password !== form.confirmPassword) { error.value = '两次密码不一致'; return }
  if (form.password.length < 8) { error.value = '密码至少8位'; return }
  loading.value = true
  const result = await authStore.register(form.email, form.password)
  if (result.success) {
    success.value = '注册成功！请检查邮箱验证后登录。'
  } else {
    error.value = result.error
  }
  loading.value = false
}
</script>
