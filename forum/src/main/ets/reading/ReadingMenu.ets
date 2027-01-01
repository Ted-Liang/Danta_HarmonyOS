import { phrase } from 'core'
import { menuIcon, menuStyle, Palette } from 'design'
import { Floor, Hole } from './Post'

export enum FloorAction {
  Reply,
  Filter,
  Select,
  Copy,
  CopyPost,
  Jump,
  Latest,
  Share,
  Hide,
  Block,
  Edit,
  Delete,
  Manage,
  Report
}

type ChooseAction = (action: FloorAction, floor: Floor) => void

@Builder
function moderation(floor: Floor, main: boolean, admin: boolean, act: ChooseAction) {
  MenuItemGroup() {
    if (admin) {
      MenuItem({ content: $r('app.string.forum_manage'), symbolStartIcon: menuIcon($r('sys.symbol.shield_checkered')) })
        .onClick(() => act(FloorAction.Manage, floor))
    }
    if (floor.mine && !floor.deleted) {
      MenuItem({ content: main ? $r('app.string.forum_delete_post') : $r('app.string.forum_delete'),
        symbolStartIcon: menuIcon($r('sys.symbol.trash'), Palette.negative) })
        .contentFontColor(Palette.negative).onClick(() => act(FloorAction.Delete, floor))
    } else if (!floor.deleted) {
      MenuItem({ content: main ? $r('app.string.forum_report_post') : $r('app.string.forum_report'),
        symbolStartIcon: menuIcon($r('sys.symbol.flag')) })
        .onClick(() => act(FloorAction.Report, floor))
    }
  }
}

@Builder
function selectText(floor: Floor, act: ChooseAction) {
  MenuItem({ content: $r('app.string.forum_select'), symbolStartIcon: menuIcon($r('sys.symbol.text_alignleft')) })
    .onClick(() => act(FloorAction.Select, floor))
}

@Builder
function block(floor: Floor, author: string, blocked: boolean, act: ChooseAction) {
  MenuItem({ content: blocked ? $r('app.string.forum_unblock', author) : $r('app.string.forum_block', author),
    symbolStartIcon: menuIcon(blocked ? $r('sys.symbol.eye') : $r('sys.symbol.eye_slash')) })
    .onClick(() => act(FloorAction.Block, floor))
}

@Builder
export function replyMenu(hole: Hole, floor: Floor, filter: string, blocked: boolean, admin: boolean, act: ChooseAction) {
  Menu() {
    if (!floor.deleted) {
      MenuItemGroup() {
        if (!hole.locked) {
          MenuItem({ content: $r('app.string.forum_quote'), symbolStartIcon: menuIcon($r('sys.symbol.quote')) })
            .onClick(() => act(FloorAction.Reply, floor))
        }
        selectText(floor, act)
        MenuItem({ content: $r('app.string.forum_copy_floor'),
          symbolStartIcon: menuIcon($r('sys.symbol.doc_text_on_doc_text')) })
          .onClick(() => act(FloorAction.Copy, floor))
        MenuItem({ content: filter === floor.name ? $r('app.string.forum_all_replies') :
          floor.name === hole.root.name ? $r('app.string.forum_op_only') : $r('app.string.forum_only_author'),
          symbolStartIcon: menuIcon($r('sys.symbol.person_fill')) })
          .onClick(() => act(FloorAction.Filter, floor))
        if (floor.mine) {
          MenuItem({ content: $r('app.string.forum_edit'), symbolStartIcon: menuIcon($r('sys.symbol.pencil_line')) })
            .onClick(() => act(FloorAction.Edit, floor))
        } else {
          block(floor, phrase($r('app.string.forum_user')), blocked, act)
        }
      }
    }
    moderation(floor, false, admin, act)
  }.attributeModifier(menuStyle)
}

@Builder
export function postMenu(floor: Floor, hasReplies: boolean, hidden: boolean, blocked: boolean, admin: boolean, act: ChooseAction) {
  Menu() {
    MenuItemGroup() {
      if (floor.mine && !floor.deleted) {
        MenuItem({ content: $r('app.string.forum_edit_post'), symbolStartIcon: menuIcon($r('sys.symbol.pencil_line')) })
          .onClick(() => act(FloorAction.Edit, floor))
      }
      if (hasReplies) {
        MenuItem({ content: $r('app.string.forum_jump'), symbolStartIcon: menuIcon($r('sys.symbol.list_number')) })
          .onClick(() => act(FloorAction.Jump, floor))
        MenuItem({ content: $r('app.string.forum_latest'), symbolStartIcon: menuIcon($r('sys.symbol.arrow_down_to_line')) })
          .onClick(() => act(FloorAction.Latest, floor))
      }
      MenuItem({ content: $r('app.string.forum_copy_post'), symbolStartIcon: menuIcon($r('sys.symbol.doc_text_on_doc_text')) })
        .onClick(() => act(FloorAction.CopyPost, floor))
      if (!floor.deleted) {
        selectText(floor, act)
        MenuItem({ content: $r('app.string.forum_share'), symbolStartIcon: menuIcon($r('sys.symbol.share')) })
          .onClick(() => act(FloorAction.Share, floor))
      }
      MenuItem({ content: hidden ? $r('app.string.forum_show') : $r('app.string.forum_hide'),
        symbolStartIcon: menuIcon(hidden ? $r('sys.symbol.eye') : $r('sys.symbol.eye_slash')) })
        .onClick(() => act(FloorAction.Hide, floor))
      MenuItem({ content: $r('app.string.forum_copy_op'), symbolStartIcon: menuIcon($r('sys.symbol.doc_text_on_doc_text')) })
        .onClick(() => act(FloorAction.Copy, floor))
      if (!floor.mine) {
        block(floor, phrase($r('app.string.forum_op')), blocked, act)
      }
    }
    if (!floor.deleted || admin) {
      moderation(floor, true, admin, act)
    }
  }.attributeModifier(menuStyle)
}
