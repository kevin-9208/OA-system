<template>
  <div v-if="totalPages > 1" class="flex items-center justify-between px-4 py-3 border-t border-slate-100">
    <span class="text-sm text-slate-500">共 {{ total }} 条，第 {{ page }}/{{ totalPages }} 页</span>
    <div class="flex items-center gap-1">
      <button :disabled="page <= 1" @click="$emit('change', page - 1)"
        class="px-3 py-1.5 text-sm rounded-lg border border-slate-200 disabled:opacity-40 hover:bg-slate-50 transition-colors">上一页</button>
      <button
        v-for="p in pages" :key="p"
        @click="p !== '...' && $emit('change', p)"
        :class="['px-3 py-1.5 text-sm rounded-lg border transition-colors',
          p === page ? 'bg-blue-600 text-white border-blue-600' :
          p === '...' ? 'border-transparent cursor-default text-slate-400' :
          'border-slate-200 hover:bg-slate-50']"
      >{{ p }}</button>
      <button :disabled="page >= totalPages" @click="$emit('change', page + 1)"
        class="px-3 py-1.5 text-sm rounded-lg border border-slate-200 disabled:opacity-40 hover:bg-slate-50 transition-colors">下一页</button>
    </div>
  </div>
</template>

<script setup>
import { computed } from 'vue'
const props = defineProps({ page: Number, total: Number, pageSize: { type: Number, default: 20 } })
defineEmits(['change'])
const totalPages = computed(() => Math.ceil(props.total / props.pageSize))
const pages = computed(() => {
  const p = props.page, t = totalPages.value
  if (t <= 7) return Array.from({ length: t }, (_, i) => i + 1)
  if (p <= 4) return [1, 2, 3, 4, 5, '...', t]
  if (p >= t - 3) return [1, '...', t-4, t-3, t-2, t-1, t]
  return [1, '...', p-1, p, p+1, '...', t]
})
</script>
