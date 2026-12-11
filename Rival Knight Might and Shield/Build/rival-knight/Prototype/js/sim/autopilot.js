// АВТОПРОГОН (ТЗ-1 §2 п.9): синтетический игрок.
// ЕДИНЫЙ ПУТЬ ВВОДА: автопилот не трогает симуляцию напрямую — он лишь
// подаёт события в общий InputQueue (тот же, через который пойдут живые
// пальцы в ТЗ-2). Решения зависят только от снимка симуляции и тика —
// детерминизм сохраняется. Конфиг — config/autopilot.json (тестовый
// инструмент, не баланс).
//
// Цикл назначен по раундам (cycleByRound): раунд 1 — агрессивный (парирования
// и контрудары), раунд 2 — пассивный (блоки и провалы), раунд 3 — снова
// агрессивный: так полный бой гарантированно показывает все исходы контакта,
// блок парирования и тай-брейк 50/50. Флаг parryOnReveal: парировать только
// телеграфы из ритма раскрытия ИИ (каждый 2-й, ai.json).
import { TICK_MS } from './sim.js';
import { oppositeZone } from './zones.js';

export class Autopilot {
  /**
   * @param {object} cfg config/autopilot.json
   * @param {object} combatCfg config/combat.json (для якоря «парирование» — глубина хвоста окна)
   */
  constructor(cfg, combatCfg) {
    this.cfg = cfg;
    this.combatCfg = combatCfg;
    this.reset();
  }

  reset() {
    this.seen = new Set();   // ключи стадий, для которых уже построен план
    this.pending = null;     // отложенный ввод (один — Д3)
    this.counterPlan = null; // план контрудара для текущего обмена
  }

  /** Цикл текущего раунда; если раунда нет в конфиге — ближайший меньший/наименьший. */
  _cycleFor(round) {
    const byRound = this.cfg.cycleByRound || this.cfg.cycle;
    if (Array.isArray(byRound)) return byRound;
    const keys = Object.keys(byRound).map(Number).sort((a, b) => a - b);
    let pick = keys[0];
    for (const k of keys) if (k <= round) pick = k;
    return byRound[String(pick)];
  }

  /**
   * @param {number} tick номер тика симуляции
   * @param {object} snap снимок симуляции
   * @param {(evt:{action:string, src:string, tsMs:number, meta?:object})=>void} submit ввод в общий слой ввода
   */
  think(tick, snap, submit) {
    if (snap.phase !== 'fight' || !snap.stage || snap.over) return;

    // 1) отложенный ввод срабатывает в запланированный тик
    if (this.pending) {
      if (tick >= this.pending.tick) {
        submit(this.pending.evt);
        this.pending = null;
      }
      return; // в момент времени активна одна механика ввода (Д3)
    }

    const st = snap.stage;
    const key = `${st.id}:${st.startTick}`;
    if (this.seen.has(key)) return;
    this.seen.add(key);

    if (st.id === 'window') this._planReaction(snap);
    else if (st.id === 'direction') this._planDirection(snap);
    else if (st.id === 'power') this._planPower(snap);
    else if (st.id === 'precision') this._planPrecision(snap);
  }

  _behavior(snap) {
    const cyc = this._cycleFor(snap.round);
    const idx = (((snap.exchangesInRound - 1) % cyc.length) + cyc.length) % cyc.length;
    return cyc[idx];
  }

  _planReaction(snap) {
    const b = this._behavior(snap);
    this.counterPlan = b.counter || this.cfg.counterDefault;

    // парировать только раскрытие: ввод в хвосте окна (последние parryTailMs)
    if (b.parryOnReveal && snap.telegraph && snap.telegraph.revealEligible) {
      const st = snap.stage;
      const frac = this.cfg.parryAnchorOffsetTailFrac == null ? 0.5 : this.cfg.parryAnchorOffsetTailFrac;
      const offsetMs = -this.combatCfg.timings.parryTailMs * frac;
      const at = st.startTick + st.durTicks + Math.round(offsetMs / TICK_MS);
      this.pending = { tick: at, evt: { action: 'shield', src: 'autopilot', tsMs: at * TICK_MS } };
      return;
    }

    let r = b.reaction;
    // уворот на кулдауне — страховка блоком (детерминированно по состоянию)
    if (r.action === 'dodge' && !snap.dodge.ready) r = this.cfg.dodgeFallbackWhenCooldown;
    if (r.action === 'none') return;

    const st = snap.stage;
    let at;
    if (r.anchor === 'windowStart') at = st.startTick + Math.round(r.offsetMs / TICK_MS);
    else if (r.anchor === 'windowEnd') at = st.startTick + st.durTicks + Math.round(r.offsetMs / TICK_MS);
    else if (r.anchor === 'windowFraction') at = st.startTick + Math.floor(st.durTicks * r.offsetMs);
    else return;
    this.pending = { tick: at, evt: { action: r.action, src: 'autopilot', tsMs: at * TICK_MS } };
  }

  _planDirection(snap) {
    const plan = this.counterPlan || this.cfg.counterDefault;
    const vuln = snap.reveal.vulnerability;
    const zone = plan.direction === 'opposite' ? oppositeZone(vuln) : vuln;
    const at = snap.stage.startTick + Math.max(1, Math.floor(snap.stage.durTicks * 0.5));
    this.pending = { tick: at, evt: { action: 'direction', src: 'autopilot', tsMs: at * TICK_MS, meta: { zone } } };
  }

  _planPower(snap) {
    const plan = this.counterPlan || this.cfg.counterDefault;
    const stopAt = this.cfg.powerStopAt[plan.power];
    const st = snap.stage; // durTicks — длительность прохода бегунка (с учётом веса)
    const at = st.startTick + Math.min(st.durTicks - 1, Math.max(1, Math.ceil(st.durTicks * stopAt)));
    this.pending = { tick: at, evt: { action: 'powerStop', src: 'autopilot', tsMs: at * TICK_MS } };
  }

  _planPrecision(snap) {
    const plan = this.counterPlan || this.cfg.counterDefault;
    const rel = this.cfg.precisionRelease[plan.precision];
    const st = snap.stage;
    const periodMs = snap.counter.periodMs;
    const rEff = snap.counter.centerRadius;
    const minDelay = Math.max(1, Math.floor(st.durTicks * rel.minDelayFrac));
    let at = null;
    for (let d = minDelay; d <= st.durTicks; d += 1) {
      const pos = Math.sin((2 * Math.PI * d * TICK_MS) / periodMs);
      const ok = plan.precision === 'center'
        ? Math.abs(pos) <= rEff * rel.radiusFrac
        : Math.abs(pos) >= rEff;
      if (ok) { at = st.startTick + d; break; }
    }
    if (at === null) at = st.startTick + st.durTicks; // симуляция сама отпустит по тайм-ауту
    this.pending = { tick: at, evt: { action: 'precisionRelease', src: 'autopilot', tsMs: at * TICK_MS } };
  }
}
