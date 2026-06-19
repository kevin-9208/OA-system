<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">管理公告</h1>
      <button @click="openModal()" class="btn-primary flex items-center gap-2"><Plus class="w-4 h-4" />发布公告</button>
    </div>

    <div class="card">
      <div class="table-wrapper border-0 rounded-none">
        <table>
          <thead><tr><th>标题</th><th>类型</th><th>作者</th><th>状态</th><th>置顶</th><th>浏览</th><th>发布时间</th><th>操作</th></tr></thead>
          <tbody>
            <tr v-if="loading"><td colspan="8" class="text-center py-8 text-slate-400">加载中...</td></tr>
            <tr v-else-if="announcements.length === 0"><td colspan="8" class="text-center py-8 text-slate-400">暂无公告</td></tr>
            <tr v-for="a in announcements" :key="a.id">
              <td class="font-medium max-w-64 truncate">{{ a.title }}</td>
              <td><span :class="typeBadge(a.type)">{{ typeLabel(a.type) }}</span></td>
              <td class="text-slate-500 text-sm">{{ a.employees?.name }}</td>
              <td><span :class="a.is_published ? 'badge-success' : 'badge-gray'">{{ a.is_published ? '已发布' : '草稿' }}</span></td>
              <td><span v-if="a.is_pinned" class="badge-danger">置顶</span><span v-else class="text-slate-300">—</span></td>
              <td class="text-slate-500">{{ a.view_count }}</td>
              <td class="text-xs text-slate-400">{{ a.published_at ? fmtDate(a.published_at) : '—' }}</td>
              <td>
                <div class="flex items-center gap-2">
                  <button @click="openModal(a)" class="text-blue-500 hover:text-blue-700 text-xs font-medium">编辑</button>
                  <button @click="togglePublish(a)" :class="a.is_published ? 'text-amber-500 hover:text-amber-700' : 'text-emerald-500 hover:text-emerald-700'" class="text-xs font-medium">
                    {{ a.is_published ? '撤回' : '发布' }}
                  </button>
                  <button @click="deleteAnn(a)" class="text-red-400 hover:text-red-600 text-xs font-medium">删除</button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- Modal -->
    <Modal v-model="showModal" :title="editing ? '编辑公告' : '发布公告'" size="lg">
      <form @submit.prevent="save" class="space-y-4">
        <div>
          <label class="label">公告标题 *</label>
          <input v-model="form.title" class="input-field" placeholder="请输入公告标题" required />
        </div>
        <div class="grid grid-cols-3 gap-4">
          <div>
            <label class="label">公告类型</label>
            <select v-model="form.type" class="input-field">
              <option value="general">通知</option>
              <option value="urgent">紧急</option>
              <option value="policy">政策</option>
              <option value="activity">活动</option>
            </select>
          </div>
          <div class="flex items-end gap-4 col-span-2">
            <label class="flex items-center gap-2 cursor-pointer">
              <input type="checkbox" v-model="form.is_pinned" class="rounded" />
              <span class="text-sm text-slate-700">置顶显示</span>
            </label>
            <label class="flex items-center gap-2 cursor-pointer">
              <input type="checkbox" v-model="form.is_published" class="rounded" />
              <span class="text-sm text-slate-700">立即发布</span>
            </label>
          </div>
        </div>
        <div>
          <label class="label">公告内容 *</label>
          <textarea v-model="form.content" class="input-field" rows="10" placeholder="请输入公告内容..." required></textarea>
        </div>
        <div>
          <label class="label">过期时间（可选）</label>
          <input v-model="form.expires_at" type="datetime-local" class="input-field" />
        </div>
        <div class="flex justify-end gap-3 pt-2">
          <button type="button" @click="showModal = false" class="btn-secondary">取消</button>
          <button type="submit" :disabled="saving" class="btn-primary flex items-center gap-2">
            <Loader2 v-if="saving" class="w-4 h-4 animate-spin" />{{ editing ? '保存修改' : '发布公告' }}
          </button>
        </div>
      </form>
    </Modal>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useAppStore } from '@/stores/app'
import { announcementApi } from '@/api/index'
import dayjs from 'dayjs'
import { Plus, Loader2 } from '@lucide/vue'
import Modal from '@/components/common/Modal.vue'

const authStore = useAuthStore()
const appStore = useAppStore()
const announcements = ref([])
const loading = ref(false)
const showModal = ref(false)
const editing = ref(null)
const saving = ref(false)
const form = reactive({ title:'', type:'general', content:'', is_pinned:false, is_published:false, expires_at:'' })

const typeLabel = t => ({ general:'通知', urgent:'紧急', policy:'政策', activity:'活动' }[t] || t)
const typeBadge = t => ({ general:'badge-primary', urgent:'badge-danger', policy:'badge-warning', activity:'badge-success' }[t] || 'badge-gray')
const fmtDate = d => dayjs(d).format('MM-DD HH:mm')

async function load() {
  loading.value = true
  const { data } = await announcementApi.list({ published: false, pageSize: 50 })
  announcements.value = data || []
  loading.value = false
}

function openModal(a = null) {
  editing.value = a
  Object.assign(form, a
    ? { title:a.title, type:a.type, content:a.content, is_pinned:a.is_pinned, is_published:a.is_published, expires_at:a.expires_at||'' }
    : { title:'', type:'general', content:'', is_pinned:false, is_published:false, expires_at:'' })
  showModal.value = true
}

async function save() {
  saving.value = true
  try {
    const payload = {
      ...form,
      expires_at: form.expires_at || null,
      author_id: authStore.employee?.id,
      published_at: form.is_published ? new Date().toISOString() : null,
    }
    if (editing.value) { await announcementApi.update(editing.value.id, payload); appStore.success('公告已更新') }
    else { await announcementApi.create(payload); appStore.success('公告已发布') }
    showModal.value = false; await load()
  } catch (e) { appStore.error(e.message) } finally { saving.value = false }
}

async function togglePublish(a) {
  const updates = { is_published: !a.is_published, published_at: !a.is_published ? new Date().toISOString() : null }
  await announcementApi.update(a.id, updates)
  appStore.success(updates.is_published ? '已发布' : '已撤回')
  await load()
}

async function deleteAnn(a) {
  if (!confirm(`确认删除公告「${a.title}」？`)) return
  await announcementApi.delete(a.id)
  appStore.success('删除成功')
  await load()
}

onMounted(load)
</script>
