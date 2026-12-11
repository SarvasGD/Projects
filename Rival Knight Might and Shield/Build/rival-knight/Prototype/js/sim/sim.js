// СЛОЙ СИМУЛЯЦИИ (ТДД 5.1, ТЗ-1 §2 п.2, п.5).
// Чистый JS-модуль: без DOM, без Three.js, без wall-clock, без Math.random.
// Фиксированный шаг 60 Гц; длительности стадий — id из combat.json (чисел
// баланса в коде нет). Каждый переход — событие с меткой времени (тик).
//
// Стейт-машина «2 блока × 4 стадии» (ТДД 5.2, ГДД 5):
//   БЛОК РЕАКЦИЙ:  телеграф → окно реакции → контакт → переход
//   БЛОК ПАРИРОВАНИЯ: раскрытие → направление → сила → точность → удар
//
// Интерпретация раскрытия (см. отчёт ТЗ-1, вопрос №1): блок парирования
// открывается, если игрок парировал (блок в последние parryTailMs окна)
// телеграф, попадающий в ритм раскрытия ИИ (каждый revealAfterEvery-й,
// ai.json). На остальных телеграфах парирование = идеальный блок без урона.

import { YardBullyAI } from './ai.js';
import { buildPlayerStats } from './equipment.js';
import { CombatLog, djb2, canonicalJson } from './logger.js';
import { ZONES } from './zones.js';

export const SIM_HZ = 60;            // ТДД 5.1 — фиксированный шаг (архитектурная константа, не баланс)
export const TICK_MS = 1000 / SIM_HZ;
export const MS_PER_SEC = 1000;      // пересчёт roundPauseSec / roundTimeCapSec (ТДД 6.1)
export const MAX_FRAME_MS = 250;     // защита от «вспирали смерти» после сворачивания вкладки

const msToTicks = (ms) => Math.max(0, Math.round(ms / TICK_MS));
const ticksToMs = (t) => Math.round(t * TICK_MS);
const q2 = (v) => Math.round(v * 100) / 100;
const q3 = (v) => Math.round(v * 1000) / 1000;
const REACTION_ACTIONS = ['shield', 'dodge', 'sword'];

// ---------- Валидация конфигов (правка Продюсера падает с понятной ошибкой) ----------
function needNum(obj, path) {
  const v = path.split('.').reduce((x, k) => (x == null ? undefined : x[k]), obj);
  if (typeof v !== 'number' || !Number.isFinite(v)) {
    throw new Error(`Ошибка конфига: ${path} должен быть числом (проверьте правку JSON)`);
  }
  return v;
}

