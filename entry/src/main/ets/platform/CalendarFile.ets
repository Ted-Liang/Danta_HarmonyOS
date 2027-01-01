import { StudyCalendar } from './StudyCalendar'
import { common } from '@kit.AbilityKit'
import { uniformTypeDescriptor } from '@kit.ArkData'
import { saveText, writeText } from './TextDocument'
import { fileUri } from '@kit.CoreFileKit'
import { systemShare } from '@kit.ShareKit'
import { calendarText, CalendarPlan, CalendarAction } from 'academic'

export async function exportCalendar(ui: UIContext, plan: CalendarPlan, action: CalendarAction, calendar: StudyCalendar): Promise<void> {
  const context = ui.getHostContext() as common.UIAbilityContext
  const prompt = ui.getPromptAction()
  if (action === CalendarAction.Sync) {
    return calendar.sync(plan, prompt)
  }
  const share = action === CalendarAction.Share
  try {
    if (share) {
      const path = context.tempDir + '/' + plan.name
      await writeText(path, calendarText(plan.events), true)
      const data = new systemShare.SharedData({
        utd: uniformTypeDescriptor.UniformDataType.ICS, title: plan.title, uri: fileUri.getUriFromPath(path)
      })
      await new systemShare.ShareController(data).show(context, { selectionMode: systemShare.SelectionMode.SINGLE })
    } else if (await saveText(context, plan.name, calendarText(plan.events))) {
      prompt.showToast({ message: $r('app.string.entry_calendar_saved') })
    }
  } catch (error) {
    prompt.showToast({ message: share ? $r('app.string.entry_cant_share') : $r('app.string.entry_save_failed') })
  }
}
