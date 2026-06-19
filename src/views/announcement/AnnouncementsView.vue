<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">公告通知</h1>
      <router-link v-if="authStore.isHR" to="/announcements/manage" class="btn-primary flex items-center gap-2">
        <Settings class="w-4 h-4" />管理公告
      </router-link>
    </div>

    <!-- Filters -->
    <div class="flex items-center gap-3 flex-wrap">
      <div class="relative">
        <Search class="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-400" />
        <input v-model="search" @input="debounceLoad" placeholder="搜索公告..." class="input-field pl-9 w-52" />
      </div>
      <div class="flex gap-1">
        <button v-for="t in typeFilters" :key="t.key" @click="filterType = t.key; load()"
          :class="['px-3 py-1.5 rounded-lg text-sm font-medium transition-colors', filterType===t.key ? 'bg-blue-600 text-white' : 'bg-white border border-slate-200 text-slate-600 hover:bg-slate-50']">
          {{ t.label }}
        </button>
      </div>
    </div>

    <!-- Pinned announcements -->
    <div v-if="pinned.length" class="space-y-2">
      <p class="text-xs font-semibold text-slate-400 uppercase tracking-wide">置顶公告</p>
      <router-link v-for="a in pinned" :key="a.id" :to="'/announcements/' + a.id"
        class="card p-4 flex items-start gap-3 hover:shadow-md transition-shadow">
        <div class="w-9 h-9 rounded-xl bg-red-50 flex items-center justify-center flex-shrink-0">
          <Pin class="w-4 h-4 text-red-500" />
        </div>
        <div class="flex-1 min-w-0">
          <div class="flex items-center gap-2 mb-0.5">
            <span :class="typeBadge(a.type)">{{ typeLabel(a.type) }}</span>
            <p class="font-semibold text-slate-900 truncate">{{ a.title }}</p>
          </div>
          <p class="text-xs text-slate-400">{{ a.employees?.name }} · {{ fmtDate(a.published_at) }} · {{ a.view_count }}次浏览</p>
        </div>
        <ChevronRight class="w-4 h-4 text-slate-300 flex-shrink-0 mt-1" />
      </router-link>
    </div>

    <!-- Regular announcements -->
    <div class="card divide-y divide-slate-100">
      <div v-if="loading" class="p-10 text-center text-slate-400">加载中...</div>
      <div v-else-if="regular.length === 0" class="p-10 text-center text-slate-400">暂无公告</div>
      <router-link v-for="a in regular" :key="a.id" :to="'/announcements/' + a.id"
        class="flex items-start gap-4 p-4 hover:bg-slate-50 transition-colors">
        <div :class="['w-9 h-9 rounded-xl flex items-center justify-center flex-shrink-0', typeIconBg(a.type)]">
          <Megaphone :class="['w-4 h-4', typeIconColor(a.type)]" />
        </div>
        <div class="flex-1 min-w-0">
          <div class="flex items-center gap-2 mb-0.5">
            <span :class="typeBadge(a.type)">{{ typeLabel(a.type) }}</span>
            <p class="font-medium text-slate-800 truncate">{{ a.title }}</p>
          </div>
          <p class="text-xs text-slate-400">{{ a.employees?.name }} · {{ fmtDate(a.published_at) }} · {{ a.view_count }}次浏览</p>
        </div>
        <ChevronRight class="w-4 h-4 text-slate-300 flex-shrink-0 mt-1" />
      </router-link>
    </div>

    <Pagination :page="page" :total="total" :page-size="pageSize" @change="changePage" />
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { announcementApi } from '@/api/index'
import dayjs from 'dayjs'
import { Settings, Search, Pin, Megaphone, ChevronRight } from '@lucide/vue'
import Pagination from '@/components/common/Pagination.vue'

const authStore = useAuthStore()
const announcements = ref([])
const loading = ref(false)
const search = ref('')
const filterType = ref('all')
const page = ref(1)
const total = ref(0)
const pageSize = 10

const typeFilters = [
  { key:'all', label:'全部' }, { key:'general', label:'通知' },
  { key:'urgent', label:'紧急' }, { key:'policy', label:'政策' }, { key:'activity', label:'活动' }
]

const pinned = computed(() => announcements.value.filter(a => a.is_pinned))
const regular = computed(() => announcements.value.filter(a => !a.is_pinned))
const typeLabel = t => ({ general:'通知', urgent:'紧急', policy:'政策', activity:'活动' }[t] || t)
const fmtDate = d => dayjs(d).format('MM-DD')
const typeBadge = t => ({ general:'badge-primary', urgent:'badge-danger', policy:'badge-warning', activity:'badge-success' }[t] || 'badge-gray')
const typeIconBg = t => ({ general:'bg-blue-50', urgent:'bg-red-50', policy:'bg-amber-50', activity:'bg-emerald-50' }[t] || 'bg-slate-50')
const typeIconColor = t => ({ general:'text-blue-500', urgent:'text-red-500', policy:'text-amber-500', activity:'text-emerald-500' }[t] || 'text-slate-400')

let debTimer = null
function debounceLoad() { clearTimeout(debTimer); debTimer = setTimeout(load, 400) }

async function load() {
  loading.value = true
  const { data, count } = await announcementApi.list({
    published: true,
    search: search.value || undefined,
    type: filterType.value === 'all' ? undefined : filterType.value,
    page: page.value, pageSize
  })
  announcements.value = data || []
  total.value = count || 0
  loading.value = false
}

function changePage(p) { page.value = p; load() }
onMounted(load)
</script>
