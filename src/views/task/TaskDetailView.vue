<template>
  <div class="max-w-3xl space-y-6">
    <div class="flex items-center gap-3">
      <button @click="$router.back()" class="text-slate-400 hover:text-slate-600"><ArrowLeft class="w-5 h-5" /></button>
      <h1 class="page-title">任务详情</h1>
    </div>

    <div v-if="loading" class="card p-10 text-center text-slate-400">加载中...</div>
    <template v-else-if="task">
      <div class="card p-6">
        <div class="flex items-start justify-between mb-4">
          <div class="flex-1">
            <div class="flex items-center gap-2 mb-2">
              <span :class="priorityClass(task.priority)">{{ priorityLabel(task.priority) }}</span>
              <span :class="statusClass(task.status)">{{ statusLabel(task.status) }}</span>
            </div>
            <h2 class="text-xl font-bold text-slate-900">{{ task.title }}</h2>
          </div>
          <div class="flex gap-2 ml-4">
            <select v-model="newStatus" @change="updateStatus" class="input-field py-1.5 text-sm w-32">
              <option value="pending">待处理</option>
              <option value="in_progress">进行中</option>
              <option value="completed">已完成</option>
              <option value="cancelled">已取消</option>
            </select>
          </div>
        </div>

        <p v-if="task.description" class="text-slate-600 text-sm leading-relaxed mb-4">{{ task.description }}</p>

        <div class="grid grid-cols-2 md:grid-cols-4 gap-4 py-4 border-t border-b border-slate-100">
          <div>
            <p class="text-xs text-slate-400 mb-1">负责人</p>
            <div v-if="task.assignee" class="flex items-center gap-1.5">
              <div class="w-6 h-6 rounded-full bg-blue-100 flex items-center justify-center text-xs text-blue-600">{{ task.assignee.name?.charAt(0) }}</div>
              <span class="text-sm font-medium">{{ task.assignee.name }}</span>
            </div>
            <span v-else class="text-sm text-slate-400">未分配</span>
          </div>
          <div>
            <p class="text-xs text-slate-400 mb-1">创建人</p>
            <span class="text-sm font-medium">{{ task.creator?.name }}</span>
          </div>
          <div>
            <p class="text-xs text-slate-400 mb-1">截止日期</p>
            <span :class="['text-sm font-medium', isOverdue ? 'text-red-500' : 'text-slate-800']">{{ task.due_date || '无' }}</span>
          </div>
          <div>
            <p class="text-xs text-slate-400 mb-1">部门</p>
            <span class="text-sm font-medium">{{ task.departments?.name || '—' }}</span>
          </div>
        </div>

        <div class="pt-4 text-xs text-slate-400">
          创建于 {{ fmtDate(task.created_at) }} · 最后更新 {{ fmtDate(task.updated_at) }}
        </div>
      </div>

      <!-- Comments -->
      <div class="card p-6">
        <h3 class="font-semibold text-slate-800 mb-4 flex items-center gap-2">
          <MessageSquare class="w-4 h-4" />
          评论 <span class="text-slate-400 font-normal text-sm">({{ comments.length }})</span>
        </h3>

        <div class="space-y-4 mb-6">
          <div v-if="comments.length === 0" class="text-slate-400 text-sm text-center py-4">暂无评论，来发表第一条评论吧</div>
          <div v-for="c in comments" :key="c.id" class="flex gap-3">
            <div class="w-8 h-8 rounded-full bg-blue-100 flex items-center justify-center text-xs font-medium text-blue-600 flex-shrink-0 overflow-hidden">
              <img v-if="c.author?.avatar_url" :src="c.author.avatar_url" class="w-full h-full object-cover" />
              <span v-else>{{ c.author?.name?.charAt(0) }}</span>
            </div>
            <div class="flex-1">
              <div class="flex items-baseline gap-2 mb-1">
                <span class="text-sm font-medium text-slate-800">{{ c.author?.name }}</span>
                <span class="text-xs text-slate-400">{{ fmtDate(c.created_at) }}</span>
              </div>
              <div class="bg-slate-50 rounded-xl px-4 py-2.5 text-sm text-slate-700">{{ c.content }}</div>
            </div>
          </div>
        </div>

        <!-- Comment input -->
        <div class="flex gap-3">
          <div class="w-8 h-8 rounded-full bg-blue-100 flex items-center justify-center text-xs font-medium text-blue-600 flex-shrink-0">
            {{ authStore.displayName.charAt(0) }}
          </div>
          <div class="flex-1">
            <textarea v-model="commentText" class="input-field" rows="2" placeholder="发表评论..." @keydown.ctrl.enter="addComment"></textarea>
            <div class="flex justify-between items-center mt-2">
              <span class="text-xs text-slate-400">Ctrl+Enter 提交</span>
              <button @click="addComment" :disabled="!commentText.trim() || submitting" class="btn-primary py-1.5 text-xs flex items-center gap-1">
                <Send class="w-3 h-3" />发送
              </button>
            </div>
          </div>
        </div>
      </div>
    </template>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { taskApi } from '@/api/index'
import dayjs from 'dayjs'
import { ArrowLeft, MessageSquare, Send } from '@lucide/vue'

const route = useRoute()
const authStore = useAuthStore()
const appStore = useAppStore()

const task = ref(null)
const comments = ref([])
const loading = ref(true)
const commentText = ref('')
const submitting = ref(false)
const newStatus = ref('')

const priorityLabel = p => ({ low:'低', normal:'普通', high:'高', urgent:'紧急' }[p] || p)
const priorityClass = p => ({ low:'badge-gray', normal:'badge-primary', high:'badge-warning', urgent:'badge-danger' }[p])
const statusLabel = s => ({ pending:'待处理', in_progress:'进行中', completed:'已完成', cancelled:'已取消' }[s] || s)
const statusClass = s => ({ pending:'badge-gray', in_progress:'badge-primary', completed:'badge-success', cancelled:'badge-danger' }[s])
const fmtDate = d => dayjs(d).format('MM-DD HH:mm')
const isOverdue = computed(() => task.value?.due_date && task.value?.status !== 'completed' && dayjs(task.value.due_date).isBefore(dayjs(), 'day'))

async function updateStatus() {
  if (!task.value || newStatus.value === task.value.status) return
  try {
    await taskApi.update(task.value.id, { status: newStatus.value })
    task.value.status = newStatus.value
    appStore.success('状态已更新')
  } catch (e) { appStore.error(e.message) }
}

async function addComment() {
  if (!commentText.value.trim() || !authStore.employee) return
  submitting.value = true
  try {
    const { data } = await taskApi.addComment({ task_id: task.value.id, author_id: authStore.employee.id, content: commentText.value.trim() })
    comments.value.push(data)
    commentText.value = ''
  } catch (e) { appStore.error(e.message) } finally { submitting.value = false }
}

onMounted(async () => {
  const [{ data: t }, { data: c }] = await Promise.all([
    taskApi.get(route.params.id),
    taskApi.getComments(route.params.id)
  ])
  task.value = t
  comments.value = c || []
  newStatus.value = t?.status || 'pending'
  loading.value = false
})
</script>
