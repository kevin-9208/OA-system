import dayjs from 'dayjs'
import relativeTime from 'dayjs/plugin/relativeTime'
import 'dayjs/locale/zh-cn'
dayjs.extend(relativeTime)
dayjs.locale('zh-cn')

export const fmt = {
  date: (d, pattern = 'YYYY-MM-DD') => d ? dayjs(d).format(pattern) : '—',
  datetime: (d) => d ? dayjs(d).format('YYYY-MM-DD HH:mm') : '—',
  time: (d) => d ? dayjs(d).format('HH:mm') : '—',
  fromNow: (d) => d ? dayjs(d).fromNow() : '—',
  fileSize: (bytes) => {
    if (!bytes) return '—'
    if (bytes < 1024) return bytes + ' B'
    if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(1) + ' KB'
    if (bytes < 1024 * 1024 * 1024) return (bytes / (1024 * 1024)).toFixed(1) + ' MB'
    return (bytes / (1024 * 1024 * 1024)).toFixed(1) + ' GB'
  },
}

export const LEAVE_TYPES = { annual:'年假', sick:'病假', personal:'事假', compensatory:'调休' }
export const TASK_STATUS = { pending:'待处理', in_progress:'进行中', completed:'已完成', cancelled:'已取消' }
export const TASK_PRIORITY = { low:'低', normal:'普通', high:'高', urgent:'紧急' }
export const APPROVAL_STATUS = { pending:'草稿', processing:'审批中', approved:'已通过', rejected:'已拒绝', cancelled:'已取消' }
export const ATTENDANCE_STATUS = { normal:'正常', late:'迟到', early_leave:'早退', absent:'缺勤', leave:'请假' }
export const GENDER = { male:'男', female:'女' }
export const EMPLOYMENT_TYPE = { full_time:'全职', part_time:'兼职', contract:'合同' }
