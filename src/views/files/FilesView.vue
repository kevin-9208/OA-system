<template>
  <div class="space-y-6">
    <div class="page-header">
      <h1 class="page-title">文件中心</h1>
      <button @click="showUpload = true" class="btn-primary flex items-center gap-2">
        <Upload class="w-4 h-4" />上传文件
      </button>
    </div>

    <!-- Category tabs & search -->
    <div class="flex items-center justify-between gap-4 flex-wrap">
      <div class="flex gap-1 flex-wrap">
        <button v-for="c in categories" :key="c.key" @click="filterCategory = c.key; load()"
          :class="['px-3 py-1.5 rounded-lg text-sm font-medium transition-colors flex items-center gap-1.5',
            filterCategory === c.key ? 'bg-blue-600 text-white' : 'bg-white border border-slate-200 text-slate-600 hover:bg-slate-50']">
          <component :is="c.icon" class="w-3.5 h-3.5" />
          {{ c.label }}
        </button>
      </div>
      <div class="relative">
        <Search class="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-400" />
        <input v-model="search" @input="debounceLoad" placeholder="搜索文件名..." class="input-field pl-9 w-52" />
      </div>
    </div>

    <!-- Files grid/list -->
    <div class="card">
      <div class="flex items-center justify-between px-4 py-3 border-b border-slate-100">
        <span class="text-sm text-slate-500">共 {{ total }} 个文件</span>
        <div class="flex gap-1 bg-slate-100 p-0.5 rounded-lg">
          <button @click="viewMode='grid'" :class="['p-1.5 rounded transition-colors', viewMode==='grid' ? 'bg-white shadow-sm' : 'text-slate-400']"><LayoutGrid class="w-4 h-4" /></button>
          <button @click="viewMode='list'" :class="['p-1.5 rounded transition-colors', viewMode==='list' ? 'bg-white shadow-sm' : 'text-slate-400']"><List class="w-4 h-4" /></button>
        </div>
      </div>

      <!-- Grid view -->
      <div v-if="viewMode === 'grid'" class="p-4 grid grid-cols-2 md:grid-cols-4 lg:grid-cols-6 gap-3">
        <div v-if="loading" class="col-span-full text-center py-10 text-slate-400">加载中...</div>
        <div v-else-if="files.length === 0" class="col-span-full text-center py-10 text-slate-400">暂无文件</div>
        <div v-for="f in files" :key="f.id"
          class="group relative flex flex-col items-center p-3 rounded-xl border border-slate-100 hover:border-blue-200 hover:bg-blue-50/30 transition-all cursor-pointer"
          @click="previewFile(f)">
          <div :class="['w-12 h-12 rounded-xl flex items-center justify-center mb-2', fileIconBg(f.mime_type)]">
            <component :is="fileIcon(f.mime_type)" :class="['w-6 h-6', fileIconColor(f.mime_type)]" />
          </div>
          <p class="text-xs font-medium text-slate-700 text-center line-clamp-2 mb-1">{{ f.original_name }}</p>
          <p class="text-xs text-slate-400">{{ formatSize(f.file_size) }}</p>
          <!-- Hover actions -->
          <div class="absolute top-1 right-1 hidden group-hover:flex gap-1">
            <button @click.stop="downloadFile(f)" class="w-6 h-6 bg-white rounded-lg shadow flex items-center justify-center text-slate-500 hover:text-blue-600"><Download class="w-3 h-3" /></button>
            <button v-if="canDelete(f)" @click.stop="deleteFile(f)" class="w-6 h-6 bg-white rounded-lg shadow flex items-center justify-center text-slate-500 hover:text-red-500"><Trash2 class="w-3 h-3" /></button>
          </div>
        </div>
      </div>

      <!-- List view -->
      <div v-else class="table-wrapper border-0 rounded-none">
        <table>
          <thead><tr><th>文件名</th><th>分类</th><th>大小</th><th>上传者</th><th>上传时间</th><th>下载</th><th>操作</th></tr></thead>
          <tbody>
            <tr v-if="loading"><td colspan="7" class="text-center py-10 text-slate-400">加载中...</td></tr>
            <tr v-else-if="files.length === 0"><td colspan="7" class="text-center py-10 text-slate-400">暂无文件</td></tr>
            <tr v-for="f in files" :key="f.id">
              <td>
                <div class="flex items-center gap-2">
                  <div :class="['w-8 h-8 rounded-lg flex items-center justify-center flex-shrink-0', fileIconBg(f.mime_type)]">
                    <component :is="fileIcon(f.mime_type)" :class="['w-4 h-4', fileIconColor(f.mime_type)]" />
                  </div>
                  <div>
                    <p class="font-medium text-sm text-slate-800">{{ f.original_name }}</p>
                    <p v-if="f.description" class="text-xs text-slate-400">{{ f.description }}</p>
                  </div>
                </div>
              </td>
              <td><span class="badge-primary">{{ categoryLabel(f.category) }}</span></td>
              <td class="text-slate-500 text-sm">{{ formatSize(f.file_size) }}</td>
              <td class="text-sm">{{ f.uploader?.name }}</td>
              <td class="text-xs text-slate-400">{{ fmtDate(f.created_at) }}</td>
              <td class="text-sm text-slate-500">{{ f.download_count }}</td>
              <td>
                <div class="flex items-center gap-2">
                  <button @click="downloadFile(f)" class="text-blue-500 hover:text-blue-700 text-xs font-medium flex items-center gap-1"><Download class="w-3 h-3" />下载</button>
                  <button v-if="canDelete(f)" @click="deleteFile(f)" class="text-red-400 hover:text-red-600 text-xs font-medium">删除</button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
      <Pagination :page="page" :total="total" :page-size="pageSize" @change="p => { page = p; load() }" />
    </div>

    <!-- Upload Modal -->
    <Modal v-model="showUpload" title="上传文件" size="md">
      <form @submit.prevent="handleUpload" class="space-y-4">
        <div>
          <label class="label">选择文件 *</label>
          <div class="border-2 border-dashed border-slate-200 rounded-xl p-6 text-center hover:border-blue-300 transition-colors cursor-pointer" @click="fileInput?.click()">
            <input ref="fileInput" type="file" class="hidden" @change="onFileChange" />
            <Upload class="w-8 h-8 text-slate-300 mx-auto mb-2" />
            <p v-if="!uploadForm.file" class="text-sm text-slate-400">点击选择文件或拖拽至此</p>
            <p v-else class="text-sm text-blue-600 font-medium">{{ uploadForm.file.name }}</p>
            <p class="text-xs text-slate-300 mt-1">最大 50MB</p>
          </div>
        </div>
        <div>
          <label class="label">文件分类</label>
          <select v-model="uploadForm.category" class="input-field">
            <option v-for="c in categories.filter(x=>x.key!=='all')" :key="c.key" :value="c.key">{{ c.label }}</option>
          </select>
        </div>
        <div>
          <label class="label">描述</label>
          <input v-model="uploadForm.description" class="input-field" placeholder="文件描述（可选）" />
        </div>
        <div class="flex justify-end gap-3 pt-2">
          <button type="button" @click="showUpload = false" class="btn-secondary">取消</button>
          <button type="submit" :disabled="uploading || !uploadForm.file" class="btn-primary flex items-center gap-2">
            <Loader2 v-if="uploading" class="w-4 h-4 animate-spin" />上传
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
import { fileApi } from '@/api/index'
import dayjs from 'dayjs'
import { Upload, Search, LayoutGrid, List, Download, Trash2, Loader2, FileText, FileImage, FileSpreadsheet, File, FolderOpen, FileCode, BookOpen } from '@lucide/vue'
import Modal from '@/components/common/Modal.vue'
import Pagination from '@/components/common/Pagination.vue'

