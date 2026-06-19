<template>
  <div class="max-w-3xl space-y-6">
    <div class="flex items-center gap-3">
      <button @click="$router.back()" class="text-slate-400 hover:text-slate-600"><ArrowLeft class="w-5 h-5" /></button>
      <h1 class="page-title">公告详情</h1>
    </div>
    <div v-if="loading" class="card p-10 text-center text-slate-400">加载中...</div>
    <div v-else-if="announcement" class="card p-8">
      <div class="mb-6">
        <div class="flex items-center gap-2 mb-3">
          <span :class="typeBadge(announcement.type)">{{ typeLabel(announcement.type) }}</span>
          <span v-if="announcement.is_pinned" class="badge-danger flex items-center gap-1"><Pin class="w-3 h-3" />置顶</span>
        </div>
        <h2 class="text-2xl font-bold text-slate-900 mb-3">{{ announcement.title }}</h2>
        <div class="flex items-center gap-3 text-sm text-slate-400">
          <div class="flex items-center gap-1.5">
            <div class="w-6 h-6 rounded-full bg-blue-100 flex items-center justify-center text-xs font-medium text-blue-600">
              {{ announcement.employees?.name?.charAt(0) }}
            </div>
            <span>{{ announcement.employees?.name }}</span>
          </div>
          <span>·</span>
          <span>{{ fmtDate(announcement.published_at) }}</span>
          <span>·</span>
          <span>{{ announcement.view_count }} 次浏览</span>
        </div>
      </div>
      <div class="border-t border-slate-100 pt-6">
        <div class="prose prose-slate max-w-none text-slate-700 leading-relaxed whitespace-pre-wrap text-sm">{{ announcement.content }}</div>
      </div>
    </div>
    <div v-else class="card p-10 text-center text-slate-400">公告不存在</div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import { announcementApi } from '@/api/index'
import dayjs from 'dayjs'
import { ArrowLeft, Pin } from '@lucide/vue'

const route = useRoute()
const announcement = ref(null)
const loading = ref(true)

const typeLabel = t => ({ general:'通知', urgent:'紧急', policy:'政策', activity:'活动' }[t] || t)
const typeBadge = t => ({ general:'badge-primary', urgent:'badge-danger', policy:'badge-warning', activity:'badge-success' }[t] || 'badge-gray')
const fmtDate = d => dayjs(d).format('YYYY年MM月DD日 HH:mm')

onMounted(async () => {
  const { data } = await announcementApi.get(route.params.id)
  announcement.value = data
  loading.value = false
})
</script>
