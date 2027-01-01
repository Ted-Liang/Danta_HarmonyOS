// 旦挞表情来自 static.fduhole.com/stickers，顺序沿用客户端配置。
export const stickers: string[] = [
  'dx_murderous', 'dx_roll', 'dx_call', 'dx_rush', 'dx_guilty',
  'dx_kiss', 'dx_sleep', 'dx_confused', 'dx_dying', 'dx_roped',
  'dx_onfire', 'dx_onlooker', 'dx_fright', 'dx_egg', 'dx_eatnow',
  'dx_caught', 'dx_swim', 'dx_cry', 'dx_heart', 'dx_mokyu',
  'dx_craving', 'dx_angry', 'dx_elderphone', 'dx_handsup', 'dx_overwhelm',
  'dx_ehe', 'dx_worn', 'dx_hug', 'dx_ok', 'dx_thrill',
  'dx_twin', 'dx_emperor', 'dx_broke', 'dx_lgtm', 'dx_covermouth',
  'dx_like', 'dx_speechless', 'dx_strong', 'dx_touch_fish', 'dx_cate'
]

export function sticker(id: string): Resource {
  return $rawfile('stickers/' + id + '.webp')
}