export function validateConfigs({ combat, ai, equipment }) {
  ['timings.reactionWindowMs', 'timings.parryTailMs', 'timings.perfectDodgeThird', 'timings.dodgeCooldownMs',
    'timings.perfectDodgeCooldownMult', 'timings.transitionMs', 'timings.failStaggerMs', 'timings.parryWindowMs',
    'timings.directionPickMs', 'timings.effortRunMs', 'timings.precisionMs', 'timings.hitStopMs',
    'rounds.roundHp', 'rounds.tieHp', 'rounds.roundsToWin', 'rounds.roundPauseSec', 'rounds.roundTimeCapSec',
    'damage.counterTradeMult', 'damage.thrustPrecisionWeight',
    'parryBlock.precisionCenterRadius', 'parryBlock.precisionMarkerPeriodMs',
  ].forEach((p) => needNum(combat, p));

  needNum(ai, 'hp');
  needNum(ai, 'revealAfterEvery');
  if (!Array.isArray(ai.patternSequence) || ai.patternSequence.length === 0) {
    throw new Error('ai.json: patternSequence должен быть непустым списком');
  }
  for (const pid of ai.patternSequence) {
    const pat = ai.patterns && ai.patterns[pid];
    if (!pat || !Array.isArray(pat.telegraphs) || pat.telegraphs.length === 0) {
      throw new Error(`ai.json: паттерн ${pid} отсутствует или без телеграфов`);
    }
    for (const tg of pat.telegraphs) {
      if (typeof tg.telegraphMs !== 'number' || typeof tg.dmg !== 'number') {
        throw new Error(`ai.json: у телеграфа «${tg.id}» telegraphMs и dmg должны быть числами`);
      }
      const r = combat.timings.telegraphMsRange;
      if (tg.telegraphMs < r.min || tg.telegraphMs > r.max) {
        throw new Error(`ai.json: telegraphMs=${tg.telegraphMs} у «${tg.id}» вне диапазона ${r.min}–${r.max} (combat.json timings.telegraphMsRange)`);
      }
      const d = combat.damage.incomingDmgRange;
      if (tg.dmg < d.min || tg.dmg > d.max) {
        throw new Error(`ai.json: dmg=${tg.dmg} у «${tg.id}» вне диапазона ${d.min}–${d.max} (combat.json damage.incomingDmgRange)`);
      }
      if (!ZONES.includes(tg.direction)) {
        throw new Error(`ai.json: направление «${tg.direction}» у «${tg.id}» не входит в 8 зон: ${ZONES.join(',')}`);
      }
    }
  }
  if (!Array.isArray(ai.revealVulnerabilityZones) || ai.revealVulnerabilityZones.length === 0) {
    throw new Error('ai.json: revealVulnerabilityZones должен быть непустым списком зон');
  }

  for (const slot of ['sword', 'shield', 'helmet', 'armor', 'gloves']) {
    const id = equipment.playerLoadout && equipment.playerLoadout[slot];
    const it = equipment.items && equipment.items[id];
    if (!it) throw new Error(`equipment.json: предмет «${id}» (слот ${slot}) не найден в items`);
    if (typeof it.weight !== 'number') throw new Error(`equipment.json: у «${id}» weight должен быть числом`);
    if (typeof it.level !== 'number' || it.level < 1 || it.level > 5) {
      throw new Error(`equipment.json: уровень «${id}» должен быть 1–5 (6-й зачарованный — вне прототипа)`);
    }
  }
  const sb = equipment.items[equipment.playerLoadout.sword].stats.damage;
  const sr = combat.damage.swordBaseDmgRange;
  if (sb < sr.min || sb > sr.max) {
    throw new Error(`equipment.json: база меча ${sb} вне диапазона ${sr.min}–${sr.max} (combat.json damage.swordBaseDmgRange)`);
  }
}

// ---------- Симуляция ----------
export class CombatSim {
  /**
   * @param {{combat:object, ai:object, equipment:object, autopilot:object}} cfg конфиги как есть из JSON
   */
  constructor(cfg) {
    validateConfigs(cfg);
    this.cfg = cfg;
    this.combat = cfg.combat;
    this.aiCfg = cfg.ai;
    this.player = buildPlayerStats(cfg.equipment, cfg.combat);
    this.aiCtl = new YardBullyAI(cfg.ai);
    this.log = new CombatLog();
    this.meta = {
      generator: 'rival-knight-tz1',
      simHz: SIM_HZ,
      configHash: djb2(canonicalJson({ combat: cfg.combat, ai: cfg.ai, equipment: cfg.equipment })),
      autopilotHash: djb2(canonicalJson(cfg.autopilot || null)),
    };

    this.tick = 0;
    this.phase = 'pause'; // pause | fight | over
    this.winner = null;
    this.score = { p: 0, a: 0 };
    this.round = 0;
    this.tieBreak = false;
    this.exchanges = 0;
    this.exchangesInRound = 0;
    this.hp = { p: 0, a: 0 };
    this.hpMax = { p: 0, a: 0 };
    this.dmgDealt = { p: 0, a: 0 }; // за раунд — тай-брейк по капу раунда
    this.roundElapsedTicks = 0;
    this.medals = { perfectBlock: 0, perfectDodge: 0, thunder: 0, eye: 0 };
    this.telegraph = null;
    this.reveal = null;   // {vulnerability}
    this.counter = null;  // выборы игрока в блоке парирования
    this.lastContact = null;
    this.lastStrike = null;
    this.stage = { block: null, id: null, startTick: 0, durTicks: 0 };
    this.dodgeReadyTick = 0;
    this._pause = { left: 0, next: null, reason: '' };

    this._push({ t: 0, ev: 'match_start', roundsToWin: this.combat.rounds.roundsToWin });
    this._enterPause('match_intro', () => this._startRound());
  }