const authStore = useAuthStore()
const appStore = useAppStore()

const files = ref([])
const loading = ref(false)
const showUpload = ref(false)
const uploading = ref(false)
const viewMode = ref('grid')
const filterCategory = ref('all')
const search = ref('')
const page = ref(1)
const total = ref(0)
const pageSize = 24
const fileInput = ref(null)

const uploadForm = reactive({ file: null, category: 'general', description: '' })

const categories = [
  { key:'all', label:'全部', icon: FolderOpen },
  { key:'general', label:'通用', icon: File },
  { key:'contract', label:'合同', icon: FileText },
  { key:'report', label:'报告', icon: BookOpen },
  { key:'policy', label:'制度', icon: FileText },
  { key:'other', label:'其他', icon: File },
]

const categoryLabel = k => categories.find(c=>c.key===k)?.label || k
const fmtDate = d => dayjs(d).format('MM-DD HH:mm')
const formatSize = s => {
  if (!s) return '—'
  if (s < 1024) return s + ' B'
  if (s < 1024*1024) return (s/1024).toFixed(1) + ' KB'
  return (s/(1024*1024)).toFixed(1) + ' MB'
}

const fileIcon = mime => {
  if (!mime) return File
  if (mime.startsWith('image/')) return FileImage
  if (mime.includes('spreadsheet') || mime.includes('excel') || mime.includes('csv')) return FileSpreadsheet
  if (mime.includes('pdf') || mime.includes('word') || mime.includes('document')) return FileText
  if (mime.includes('javascript') || mime.includes('json') || mime.includes('html')) return FileCode
  return File
}
const fileIconBg = mime => {
  if (!mime) return 'bg-slate-100'
  if (mime.startsWith('image/')) return 'bg-pink-50'
  if (mime.includes('pdf')) return 'bg-red-50'
  if (mime.includes('spreadsheet') || mime.includes('excel')) return 'bg-emerald-50'
  if (mime.includes('word') || mime.includes('document')) return 'bg-blue-50'
  return 'bg-slate-100'
}
const fileIconColor = mime => {
  if (!mime) return 'text-slate-400'
  if (mime.startsWith('image/')) return 'text-pink-500'
  if (mime.includes('pdf')) return 'text-red-500'
  if (mime.includes('spreadsheet') || mime.includes('excel')) return 'text-emerald-500'
  if (mime.includes('word') || mime.includes('document')) return 'text-blue-500'
  return 'text-slate-400'
}

