<template>
  <div>
    <h2 class="text-xl font-semibold text-white mb-6 text-center">欢迎登录</h2>

    <form @submit.prevent="handleLogin" class="space-y-4">
      <div>
        <label class="block text-sm font-medium text-slate-300 mb-1">邮箱</label>
        <input
          v-model="form.email"
          type="email"
          placeholder="请输入邮箱"
          required
          class="w-full px-4 py-2.5 bg-white/10 border border-white/20 rounded-lg text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent text-sm"
        />
      </div>
      <div>
        <label class="block text-sm font-medium text-slate-300 mb-1">密码</label>
        <div class="relative">
          <input
            v-model="form.password"
            :type="showPass ? 'text' : 'password'"
            placeholder="请输入密码"
            required
            class="w-full px-4 py-2.5 bg-white/10 border border-white/20 rounded-lg text-white placeholder-slate-500 focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-transparent text-sm pr-10"
          />
          <button type="button" @click="showPass = !showPass" class="absolute right-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-white">
            <Eye v-if="!showPass" class="w-4 h-4" />
            <EyeOff v-else class="w-4 h-4" />
          </button>
        </div>
      </div>

      <div v-if="error" class="bg-red-500/20 border border-red-500/30 rounded-lg px-3 py-2 text-red-300 text-sm">
        {{ error }}
      </div>

      <button
        type="submit"
        :disabled="loading"
        class="w-full py-2.5 bg-blue-600 hover:bg-blue-500 text-white rounded-lg font-medium transition-colors flex items-center justify-center gap-2 text-sm disabled:opacity-50"
      >
        <Loader2 v-if="loading" class="w-4 h-4 animate-spin" />
        {{ loading ? '登录中...' : '登录' }}
      </button>
    </form>

    <div class="mt-6 text-center">
      <span class="text-slate-400 text-sm">还没有账号？</span>
      <router-link to="/auth/register" class="text-blue-400 hover:text-blue-300 text-sm font-medium ml-1">立即注册</router-link>
    </div>

    <!-- Demo account hint -->
    <div class="mt-4 p-3 bg-blue-500/10 border border-blue-500/20 rounded-lg">
      <p class="text-xs text-blue-300 font-medium mb-1">演示账号</p>
      <p class="text-xs text-slate-400">15217652738@163.com / yy23456</p>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { Eye, EyeOff, Loader2 } from '@lucide/vue'

const router = useRouter()
const route = useRoute()
const authStore = useAuthStore()

const form = reactive({ email: '', password: '' })
const loading = ref(false)
const error = ref('')
const showPass = ref(false)

async function handleLogin() {
  loading.value = true
  error.value = ''
  const result = await authStore.login(form.email, form.password)
  if (result.success) {
    const redirect = route.query.redirect || '/dashboard'
    router.push(redirect)
  } else {
    error.value = result.error === 'Invalid login credentials' ? '邮箱或密码错误' : result.error
  }
  loading.value = false
}
</script>
