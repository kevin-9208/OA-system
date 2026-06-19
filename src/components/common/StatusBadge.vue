<template>
  <span :class="['px-2 py-0.5 text-xs font-medium rounded-full', badgeClass]">{{ label }}</span>
</template>
<script setup>
import { computed } from 'vue'
const props = defineProps({ type: String, value: String })
const MAP = {
  leave_status: { pending:'badge-warning', dept_approved:'badge-primary', hr_approved:'badge-success', rejected:'badge-danger', cancelled:'badge-gray' },
  leave_status_label: { pending:'待审批', dept_approved:'部门已批', hr_approved:'已批准', rejected:'已拒绝', cancelled:'已取消' },
  approval: { pending:'badge-warning', processing:'badge-primary', approved:'badge-success', rejected:'badge-danger', cancelled:'badge-gray' },
  approval_label: { pending:'待提交', processing:'审批中', approved:'已通过', rejected:'已拒绝', cancelled:'已取消' },
  task: { pending:'badge-gray', in_progress:'badge-primary', completed:'badge-success', cancelled:'badge-danger' },
  task_label: { pending:'待处理', in_progress:'进行中', completed:'已完成', cancelled:'已取消' },
  attendance: { normal:'badge-success', late:'badge-warning', early_leave:'badge-warning', absent:'badge-danger', leave:'badge-primary' },
  attendance_label: { normal:'正常', late:'迟到', early_leave:'早退', absent:'缺勤', leave:'请假' },
}
const badgeClass = computed(() => MAP[props.type]?.[props.value] || 'badge-gray')
const label = computed(() => MAP[`${props.type}_label`]?.[props.value] || props.value)
</script>
