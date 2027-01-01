import { Want } from '@kit.AbilityKit'
import { formBindingData, FormExtensionAbility, formInfo, formProvider } from '@kit.FormKit'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { AccountRecords } from 'core'
import { CampusReading, CampusSnapshot } from './CampusSnapshot'
import { todayData } from './TodayForm'

interface Widget {
  name: string
  dimension: number
}

function report(error: Error): void {
  hilog.warn(0x0, 'CampusForms', '桌面卡片更新失败 %{public}s', error.name)
}

export default class TimetableFormAbility extends FormExtensionAbility {
  private get records(): AccountRecords {
    return new AccountRecords(this.context, 'widgets', 'campus')
  }

  onAddForm(want: Want): formBindingData.FormBindingData {
    const name = String(want.parameters?.[formInfo.FormParam.NAME_KEY])
    const id = String(want.parameters?.[formInfo.FormParam.IDENTITY_KEY])
    const widget: Widget = { name, dimension: Number(want.parameters?.[formInfo.FormParam.DIMENSION_KEY]) }
    this.records.write('form/' + id, widget).catch(report)
    return this.data(widget)
  }

  onRemoveForm(formId: string): void {
    this.records.remove('form/' + formId).catch(report)
  }

  onUpdateForm(formId: string): void {
    // 早期版本只有课表卡片，已添加的实例沿用原入口。
    const widget: Widget = this.records.read<Widget>('form/' + formId) ?? { name: 'DanXiToday', dimension: 2 }
    formProvider.updateForm(formId, this.data(widget)).catch(report)
  }

  private data(widget: Widget): formBindingData.FormBindingData {
    if (widget.name === 'DanXiToday') {
      return todayData(this.context, widget.dimension)
    }
    const reading = new CampusReading(widget.name, this.records.read<CampusSnapshot>('snapshot'))
    reading.dimension = widget.dimension
    return formBindingData.createFormBindingData(JSON.stringify(reading))
  }
}