  // ----- служебное -----
  _push(ev) { this.log.push(ev); }

  _setStage(block, id, durTicks) {
    this.stage = { block, id, startTick: this.tick, durTicks: Math.max(0, durTicks) };
    this._push({ t: this.tick, ev: 'stage', block, stage: id, durMs: ticksToMs(this.stage.durTicks) });
  }

  /** Лог ввода: применён или нет (и почему) — путь ввода один (ТЗ-1 §2 п.3). */
  logInput(evt, applied, reason) {
    const ev = { t: this.tick, ev: 'input', src: evt.src || 'unknown', action: evt.action || 'unmapped', applied };
    if (evt.meta) ev.meta = evt.meta;
    if (typeof evt.tsMs === 'number') ev.tsMs = Math.round(evt.tsMs);
    if (!applied && reason) ev.reason = reason;
    this._push(ev);
  }

  _enterPause(reason, next) {
    const durMs = Math.round(this.combat.rounds.roundPauseSec * MS_PER_SEC);
    this._pause = { left: msToTicks(durMs), next, reason };
    this.phase = 'pause';
    this._push({ t: this.tick, ev: 'pause', reason, durMs });
  }

  _startRound() {
    this.round += 1;
    this.exchangesInRound = 0;
    this.tieBreak = this.score.p === 1 && this.score.a === 1; // 1:1 → тай-брейк (ГДД 7)
    const base = this.tieBreak ? this.combat.rounds.tieHp : this.combat.rounds.roundHp;
    this.hpMax.p = base + this.player.hpBonus;
    // тай-брейк 50/50 — из combat.json (ТДД 6.1: tieHp); в обычных раундах — hp из ai.json
    this.hpMax.a = this.tieBreak ? base : this.aiCfg.hp;
    this.hp.p = this.hpMax.p;
    this.hp.a = this.hpMax.a;
    this.dmgDealt = { p: 0, a: 0 };
    this.roundElapsedTicks = 0;
    this.dodgeReadyTick = 0;
    this._push({
      t: this.tick, ev: 'round_start', round: this.round, tieBreak: this.tieBreak,
      hp: { p: q2(this.hp.p), a: q2(this.hp.a) },
    });
    this._startExchange();
  }

  _startExchange() {
    this.exchanges += 1;
    this.exchangesInRound += 1;
    this.telegraph = this.aiCtl.nextTelegraph();
    this.reveal = null;
    this.counter = null;
    this._push({
      t: this.tick, ev: 'telegraph', id: this.telegraph.id, label: this.telegraph.label,
      direction: this.telegraph.direction, telegraphMs: this.telegraph.telegraphMs,
      dmg: this.telegraph.dmg, revealEligible: this.telegraph.revealEligible,
    });
    this._setStage('reaction', 'telegraph', msToTicks(this.telegraph.telegraphMs));
  }

  // ----- параметры, зависящие от конфигов и экипировки -----
  _windowMs() { return this.combat.timings.reactionWindowMs * (1 + this.player.blockWindowBonus); }

  _powerTicks() { return msToTicks(this.combat.timings.effortRunMs / this.player.markerSpeedMult); } // вес → скорость маркера

  _powerP(elapsedTicks) {
    return Math.min(1, Math.max(0, elapsedTicks / Math.max(1, this.stage.durTicks)));
  }

  _powerZoneAt(p) {
    const z = this.combat.parryBlock.powerZones;
    if (p < z.weak) return 'weak';
    if (p < z.weak + z.good) return 'good';
    if (p < z.weak + z.good + z.ideal) return 'ideal';
    return 'over';
  }

