import { supabase } from '@/lib/supabase'

// ---- LEAVE ----
export const leaveApi = {
  async apply(data) {
    return supabase.from('leave_requests').insert(data).select().single()
  },

  async myLeaves(employeeId, status) {
    let q = supabase.from('leave_requests').select('*').eq('employee_id', employeeId).order('created_at', { ascending: false })
    if (status) q = q.eq('status', status)
    return q
  },

  async pendingApprovals(type) {
    let q = supabase.from('leave_requests')
      .select(`*, employees(name, departments(name))`)
      .order('created_at', { ascending: false })
    if (type === 'dept') q = q.eq('status', 'pending')
    if (type === 'hr') q = q.eq('status', 'dept_approved')
    return q
  },

  async deptApprove(id, approverId, note, approved) {
    return supabase.from('leave_requests').update({
      status: approved ? 'dept_approved' : 'rejected',
      dept_approver_id: approverId,
      dept_approved_at: new Date().toISOString(),
      dept_note: note
    }).eq('id', id).select().single()
  },

  async hrApprove(id, approverId, note, approved) {
    return supabase.from('leave_requests').update({
      status: approved ? 'hr_approved' : 'rejected',
      hr_approver_id: approverId,
      hr_approved_at: new Date().toISOString(),
      hr_note: note
    }).eq('id', id).select().single()
  },

  async cancel(id) {
    return supabase.from('leave_requests').update({ status: 'cancelled' }).eq('id', id)
  }
}

// ---- APPROVAL ----
export const approvalApi = {
  async create(data) {
    return supabase.from('approval_records').insert(data).select().single()
  },

  async myApprovals(employeeId) {
    return supabase.from('approval_records')
      .select('*').eq('applicant_id', employeeId)
      .order('created_at', { ascending: false })
  },

  async pendingForApprover(employeeId) {
    return supabase.from('approval_records')
      .select(`*, employees:applicant_id(name, avatar_url, departments(name))`)
      .eq('status', 'processing')
      .order('created_at', { ascending: false })
  },

  async approve(id, step, approverId, note, approved) {
    const { data: record } = await supabase.from('approval_records').select().eq('id', id).single()
    const approvals = [...(record.approvals || []), {
      step,
      approver_id: approverId,
      status: approved ? 'approved' : 'rejected',
      note,
      time: new Date().toISOString()
    }]
    const isLastStep = step >= record.total_steps
    const status = !approved ? 'rejected' : isLastStep ? 'approved' : 'processing'
    return supabase.from('approval_records').update({
      approvals,
      current_step: approved ? step + 1 : step,
      status
    }).eq('id', id).select().single()
  },

  async getFlows() {
    return supabase.from('approval_flows').select('*').eq('is_active', true)
  },

  async createFlow(data) {
    return supabase.from('approval_flows').insert(data).select().single()
  }
}

// ---- ANNOUNCEMENTS ----
export const announcementApi = {
  async list({ published = true, search, type, page = 1, pageSize = 10 } = {}) {
    let q = supabase.from('announcements')
      .select(`*, employees:author_id(name, avatar_url)`, { count: 'exact' })
      .order('is_pinned', { ascending: false })
      .order('published_at', { ascending: false })

    if (published) q = q.eq('is_published', true)
    if (search) q = q.ilike('title', `%${search}%`)
    if (type) q = q.eq('type', type)

    const from = (page - 1) * pageSize
    q = q.range(from, from + pageSize - 1)
    return q
  },

  async get(id) {
    // Increment view_count
    await supabase.rpc('increment_view_count', { announcement_id: id }).catch(() => {})
    return supabase.from('announcements')
      .select(`*, employees:author_id(name, avatar_url)`)
      .eq('id', id).single()
  },

  async create(data) {
    return supabase.from('announcements').insert(data).select().single()
  },

  async update(id, data) {
    return supabase.from('announcements').update(data).eq('id', id).select().single()
  },

  async delete(id) {
    return supabase.from('announcements').delete().eq('id', id)
  }
}

