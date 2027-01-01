export function plainText(html: string): string {
  return html.replace(/<[^>]*>/g, ' ').replace(/&nbsp;|&#160;/gi, ' ')
    .replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'")
    .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&').replace(/\s+/g, ' ').trim()
}

export function fieldValue(html: string, name: string): string {
  const field = html.match(/<input\b[^>]*>/gi)?.find((tag: string) => tag.match(/\bname=["']([^"']+)/i)?.[1] === name)
  return field?.match(/\bvalue=["']([^"']*)/i)?.[1] ?? ''
}