  _precisionPos(elapsedTicks) {
    const periodMs = this.combat.parryBlock.precisionMarkerPeriodMs;
    return Math.sin((2 * Math.PI * elapsedTicks * TICK_MS) / periodMs);
  }

  _centerRadius() {
    const r = this.combat.parryBlock.precisionCenterRadius;
    return this.counter && this.counter.overrun ? r * this.combat.parryBlock.overrunPrecisionPenalty : r;
  }

  _incoming(tg) { return tg.dmg * (tg.overhead ? 1 - this.player.overheadReduction : 1); }

  // ----- главный шаг симуляции (60 Гц) -----
  step(input) {
    this.tick += 1;
    if (this.phase === 'over') return;

    if (this.phase === 'pause') {
      this._pause.left -= 1;
      if (this._pause.left <= 0) {
        const next = this._pause.next;
        this._pause = { left: 0, next: null, reason: '' };
        this.phase = 'fight';
        next();
      }
      return;
    }

    // бой
    this.roundElapsedTicks += 1;
    const capTicks = msToTicks(this.combat.rounds.roundTimeCapSec * MS_PER_SEC);
    if (this.roundElapsedTicks >= capTicks) {
      this._resolveRoundByCap();
      return;
    }

    const st = this.stage;
    const elapsed = this.tick - st.startTick;
    switch (st.id) {
      // ======== БЛОК РЕАКЦИЙ ========
      case 'telegraph':
        if (input) this.logInput(input, false, 'premature'); // ввод в телеграф пропадает: действие — в окне (ГДД 5.2)
        if (elapsed >= st.durTicks) this._setStage('reaction', 'window', msToTicks(this._windowMs()));
        break;

      case 'window':
        if (input) {
          if (REACTION_ACTIONS.includes(input.action)) this._resolveContact(input);
          else this.logInput(input, false, 'invalid');
        } else if (elapsed >= st.durTicks) {
          this._resolveContact(null);
        }
        break;

      case 'contact':
        break; // мгновенная стадия-разрешение (переход уже назначен при контакте)

      case 'transition':
        if (input) this.logInput(input, false, 'premature');
        if (elapsed >= st.durTicks) this._startExchange();
        break;

      // ======== БЛОК ПАРИРОВАНИЯ ========
      case 'reveal':
        if (input) this.logInput(input, false, 'no_input_expected'); // стадия показа (ГДД 5.3)
        if (elapsed >= st.durTicks) this._setStage('parry', 'direction', msToTicks(this.combat.timings.directionPickMs));
        break;

      case 'direction': {
        if (input) {
          const zone = input.meta && input.meta.zone;
          if (input.action === 'direction' && ZONES.includes(zone)) {
            this.counter.zone = zone;
            this.logInput(input, true);
            this._push({ t: this.tick, ev: 'direction', zone, vulnerability: this.reveal.vulnerability, match: zone === this.reveal.vulnerability });
            this._setStage('parry', 'power', this._powerTicks());
          } else {
            this.logInput(input, false, 'invalid');
          }
          break;
        }
        if (elapsed >= st.durTicks) { // тайм-аут: удар «наугад» в закрытую зону (см. отчёт, вопрос №8)
          const opposite = this.reveal.vulnerability;
          const i = ZONES.indexOf(opposite);
          this.counter.zone = ZONES[(i + 4) % 8];
          this._push({ t: this.tick, ev: 'direction', zone: this.counter.zone, vulnerability: opposite, match: false, timeout: true });
          this._setStage('parry', 'power', this._powerTicks());
        }
        break;
      }

      case 'power': {
        if (input) {
          if (input.action === 'powerStop') {
            this.counter.powerZone = this._powerZoneAt(this._powerP(elapsed));
            this.logInput(input, true);
            this._push({ t: this.tick, ev: 'power', marker: q3(this._powerP(elapsed)), zone: this.counter.powerZone, zoneMult: this.combat.damage.zoneMult[this.counter.powerZone] });
            this._setStage('parry', 'precision', msToTicks(this.combat.timings.precisionMs));
          } else {
            this.logInput(input, false, 'invalid');
          }
          break;
        }
        if (elapsed >= st.durTicks) { // проход завершён без тапа — «перебор» (ГДД 5.3)
          this.counter.powerZone = 'over';
          this.counter.overrun = true;
          this._push({ t: this.tick, ev: 'power', marker: 1, zone: 'over', zoneMult: this.combat.damage.zoneMult.over, timeout: true });
          this._setStage('parry', 'precision', msToTicks(this.combat.timings.precisionMs));
        }
        break;
      }

      case 'precision': {
        const pos = this._precisionPos(elapsed);
        if (input) {
          if (input.action === 'precisionRelease') {
            this.counter.precisionPos = pos;
            this.logInput(input, true);
            this._push({ t: this.tick, ev: 'precision', pos: q3(pos), centerRadius: q3(this._centerRadius()) });
            this._resolveStrike();
          } else {
            this.logInput(input, false, 'invalid');
          }
          break;
        }
        if (elapsed >= st.durTicks) { // авто-отпускание в конце стадии
          this.counter.precisionPos = pos;
          this._push({ t: this.tick, ev: 'precision', pos: q3(pos), centerRadius: q3(this._centerRadius()), timeout: true });
          this._resolveStrike();
        }
        break;
      }

      case 'strike':
        break; // мгновенная стадия-разрешение

      default:
        break;
    }
  }

