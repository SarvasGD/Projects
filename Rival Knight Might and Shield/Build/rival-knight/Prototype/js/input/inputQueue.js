// СЛОЙ ВВОДА (ТДД 5.1, 5.3; ТЗ-1 §2 п.3).
// Очередь глубины 1 (решение Д3): второе действие в очереди запрещено —
// принимается и логируется как отброшенное. Путь ввода один для скрипта
// (автопилот) и для живых пальцев (Pointer Events, event.timeStamp).

export class InputQueue {
  /**
   * @param {(evt:object, reason:string)=>void} onDropped вызов при отбрасывании (для лога)
   */
  constructor(onDropped) {
    this.pending = null;
    this.dropped = 0;
    this.onDropped = onDropped || null;
  }

  /** Событие ввода: {action, src, tsMs, meta?}. true — принято в очередь. */
  submit(evt) {
    if (this.pending !== null) {
      this.dropped += 1;
      if (this.onDropped) this.onDropped(evt, 'queue_full'); // Д3: второе действие игнорируется
      return false;
    }
    this.pending = evt;
    return true;
  }

  /** Симуляция забирает не более одного события на тик. */
  drain() {
    const e = this.pending;
    this.pending = null;
    return e;
  }

  clear() { this.pending = null; }
}
