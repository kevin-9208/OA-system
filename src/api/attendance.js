import { supabase } from '@/lib/supabase'
import dayjs from 'dayjs'

// Work schedule: 09:00 - 18:00
const WORK_START = '09:00'
const WORK_END = '18:00'

export const attendanceApi = {
  async clockIn(employeeId, location = null) {
    const now = new Date()
    const workDate = dayjs(now).format('YYYY-MM-DD')
    const workStart = dayjs(`${workDate} ${WORK_START}`)
    const lateMinutes = Math.max(0, dayjs(now).diff(workStart, 'minute'))

    const record = {
      employee_id: employeeId,
      work_date: workDate,
      clock_in: now.toISOString(),
      clock_in_location: location,
      late_minutes: lateMinutes,
      status: lateMinutes > 0 ? 'late' : 'normal'
    }

    return supabase.from('attendance_records')
      .upsert(record, { onConflict: 'employee_id,work_date' })
      .select().single()
  },

  async clockOut(employeeId) {
    const now = new Date()
    const workDate = dayjs(now).format('YYYY-MM-DD')
    const workEnd = dayjs(`${workDate} ${WORK_END}`)
    const earlyMinutes = Math.max(0, workEnd.diff(dayjs(now), 'minute'))

    // Get existing record for work hours
    const { data: existing } = await supabase.from('attendance_records')
      .select().eq('employee_id', employeeId).eq('work_date', workDate).single()

    const clockIn = existing?.clock_in ? dayjs(existing.clock_in) : dayjs()
    const workHours = dayjs(now).diff(clockIn, 'minute') / 60

    const updates = {
      clock_out: now.toISOString(),
      early_leave_minutes: earlyMinutes,
      work_hours: workHours.toFixed(2),
    }

    if (earlyMinutes > 0 && existing?.status === 'normal') {
      updates.status = 'early_leave'
    } else if (earlyMinutes > 0 && existing?.status === 'late') {
      updates.status = 'late' // both late and early
    }

    return supabase.from('attendance_records')
      .update(updates)
      .eq('employee_id', employeeId)
      .eq('work_date', workDate)
      .select().single()
  },

  async getTodayRecord(employeeId) {
    const today = dayjs().format('YYYY-MM-DD')
    return supabase.from('attendance_records')
      .select().eq('employee_id', employeeId).eq('work_date', today).single()
  },

  async getMonthRecords(employeeId, year, month) {
    const start = dayjs(`${year}-${String(month).padStart(2,'0')}-01`).format('YYYY-MM-DD')
    const end = dayjs(start).endOf('month').format('YYYY-MM-DD')
    return supabase.from('attendance_records')
      .select().eq('employee_id', employeeId)
      .gte('work_date', start).lte('work_date', end)
      .order('work_date')
  },

  async getStats(employeeId, year, month) {
    const { data } = await this.getMonthRecords(employeeId, year, month)
    if (!data) return {}
    return {
      total: data.length,
      normal: data.filter(r => r.status === 'normal').length,
      late: data.filter(r => r.status === 'late').length,
      early_leave: data.filter(r => r.status === 'early_leave').length,
      absent: data.filter(r => r.status === 'absent').length,
      leave: data.filter(r => r.status === 'leave').length,
      avg_work_hours: data.reduce((s, r) => s + (Number(r.work_hours) || 0), 0) / (data.length || 1)
    }
  },

  async getDeptStats(deptId, year, month) {
    const start = dayjs(`${year}-${String(month).padStart(2,'0')}-01`).format('YYYY-MM-DD')
    const end = dayjs(start).endOf('month').format('YYYY-MM-DD')
    return supabase.from('attendance_records')
      .select(`*, employees(name, department_id)`)
      .gte('work_date', start).lte('work_date', end)
  }
}