  // ----- разрешение контакта (таблица ГДД 5.2, модификаторы ТДД 6.2) -----
  _resolveContact(input) {
    const tg = this.telegraph;
    const t = this.combat.timings;
    const winMs = this._windowMs();
    let choice; let dmgIn = 0; let dmgOut = 0; let staggerMs = 0; let perfect = false;
    let tInMs = null;

    if (!input) {
      choice = 'fail'; // провал: входящий ×1.0 + стаггер (ГДД 5.2)
      dmgIn = this._incoming(tg);
      staggerMs = t.failStaggerMs;
    } else {
      tInMs = (this.tick - this.stage.startTick) * TICK_MS;
      this.logInput(input, true);
      if (input.action === 'shield') {
        const parryFromMs = winMs - t.parryTailMs * (1 + this.player.parryTailBonus);
        if (tInMs >= parryFromMs) {
          choice = 'parry';
          this.medals.perfectBlock += 1;
        } else {
          choice = 'block'; // блок: остаточный = входящий × (1 − поглощение) × (1 − остаточное снижение)
          dmgIn = this._incoming(tg) * (1 - this.player.absorption) * (1 - this.player.residualReduction);
        }
      } else if (input.action === 'dodge') {
        if (this.tick < this.dodgeReadyTick) {
          choice = 'fail_dodge_cooldown'; // ввод потреблён, действие сорвалось (см. отчёт, вопрос №5)
          dmgIn = this._incoming(tg);
          staggerMs = t.failStaggerMs;
        } else {
          perfect = tInMs <= winMs * t.perfectDodgeThird; // идеальный уворот — первая треть окна
          choice = perfect ? 'perfect_dodge' : 'dodge';
          if (perfect) this.medals.perfectDodge += 1;
          const cd = t.dodgeCooldownMs * (1 - this.player.dodgeCdReduction)
            * (perfect ? t.perfectDodgeCooldownMult : 1);
          this.dodgeReadyTick = this.tick + msToTicks(cd);
        }
      } else { // sword — встречный удар: трейд (входящий ×1.0, наш ×counterTradeMult)
        choice = 'trade';
        dmgIn = this._incoming(tg);
        dmgOut = this.player.swordBase * this.combat.damage.counterTradeMult;
      }
    }

    if (dmgIn > 0) {
      this.hp.p = q2(this.hp.p - dmgIn);
      this.dmgDealt.a = q2(this.dmgDealt.a + dmgIn);
    }
    if (dmgOut > 0) {
      this.hp.a = q2(this.hp.a - dmgOut);
      this.dmgDealt.p = q2(this.dmgDealt.p + dmgOut);
    }

    const contact = {
      t: this.tick, ev: 'contact', choice, telegraph: tg.id, direction: tg.direction,
      windowMs: q2(winMs), tInMs: tInMs == null ? null : q2(tInMs), incoming: q2(this._incoming(tg)),
      dmgIn: q2(dmgIn), dmgOut: q2(dmgOut), hp: { p: this.hp.p, a: this.hp.a },
      reveal: choice === 'parry' ? tg.revealEligible : false,
    };
    if (staggerMs) contact.staggerMs = staggerMs;
    if (perfect) contact.perfect = true;
    this.lastContact = contact;
    this._push(contact);
    this._setStage('reaction', 'contact', 0); // мгновенная стадия: разрешение уже в логе, визуально — вспышка

    if (this.hp.p <= 0) { this._endRound('a', 'hp'); return; } // при одновременном нуле — инициатива ИИ (см. отчёт)
    if (this.hp.a <= 0) { this._endRound('p', 'hp'); return; }

    if (choice === 'parry' && tg.revealEligible) {
      // блок парирования: раскрытие → направление → сила → точность (ГДД 5.3)
      this.reveal = { vulnerability: tg.vulnerability };
      this.counter = { zone: null, powerZone: null, overrun: false, precisionPos: null };
      this._push({ t: this.tick, ev: 'reveal', vulnerability: tg.vulnerability, parryWindowMs: this.combat.timings.parryWindowMs });
      this._setStage('parry', 'reveal', msToTicks(this.combat.timings.parryWindowMs));
    } else {
      const dur = this.combat.timings.transitionMs + (staggerMs || 0);
      this._setStage('reaction', 'transition', msToTicks(dur));
    }
  }

