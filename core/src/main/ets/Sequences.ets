export function moveItem<T>(items: T[], from: number, to: number): T[] {
  const next = items.slice()
  const moved = next.splice(from, 1)[0]
  next.splice(to, 0, moved)
  return next
}

export function sequence(first: number, last: number): number[] {
  const result: number[] = []
  for (let n = first; n <= last; n++) {
    result.push(n)
  }
  return result
}

export interface Run {
  first: number
  last: number
}

export function consecutive(values: number[]): Run[] {
  const runs: Run[] = []
  for (let i = 0; i < values.length; i++) {
    const start = values[i]
    while (values[i + 1] === values[i] + 1) {
      i++
    }
    runs.push({ first: start, last: values[i] })
  }
  return runs
}

export function ranges(values: number[]): string {
  return consecutive(values).map((run: Run) => run.first === run.last ?
    String(run.first) : run.first + '–' + run.last).join('、')
}
