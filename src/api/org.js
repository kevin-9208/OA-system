import { supabase } from '@/lib/supabase'

export const employeesApi = {
  async list({ search, department_id, status, page = 1, pageSize = 20 } = {}) {
    let q = supabase.from('employees')
      .select(`*, departments(name), positions(name), roles(name,display_name)`, { count: 'exact' })
      .order('created_at', { ascending: false })

    if (search) q = q.ilike('name', `%${search}%`)
    if (department_id) q = q.eq('department_id', department_id)
    if (status) q = q.eq('status', status)

    const from = (page - 1) * pageSize
    q = q.range(from, from + pageSize - 1)

    return q
  },

  async get(id) {
    return supabase.from('employees')
      .select(`*, departments(name), positions(name), roles(name,display_name), manager:manager_id(name)`)
      .eq('id', id).single()
  },

  async create(data) {
    return supabase.from('employees').insert(data).select().single()
  },

  async update(id, data) {
    return supabase.from('employees').update(data).eq('id', id).select().single()
  },

  async delete(id) {
    return supabase.from('employees').update({ status: 'resigned' }).eq('id', id)
  },

  async getSubordinates(managerId) {
    return supabase.from('employees')
      .select(`*, departments(name), positions(name)`)
      .eq('manager_id', managerId)
      .eq('status', 'active')
  }
}

export const departmentsApi = {
  async list() {
    return supabase.from('departments')
      .select(`*, manager:manager_id(name), parent:parent_id(name)`)
      .order('level').order('sort_order')
  },

  async create(data) {
    return supabase.from('departments').insert(data).select().single()
  },

  async update(id, data) {
    return supabase.from('departments').update(data).eq('id', id).select().single()
  },

  async delete(id) {
    return supabase.from('departments').delete().eq('id', id)
  },

  buildTree(departments) {
    const map = {}
    const roots = []
    departments.forEach(d => map[d.id] = { ...d, children: [] })
    departments.forEach(d => {
      if (d.parent_id && map[d.parent_id]) {
        map[d.parent_id].children.push(map[d.id])
      } else {
        roots.push(map[d.id])
      }
    })
    return roots
  }
}

export const positionsApi = {
  async list(departmentId) {
    let q = supabase.from('positions').select(`*, departments(name)`)
    if (departmentId) q = q.eq('department_id', departmentId)
    return q
  },

  async create(data) {
    return supabase.from('positions').insert(data).select().single()
  },

  async update(id, data) {
    return supabase.from('positions').update(data).eq('id', id).select().single()
  },

  async delete(id) {
    return supabase.from('positions').delete().eq('id', id)
  }
}