const canDelete = f => f.uploader_id === authStore.employee?.id || authStore.isHR

let searchTimer = null
function debounceLoad() { clearTimeout(searchTimer); searchTimer = setTimeout(load, 400) }

async function load() {
  loading.value = true
  const { data, count } = await fileApi.list({ category: filterCategory.value, search: search.value || undefined, page: page.value, pageSize })
  files.value = data || []
  total.value = count || 0
  loading.value = false
}

function onFileChange(e) { uploadForm.file = e.target.files[0] }

async function handleUpload() {
  if (!uploadForm.file || !authStore.employee) return
  uploading.value = true
  try {
    await fileApi.upload(uploadForm.file, uploadForm.category, uploadForm.description, authStore.employee.id, authStore.employee.department_id)
    appStore.success('文件上传成功')
    showUpload.value = false
    uploadForm.file = null
    uploadForm.description = ''
    await load()
  } catch (e) { appStore.error('上传失败：' + e.message) } finally { uploading.value = false }
}

async function downloadFile(f) {
  try {
    const { data, error } = await fileApi.getDownloadUrl(f.file_path)
    if (error) throw error
    window.open(data.signedUrl, '_blank')
  } catch (e) { appStore.error('下载失败：' + e.message) }
}

function previewFile(f) {
  if (f.mime_type?.startsWith('image/') || f.mime_type?.includes('pdf')) {
    window.open(f.file_url, '_blank')
  } else {
    downloadFile(f)
  }
}

async function deleteFile(f) {
  if (!confirm(`确认删除文件「${f.original_name}」？`)) return
  try {
    await fileApi.delete(f.id, f.file_path)
    appStore.success('删除成功')
    await load()
  } catch (e) { appStore.error(e.message) }
}

onMounted(load)
</script>
