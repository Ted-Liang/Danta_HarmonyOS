export interface CalendarEvent {
  uid: string
  title: string
  location: string
  description: string
  start: number
  end: number
}

export enum CalendarAction {
  Save,
  Share,
  Sync
}

export interface CalendarPlan {
  key: string
  name: string
  title: string
  events: CalendarEvent[]
  skipped: string[]
}

export function calendarText(events: CalendarEvent[], created: number = Date.now()): string {
  const stamp = utc(created)
  const lines = ['BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//DanXi//Campus Calendar//ZH', 'CALSCALE:GREGORIAN']
  for (const event of events) {
    lines.push('BEGIN:VEVENT', 'UID:' + escapeText(event.uid) + '@danxi',
      'DTSTAMP:' + stamp, 'DTSTART:' + utc(event.start), 'DTEND:' + utc(event.end),
      'SUMMARY:' + escapeText(event.title))
    if (event.location) {
      lines.push('LOCATION:' + escapeText(event.location))
    }
    if (event.description) {
      lines.push('DESCRIPTION:' + escapeText(event.description))
    }
    lines.push('END:VEVENT')
  }
  lines.push('END:VCALENDAR')
  return lines.map(fold).join('\r\n') + '\r\n'
}

function utc(time: number): string {
  return new Date(time).toISOString().replace(/[-:]/g, '').slice(0, 15) + 'Z'
}

function escapeText(text: string): string {
  return text.replace(/\\/g, '\\\\').replace(/\r\n|\r|\n/g, '\\n').replace(/[,;]/g, '\\$&')
}

// RFC 5545 按 UTF-8 字节折行，续行开头的空格也占一个字节。
function fold(text: string): string {
  let bytes = 0
  let line = ''
  for (const ch of text) {
    const code = ch.charCodeAt(0)
    const size = ch.length === 2 ? 4 : code < 128 ? 1 : code < 2048 ? 2 : 3
    if (bytes + size > 75) {
      line += '\r\n '
      bytes = 1
    }
    line += ch
    bytes += size
  }
  return line
}