// ---- TASKS ----
export const taskApi = {
  async list({ status, assigneeId, creatorId, search } = {}) {
    let q = supabase.from('tasks')
      .select(`*, creator:creator_id(name,avatar_url), assignee:assignee_id(name,avatar_url)`)
      .order('created_at', { ascending: false })

    if (status) q = q.eq('status', status)
    if (assigneeId) q = q.eq('assignee_id', assigneeId)
    if (creatorId) q = q.eq('creator_id', creatorId)
    if (search) q = q.ilike('title', `%${search}%`)
    return q
  },

  async get(id) {
    return supabase.from('tasks')
      .select(`*, creator:creator_id(name,avatar_url), assignee:assignee_id(name,avatar_url), departments(name)`)
      .eq('id', id).single()
  },

  async create(data) {
    return supabase.from('tasks').insert(data).select().single()
  },

  async update(id, data) {
    return supabase.from('tasks').update(data).eq('id', id).select().single()
  },

  async delete(id) {
    return supabase.from('tasks').delete().eq('id', id)
  },

  async getComments(taskId) {
    return supabase.from('task_comments')
      .select(`*, author:author_id(name,avatar_url)`)
      .eq('task_id', taskId).order('created_at')
  },

  async addComment(data) {
    return supabase.from('task_comments').insert(data).select(`*, author:author_id(name,avatar_url)`).single()
  }
}

// ---- REPORTS ----
export const reportApi = {
  async getDailyReport(employeeId, date) {
    return supabase.from('daily_reports')
      .select().eq('employee_id', employeeId).eq('report_date', date).single()
  },

  async submitDaily(data) {
    return supabase.from('daily_reports')
      .upsert(data, { onConflict: 'employee_id,report_date' })
      .select().single()
  },

  async listDaily({ employeeId, startDate, endDate, page = 1, pageSize = 10 } = {}) {
    let q = supabase.from('daily_reports')
      .select(`*, employees(name, avatar_url, departments(name))`, { count: 'exact' })
      .order('report_date', { ascending: false })

    if (employeeId) q = q.eq('employee_id', employeeId)
    if (startDate) q = q.gte('report_date', startDate)
    if (endDate) q = q.lte('report_date', endDate)

    const from = (page - 1) * pageSize
    q = q.range(from, from + pageSize - 1)
    return q
  },

  async submitWeekly(data) {
    return supabase.from('weekly_reports')
      .upsert(data, { onConflict: 'employee_id,year,week' })
      .select().single()
  },

  async listWeekly({ employeeId, page = 1, pageSize = 10 } = {}) {
    let q = supabase.from('weekly_reports')
      .select(`*, employees(name, avatar_url, departments(name))`, { count: 'exact' })
      .order('year', { ascending: false }).order('week', { ascending: false })

    if (employeeId) q = q.eq('employee_id', employeeId)
    const from = (page - 1) * pageSize
    q = q.range(from, from + pageSize - 1)
    return q
  }
}

// ---- FILES ----
export const fileApi = {
  async upload(file, category, description, employeeId, deptId) {
    const ext = file.name.split('.').pop()
    const fileName = `${Date.now()}_${Math.random().toString(36).slice(2)}.${ext}`
    const path = `${category}/${fileName}`

    const { error: uploadError } = await supabase.storage.from('oa-files').upload(path, file)
    if (uploadError) throw uploadError

    const { data: { publicUrl } } = supabase.storage.from('oa-files').getPublicUrl(path)

    return supabase.from('files').insert({
      name: file.name.replace(`.${ext}`, ''),
      original_name: file.name,
      file_path: path,
      file_url: publicUrl,
      file_size: file.size,
      mime_type: file.type,
      category,
      description,
      uploader_id: employeeId,
      department_id: deptId
    }).select().single()
  },

  async list({ category, search, page = 1, pageSize = 20 } = {}) {
    let q = supabase.from('files')
      .select(`*, uploader:uploader_id(name), departments(name)`, { count: 'exact' })
      .order('created_at', { ascending: false })

    if (category && category !== 'all') q = q.eq('category', category)
    if (search) q = q.ilike('name', `%${search}%`)

    const from = (page - 1) * pageSize
    q = q.range(from, from + pageSize - 1)
    return q
  },

  async delete(id, filePath) {
    await supabase.storage.from('oa-files').remove([filePath])
    return supabase.from('files').delete().eq('id', id)
  },

  getDownloadUrl(path) {
    return supabase.storage.from('oa-files').createSignedUrl(path, 3600)
  }
}
