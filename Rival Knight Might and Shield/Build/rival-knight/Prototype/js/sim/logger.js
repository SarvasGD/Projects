// ЛОГ БОЯ (ТДД 5.5): JSON {тик, стадия, ввод, результат, урон} за весь бой.
// Чистый модуль: никаких wall-clock, Math.random и DOM — детерминизм
// «тот же конфиг + тот же ввод = байт-в-байт тот же лог» (ТЗ-1 §2 п.6-7).
export function djb2(str) {
  let h = 5381;
  for (let i = 0; i < str.length; i++) h = ((h * 33) + str.charCodeAt(i)) >>> 0;
  return h.toString(16).padStart(8, '0');
}

export function canonicalJson(value) {
  return JSON.stringify(value);
}

export class CombatLog {
  constructor() {
    this.events = [];
  }

  push(ev) {
    this.events.push(ev);
  }

  /** Полная детерминированная сериализация: {meta, events}. */
  serialize(meta) {
    return JSON.stringify({ meta, events: this.events }, null, 1);
  }

  summary() {
    const counts = {};
    for (const ev of this.events) {
      if (ev.ev === 'contact') counts[ev.choice] = (counts[ev.choice] || 0) + 1;
    }
    return counts;
  }
}
