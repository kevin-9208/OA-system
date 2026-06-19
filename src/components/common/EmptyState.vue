<template>
  <div class="flex flex-col items-center justify-center py-16 text-slate-400">
    <component :is="icon" class="w-12 h-12 mb-3 opacity-30" />
    <p class="text-sm font-medium">{{ title }}</p>
    <p v-if="subtitle" class="text-xs mt-1">{{ subtitle }}</p>
    <slot />
  </div>
</template>
<script setup>
import { Inbox } from '@lucide/vue'
defineProps({
  icon: { default: () => Inbox },
  title: { type: String, default: '暂无数据' },
  subtitle: String
})
</script>
