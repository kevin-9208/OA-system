import { defineStore } from 'pinia'
import { ref } from 'vue'

export const useAppStore = defineStore('app', () => {
  const sidebarCollapsed = ref(false)
  const notifications = ref([])
  const toasts = ref([])
  let toastId = 0

  function toggleSidebar() {
    sidebarCollapsed.value = !sidebarCollapsed.value
  }

  function toast(message, type = 'info', duration = 3000) {
    const id = ++toastId
    toasts.value.push({ id, message, type })
    setTimeout(() => {
      toasts.value = toasts.value.filter(t => t.id !== id)
    }, duration)
  }

  function success(msg) { toast(msg, 'success') }
  function error(msg) { toast(msg, 'error') }
  function info(msg) { toast(msg, 'info') }
  function warning(msg) { toast(msg, 'warning') }

  function removeToast(id) {
    toasts.value = toasts.value.filter(t => t.id !== id)
  }

  return {
    sidebarCollapsed, notifications, toasts,
    toggleSidebar, toast, success, error, info, warning, removeToast
  }
})
