<template>
  <div>
    <div
      :class="['flex items-center gap-2 px-3 py-2 rounded-lg cursor-pointer transition-colors text-sm',
        selected === node.id ? 'bg-blue-50 text-blue-700 font-medium' : 'hover:bg-slate-50 text-slate-700']"
      :style="{ paddingLeft: (depth * 16 + 12) + 'px' }"
      @click="$emit('select', node)"
    >
      <button
        v-if="node.children?.length"
        @click.stop="expanded = !expanded"
        class="text-slate-400 hover:text-slate-600 w-4 h-4 flex items-center justify-center flex-shrink-0"
      >
        <ChevronRight :class="['w-3 h-3 transition-transform', expanded ? 'rotate-90' : '']" />
      </button>
      <span v-else class="w-4 h-4 flex-shrink-0" />
      <Building2 class="w-4 h-4 flex-shrink-0 text-slate-400" />
      <span class="truncate">{{ node.name }}</span>
      <span v-if="!node.is_active" class="ml-auto text-xs text-slate-400">停用</span>
    </div>
    <Transition name="tree">
      <div v-if="expanded && node.children?.length">
        <DeptTreeNode
          v-for="child in node.children"
          :key="child.id"
          :node="child"
          :selected="selected"
          :depth="depth + 1"
          @select="$emit('select', $event)"
        />
      </div>
    </Transition>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { ChevronRight, Building2 } from '@lucide/vue'
const props = defineProps({ node: Object, selected: String, depth: { type: Number, default: 0 } })
defineEmits(['select'])
const expanded = ref(true)
</script>

<style scoped>
.tree-enter-active, .tree-leave-active { transition: all 0.2s ease; }
.tree-enter-from, .tree-leave-to { opacity: 0; transform: translateY(-4px); }
</style>
