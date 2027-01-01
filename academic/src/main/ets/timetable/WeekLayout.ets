import { Lesson } from './Lesson'

export interface Placement {
  lesson: Lesson
  column: number
}

export interface Cluster {
  first: number
  last: number
  columns: number
  places: Placement[]
}

// 链式重叠也属于同一组。已经结束的列可以复用，整组的列宽按峰值计算。
export function placeLessons(sorted: Lesson[]): Cluster[] {
  const clusters: Cluster[] = []
  const ends: number[] = []
  for (const lesson of sorted) {
    let group = clusters[clusters.length - 1]
    if (!group || lesson.first > group.last) {
      group = { first: lesson.first, last: lesson.last, columns: 0, places: [] }
      clusters.push(group)
      ends.length = 0
    }
    const available = ends.findIndex((end: number) => end < lesson.first)
    const column = available < 0 ? ends.length : available
    ends[column] = lesson.last
    group.last = Math.max(group.last, lesson.last)
    group.columns = ends.length
    group.places.push({ lesson, column })
  }
  return clusters
}
