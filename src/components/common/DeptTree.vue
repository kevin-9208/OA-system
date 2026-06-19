<template>
  <div class="space-y-0.5">
    <DeptTreeNode
      v-for="node in nodes"
      :key="node.id"
      :node="node"
      :selected="selected"
      @select="$emit('select', $event)"
    />
  </div>
</template>

<script setup>
import DeptTreeNode from './DeptTreeNode.vue'
defineProps({ nodes: Array, selected: String })
defineEmits(['select'])
</script>
