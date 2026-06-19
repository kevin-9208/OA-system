import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { supabase } from '@/lib/supabase'

export const useAuthStore = defineStore('auth', () => {
  const user = ref(null)
  const employee = ref(null)
  const role = ref(null)
  const permissions = ref([])
  const loading = ref(false)
  const initialized = ref(false)

  const isLoggedIn = computed(() => !!user.value)
  const isAdmin = computed(() => role.value?.name === 'super_admin')
  const isHR = computed(() => ['super_admin', 'hr'].includes(role.value?.name))
  const isManager = computed(() => ['super_admin', 'hr', 'dept_manager'].includes(role.value?.name))
  const avatarUrl = computed(() => employee.value?.avatar_url || null)
  const displayName = computed(() => employee.value?.name || user.value?.email || '用户')

  function hasPermission(perm) {
    if (!permissions.value.length) return false
    if (permissions.value.includes('*')) return true
    if (permissions.value.includes(perm)) return true
    const [module, action] = perm.split(':')
    if (permissions.value.includes(`${module}:*`)) return true
    return false
  }

  async function fetchEmployeeProfile(userId) {
    const { data, error } = await supabase
      .from('employees')
      .select(`*, roles(*)`)
      .eq('user_id', userId)
      .single()
    if (!error && data) {
      employee.value = data
      role.value = data.roles
      permissions.value = data.roles?.permissions || []
    }
    return data
  }

  async function login(email, password) {
    loading.value = true
    try {
      const { data, error } = await supabase.auth.signInWithPassword({ email, password })
      if (error) throw error
      user.value = data.user
      await fetchEmployeeProfile(data.user.id)
      return { success: true }
    } catch (err) {
      return { success: false, error: err.message }
    } finally {
      loading.value = false
    }
  }

  async function register(email, password, name) {
    loading.value = true
    try {
      const { data, error } = await supabase.auth.signUp({ email, password })
      if (error) throw error
      return { success: true, data }
    } catch (err) {
      return { success: false, error: err.message }
    } finally {
      loading.value = false
    }
  }

  async function logout() {
    await supabase.auth.signOut()
    user.value = null
    employee.value = null
    role.value = null
    permissions.value = []
  }

  async function updatePassword(newPassword) {
    const { error } = await supabase.auth.updateUser({ password: newPassword })
    if (error) throw error
    return true
  }

  async function updateProfile(updates) {
    const { data, error } = await supabase
      .from('employees')
      .update(updates)
      .eq('id', employee.value.id)
      .select()
      .single()
    if (error) throw error
    employee.value = { ...employee.value, ...data }
    return data
  }

  async function uploadAvatar(file) {
    const ext = file.name.split('.').pop()
    const path = `${user.value.id}/avatar.${ext}`
    const { error: uploadError } = await supabase.storage
      .from('avatars')
      .upload(path, file, { upsert: true })
    if (uploadError) throw uploadError
    const { data } = supabase.storage.from('avatars').getPublicUrl(path)
    await updateProfile({ avatar_url: data.publicUrl })
    return data.publicUrl
  }

  async function init() {
    const { data: { session } } = await supabase.auth.getSession()
    if (session?.user) {
      user.value = session.user
      await fetchEmployeeProfile(session.user.id)
    }
    initialized.value = true

    supabase.auth.onAuthStateChange(async (event, session) => {
      if (session?.user) {
        user.value = session.user
        await fetchEmployeeProfile(session.user.id)
      } else {
        user.value = null
        employee.value = null
        role.value = null
        permissions.value = []
      }
    })
  }

  return {
    user, employee, role, permissions, loading, initialized,
    isLoggedIn, isAdmin, isHR, isManager, avatarUrl, displayName,
    hasPermission, login, register, logout, updatePassword,
    updateProfile, uploadAvatar, init, fetchEmployeeProfile
  }
})