  // ----- контрудар (ГДД 5.3, модификаторы ТДД 6.2) -----
  _resolveStrike() {
    const c = this.counter;
    const vuln = this.reveal.vulnerability;
    const d = this.combat.damage;
    const dirMatch = c.zone === vuln;
    const dirM = dirMatch ? d.dirMult.match : d.dirMult.closed;
    const zoneM = d.zoneMult[c.powerZone];
    const r = this._centerRadius();
    const prec = Math.abs(c.precisionPos) <= r ? 'center' : 'edge';
    let precM = prec === 'center' ? d.precisionMult.center : d.precisionMult.edge;
    const thrust = c.zone === 'N'; // выпад ↑: повышенный вклад целика (ГДД 5.3)
    if (thrust) precM = 1 + (precM - 1) * d.thrustPrecisionWeight;

    const dmg = this.player.swordBase * zoneM * dirM * precM;
    this.hp.a = q2(this.hp.a - dmg);
    this.dmgDealt.p = q2(this.dmgDealt.p + dmg);

    const medals = [];
    if (c.powerZone === 'ideal') { this.medals.thunder += 1; medals.push('Гром'); }
    if (prec === 'center') { this.medals.eye += 1; medals.push('Око'); }

    const strike = {
      t: this.tick, ev: 'strike', base: this.player.swordBase,
      powerZone: c.powerZone, zoneMult: zoneM, direction: c.zone, vulnerability: vuln,
      dirMatch, dirMult: dirM, precision: prec, precisionMult: q2(precM), thrust, overrun: c.overrun,
      dmg: q2(dmg), hp: { p: this.hp.p, a: this.hp.a }, medals,
    };
    this.lastStrike = strike;
    this._push(strike);
    this._setStage('parry', 'strike', 0); // мгновенная стадия удара

    if (this.hp.a <= 0) { this._endRound('p', 'hp'); return; }
    this._setStage('reaction', 'transition', msToTicks(this.combat.timings.transitionMs));
  }

