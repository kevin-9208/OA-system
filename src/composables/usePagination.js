import { ref, computed } from 'vue'

export function usePagination(pageSize = 20) {
  const page = ref(1)
  const total = ref(0)

  const totalPages = computed(() => Math.ceil(total.value / pageSize))
  const offset = computed(() => (page.value - 1) * pageSize)

  function reset() { page.value = 1 }
  function setTotal(n) { total.value = n }
  function goTo(p) { page.value = Math.max(1, Math.min(p, totalPages.value)) }

  return { page, total, pageSize, totalPages, offset, reset, setTotal, goTo }
}
