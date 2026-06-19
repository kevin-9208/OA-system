import { computed } from 'vue'
import { useAuthStore } from '@/stores/auth'

export function usePermission() {
  const authStore = useAuthStore()

  const can = (perm) => authStore.hasPermission(perm)
  const isAdmin = computed(() => authStore.isAdmin)
  const isHR = computed(() => authStore.isHR)
  const isManager = computed(() => authStore.isManager)
  const roleName = computed(() => authStore.role?.name)

  function canAny(...perms) {
    return perms.some(p => authStore.hasPermission(p))
  }

  function canAll(...perms) {
    return perms.every(p => authStore.hasPermission(p))
  }

  return { can, canAny, canAll, isAdmin, isHR, isManager, roleName }
}