  _resolveRoundByCap() {
    let winner; let rule;
    if (this.hp.p > this.hp.a) { winner = 'p'; rule = 'hp_lead'; }
    else if (this.hp.a > this.hp.p) { winner = 'a'; rule = 'hp_lead'; }
    else if (this.dmgDealt.p > this.dmgDealt.a) { winner = 'p'; rule = 'damage_dealt'; }
    else { winner = 'a'; rule = 'defender_ai'; } // ничьих нет (ГДД 7); правило — вопрос к Продюсеру (отчёт, №4)
    this._endRound(winner, 'cap', rule);
  }

  _endRound(winner, reason, capRule) {
    this.score[winner] += 1;
    const ev = {
      t: this.tick, ev: 'round_end', round: this.round, winner, reason,
      hp: { p: this.hp.p, a: this.hp.a }, score: { p: this.score.p, a: this.score.a },
      durationMs: ticksToMs(this.roundElapsedTicks),
    };
    if (capRule) ev.capRule = capRule;
    this._push(ev);

    if (this.score[winner] >= this.combat.rounds.roundsToWin) {
      this.phase = 'over';
      this.winner = winner;
      this._push({
        t: this.tick, ev: 'match_end', winner, score: { p: this.score.p, a: this.score.a },
        rounds: this.round, exchanges: this.exchanges, medals: { ...this.medals },
        durationMs: ticksToMs(this.tick),
      });
    } else {
      this._enterPause('between_rounds', () => this._startRound());
    }
  }

  // ----- снимок для рендера и автопилота (только чтение) -----
  getSnapshot() {
    const st = this.stage;
    const elapsed = this.tick - st.startTick;
    const inPower = st.id === 'power';
    const inPrec = st.id === 'precision';
    return {
      tick: this.tick,
      phase: this.phase,
      over: this.phase === 'over',
      winner: this.winner,
      round: this.round,
      score: { ...this.score },
      tieBreak: this.tieBreak,
      exchanges: this.exchanges,
      exchangesInRound: this.exchangesInRound,
      hp: { p: this.hp.p, a: this.hp.a },
      hpMax: { p: this.hpMax.p, a: this.hpMax.a },
      roundElapsedMs: ticksToMs(this.roundElapsedTicks),
      roundCapMs: Math.round(this.combat.rounds.roundTimeCapSec * MS_PER_SEC),
      stage: {
        block: st.block, id: st.id, startTick: st.startTick, durTicks: st.durTicks,
        elapsedTicks: elapsed, durMs: ticksToMs(st.durTicks), elapsedMs: ticksToMs(elapsed),
      },
      telegraph: this.telegraph ? {
        id: this.telegraph.id, label: this.telegraph.label, direction: this.telegraph.direction,
        telegraphMs: this.telegraph.telegraphMs, dmg: this.telegraph.dmg,
        revealEligible: this.telegraph.revealEligible,
      } : null,
      reveal: this.reveal ? { vulnerability: this.reveal.vulnerability } : null,
      counter: this.counter ? {
        zone: this.counter.zone, powerZone: this.counter.powerZone, overrun: this.counter.overrun,
        precisionPos: this.counter.precisionPos,
        markerP: inPower ? this._powerP(elapsed) : null,
        powerZoneNow: inPower ? this._powerZoneAt(this._powerP(elapsed)) : null,
        precisionPosNow: inPrec ? this._precisionPos(elapsed) : null,
        centerRadius: this._centerRadius(),
        periodMs: this.combat.parryBlock.precisionMarkerPeriodMs,
      } : null,
      dodge: {
        ready: this.tick >= this.dodgeReadyTick,
        remainingMs: Math.max(0, ticksToMs(this.dodgeReadyTick - this.tick)),
      },
      lastContact: this.lastContact,
      lastStrike: this.lastStrike,
      weight: { total: this.player.totalWeight, markerSpeedMult: q2(this.player.markerSpeedMult) },
      player: { swordBase: this.player.swordBase, absorption: this.player.absorption },
      medals: { ...this.medals },
      pause: this.phase === 'pause' ? { reason: this._pause.reason, leftTicks: this._pause.left } : null,
    };
  }
}
