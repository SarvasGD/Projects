// Адаптер Pointer Events → общий слой ввода (ТДД 5.3, ТЗ-1 §2 п.3).
// События берутся с event.timeStamp (латентность касания не съедает окно,
// ТДД 8). В ТЗ-1 карта действий пуста — интерактивные кнопки приходят в
// ТЗ-2; непривязанные касания пишутся в лог как unmapped — слой ввода
// живой и подключён к тому же логу, что и автопилот.
export class PointerAdapter {
  /**
   * @param {HTMLElement} element зона ввода (сцена)
   * @param {object} hooks { onInput(evt) — в общую очередь ввода; onUnmapped(e) — касание без действия }
   */
  constructor(element, hooks) {
    this.element = element;
    this.hooks = hooks || {};
    // Карта действий ТЗ-2 (кнопки ЩИТ/УВОРОТ/МЕНЬ и зоны) — намеренно пуста в ТЗ-1.
    this.map = null;
    this._down = this._down.bind(this);
    this._up = this._up.bind(this);
    element.addEventListener('pointerdown', this._down, { passive: false });
    element.addEventListener('pointerup', this._up, { passive: false });
    element.addEventListener('pointercancel', this._up, { passive: false });
  }

  _down(e) {
    e.preventDefault();
    const mapped = this.map ? this.map(e) : null;
    if (mapped) {
      this.hooks.onInput && this.hooks.onInput({
        action: mapped.action,
        meta: mapped.meta,
        src: 'pointer',
        tsMs: e.timeStamp, // метка платформы (ТДД 5.1)
      });
    } else {
      this.hooks.onUnmapped && this.hooks.onUnmapped(e);
    }
  }

  _up() { /* отпускание = удар в блоке парирования — ввод стадии ТЗ-3 */ }
}
