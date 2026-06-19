<template>
  <Modal v-model="modelValue" :title="title" size="sm" @update:modelValue="$emit('update:modelValue', $event)">
    <p class="text-slate-600 text-sm mb-6">{{ message }}</p>
    <div class="flex justify-end gap-3">
      <button @click="$emit('update:modelValue', false)" class="btn-secondary">取消</button>
      <button @click="$emit('confirm'); $emit('update:modelValue', false)"
        :class="danger ? 'btn-danger' : 'btn-primary'">确认</button>
    </div>
  </Modal>
</template>

<script setup>
import Modal from './Modal.vue'
defineProps({ modelValue: Boolean, title: { type: String, default: '确认操作' }, message: String, danger: Boolean })
defineEmits(['update:modelValue', 'confirm'])
</script>
