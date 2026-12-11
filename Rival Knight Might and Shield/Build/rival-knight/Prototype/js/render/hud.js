// HUD: только отображение снимка симуляции (ТЗ-1 §2 п.4: игровой логики нет).
import { TICK_MS } from '../sim/sim.js';
import { STAGE_COLORS } from './renderer.js';

const $ = (id) => document.getElementById(id);

const STAGE_TITLES = {
  telegraph: 'Телеграф',
  window: 'Окно реакции',
  contact: 'Контакт',
  transition: 'Переход',
  reveal: 'Раскрытие',
  direction: 'Направление',
  power: 'Сила',
  precision: 'Точность',
  strike: 'Удар',
};
const CONTACT_TITLES = {
  block: 'БЛОК',
  parry: 'ПАРИРОВАНИЕ',
  dodge: 'УВОРОТ',
  perfect_dodge: 'ИДЕАЛЬНЫЙ УВОРОТ',
  trade: 'ВСТРЕЧНЫЙ УДАР',
  fail: 'ПРОВАЛ',
  fail_dodge_cooldown: 'ПРОВАЛ — УВОРОТ НА КУЛДАУНЕ',
};
const ZONE_TITLES = { N: '↑ сверху', NE: '↗ верх-право', E: '→ справа', SE: '↘ низ-право', S: '↓ снизу', SW: '↙ низ-лево', W: '← слева', NW: '↖ верх-лево' };
const MEDAL_TITLES = { perfectBlock: 'Идеальный блок', perfectDodge: 'Идеальный уворот', thunder: '«Гром»', eye: '«Око»' };

export class Hud {
  constructor() {
    this.el = {
      aiHp: $('aiHp').firstElementChild, aiHpTxt: $('aiHpTxt'),
      pHp: $('playerHp').firstElementChild, pHpTxt: $('pHpTxt'),
      score: $('scoreDots'), timer: $('timer'),
      stageLabel: $('stageLabel'), subLabel: $('subLabel'),
      chips: Array.from(document.querySelectorAll('.chip')),
      powerBar: $('powerBar'), powerMark: $('powerMark'),
      gearInfo: $('gearInfo'), dodgeInfo: $('dodgeInfo'),
      logFeed: $('logFeed'), vignette: $('vignette'),
      banner: $('banner'), bannerBig: $('bannerBig'), bannerSmall: $('bannerSmall'),
      popups: $('popups'), verdict: $('verdict'),
    };
    this._lastContactSig = '';
    this._lastStrikeSig = '';
    this._lastStage = '';
    this._bannerShownFor = '';
  }

  setGear(snap) {
    const m = snap.weight.markerSpeedMult;
    this.el.gearInfo.textContent =
      `сборка 5/5 · вес ${snap.weight.total} · маркер ×${m.toFixed(2)} · меч ${snap.player.swordBase} · блок ${Math.round(snap.player.absorption * 100)}%`;
  }

  /** Сброс признаков показа при рестарте боя. */
  reset() {
    this._lastContactSig = '';
    this._lastStrikeSig = '';
    this._bannerShownFor = '';
    this.logEvents = [];
  }

  popup(text, pos, color) {
    const d = document.createElement('div');
    d.className = 'popup';
    d.textContent = text;
    d.style.left = `${pos.x}px`;
    d.style.top = `${pos.y}px`;
    d.style.color = color;
    this.el.popups.appendChild(d);
    setTimeout(() => d.remove(), 1100);
  }

  banner(big, small, color) {
    this.el.bannerBig.textContent = big;
    this.el.bannerSmall.textContent = small || '';
    this.el.bannerBig.style.color = color || '#e8e6df';
    this.el.banner.classList.add('show');
  }

  hideBanner() {
    this.el.banner.classList.remove('show');
  }

  showVerdict(html) {
    this.el.verdict.innerHTML = html;
    this.el.verdict.classList.add('show');
  }

  hideVerdict() {
    this.el.verdict.classList.remove('show');
  }

  update(snap, renderer, combat) {
    // HP
    const pMax = Math.max(1, snap.hpMax.p);
    const aMax = Math.max(1, snap.hpMax.a);
    this.el.pHp.style.width = `${Math.max(0, Math.min(100, (snap.hp.p / pMax) * 100))}%`;
    this.el.aiHp.style.width = `${Math.max(0, Math.min(100, (snap.hp.a / aMax) * 100))}%`;
    this.el.pHpTxt.textContent = `${Math.max(0, snap.hp.p).toFixed(0)} / ${snap.hpMax.p}`;
    this.el.aiHpTxt.textContent = `${Math.max(0, snap.hp.a).toFixed(0)} / ${snap.hpMax.a}`;

    // счёт
    const toWin = combat.rounds.roundsToWin;
    const dots = (n) => '●'.repeat(n) + '○'.repeat(Math.max(0, toWin - n));
    this.el.score.textContent = `${dots(snap.score.p)} ${dots(snap.score.a)}`;

    // таймер раунда (кап из combat.json)
    const leftMs = Math.max(0, snap.roundCapMs - snap.roundElapsedMs);
    this.el.timer.textContent = `${Math.ceil(leftMs / 1000)}`;
    this.el.timer.classList.toggle('warn', leftMs < 15000);

    // уворот
    this.el.dodgeInfo.textContent = snap.dodge.ready ? 'уворот готов' : `уворот ${(snap.dodge.remainingMs / 1000).toFixed(1)} с`;

    // стадия: чипы + подпись + цвет
    const stageId = snap.stage && snap.stage.id;
    const color = STAGE_COLORS[stageId] || STAGE_COLORS.pause;
    for (const chip of this.el.chips) {
      const on = chip.dataset.stage === stageId;
      chip.style.background = on ? color : '';
      chip.style.color = on ? '#0d0f13' : '';
      chip.style.borderColor = on ? color : '';
      chip.style.fontWeight = on ? '800' : '';
    }
    this._subLabel(snap, stageId, combat);

    // виньетка (цвет-код стадии: жёлтый → красный → зелёный)
    let glow = 0;
    if (stageId === 'window') glow = 0.6;
    else if (stageId === 'telegraph') glow = 0.3;
    else if (snap.stage && snap.stage.block === 'parry') glow = 0.38;
    else if (stageId === 'contact') glow = 0.5;
    this.el.vignette.style.setProperty('--stageGlow', color);
    this.el.vignette.style.opacity = String(glow);

    // бегунок силы
    if (stageId === 'power' && snap.counter) {
      this.el.powerBar.classList.add('show');
      const p = snap.counter.markerP == null ? 0 : snap.counter.markerP;
      this.el.powerMark.style.left = `${(p * 100).toFixed(1)}%`;
    } else this.el.powerBar.classList.remove('show');

    // попапы урона по новым контактам/ударам
    if (snap.lastContact) {
      const c = snap.lastContact;
      const sig = `${c.t}:${c.choice}`;
      if (sig !== this._lastContactSig) {
        this._lastContactSig = sig;
        if (c.dmgIn > 0) this.popup(`−${c.dmgIn.toFixed(1)}`, renderer.playerChestScreenPos(), '#ff6b6b');
        if (c.dmgOut > 0) this.popup(`−${c.dmgOut.toFixed(1)}`, renderer.aiChestScreenPos(), '#ffb35c');
        const title = CONTACT_TITLES[c.choice];
        this.popup(title, renderer.aiChestScreenPos(), c.choice === 'parry' || c.choice === 'perfect_dodge' ? STAGE_COLORS.parry : STAGE_COLORS.window);
      }
    }
    if (snap.lastStrike) {
      const s = snap.lastStrike;
      const sig = `${s.t}:${s.dmg}`;
      if (sig !== this._lastStrikeSig) {
        this._lastStrikeSig = sig;
        this.popup(`УДАР −${s.dmg.toFixed(1)}`, renderer.aiChestScreenPos(), STAGE_COLORS.strike);
        if (s.medals && s.medals.length) this.popup(s.medals.join(' · '), renderer.aiChestScreenPos(), '#ffd24d');
      }
    }

    // баннеры пауз и итога
    this._banner(snap, combat);

    // лента лога
    this._logFeed(snap, this.logEvents);
  }

  _banner(snap, combat) {
    if (snap.over) {
      const sig = `over:${snap.winner}`;
      if (this._bannerShownFor !== sig) {
        this._bannerShownFor = sig;
        const medals = Object.entries(snap.medals).filter(([, v]) => v > 0)
          .map(([k, v]) => `${MEDAL_TITLES[k]} ×${v}`).join(' · ');
        const win = snap.winner === 'p';
        this.banner(win ? 'ПОБЕДА' : 'ПОРАЖЕНИЕ',
          `счёт ${snap.score.p}:${snap.score.a} · обменов ${snap.exchanges}${medals ? ` · ${medals}` : ''} · выгрузите лог`,
          win ? STAGE_COLORS.parry : STAGE_COLORS.window);
      }
      return;
    }
    if (snap.phase === 'pause' && snap.pause) {
      const left = Math.ceil((snap.pause.leftTicks * TICK_MS) / 1000);
      let big = snap.pause.reason === 'match_intro' ? 'БОЙ' : 'ПАУЗА';
      let small = `раунд ${snap.round + 1} через ${left}…`;
      if (snap.pause.reason === 'between_rounds') {
        big = `РАУНД ${snap.round + 1}${snap.score.p === 1 && snap.score.a === 1 ? ' · ТАЙ-БРЕЙК 50/50' : ''}`;
        small = `${left}…`;
      }
      this.banner(big, small, snap.tieBreak ? STAGE_COLORS.parry : '#e8e6df');
      return;
    }
    if (snap.phase === 'fight' && this._bannerShownFor !== `round:${snap.round}`) {
      // короткий старт-баннер раунда
      this._bannerShownFor = `round:${snap.round}`;
      this.banner(snap.tieBreak ? 'ТАЙ-БРЕЙК' : `РАУНД ${snap.round}`, snap.tieBreak ? 'HP 50/50' : 'В БОЙ!', '#e8e6df');
      clearTimeout(this._roundBannerTimer);
      this._roundBannerTimer = setTimeout(() => { if (!snap.over) this.hideBanner(); }, 900);
    }
  }

  _subLabel(snap, stageId, combat) {
    const st = snap.stage;
    let text = '';
    if (stageId === 'telegraph' && snap.telegraph) {
      const prog = Math.min(1, st.elapsedTicks / Math.max(1, st.durTicks));
      text = `замах: ${snap.telegraph.label} ${ZONE_TITLES[snap.telegraph.direction]} · урон ${snap.telegraph.dmg} · ${st.durMs} мс · ${(prog * 100) | 0}%`;
    } else if (stageId === 'window') {
      const left = Math.max(0, st.durMs - st.elapsedMs);
      const tail = Math.round(combat.timings.parryTailMs);
      text = `окно ${st.durMs} мс · осталось ${left} · парирование — последние ${tail} мс`;
    } else if (stageId === 'contact' && snap.lastContact) {
      const c = snap.lastContact;
      text = `${CONTACT_TITLES[c.choice]}${c.dmgIn ? ` · урон ${c.dmgIn}` : ' · урон 0'}${c.reveal ? ' · ИИ РАСКРЫТ' : ''}${c.staggerMs ? ' · стаггер' : ''}`;
    } else if (stageId === 'transition') {
      text = `откат ${st.durMs} мс${snap.lastContact && snap.lastContact.staggerMs ? ` (+ стаггер ${snap.lastContact.staggerMs} мс)` : ''}`;
    } else if (stageId === 'reveal' && snap.reveal) {
      text = `противник раскрыт · уязвимость: ${ZONE_TITLES[snap.reveal.vulnerability]} · ${st.durMs} мс`;
    } else if (stageId === 'direction') {
      const chosen = snap.counter && snap.counter.zone;
      text = chosen
        ? `выбрано: ${ZONE_TITLES[chosen]}${snap.reveal ? (chosen === snap.reveal.vulnerability ? ' · совпало ×1.15' : ' · закрыто ×0.4') : ''}`
        : `выбор из 8 зон · ${st.durMs} мс`;
    } else if (stageId === 'power') {
      const zone = snap.counter && (snap.counter.powerZone || snap.counter.powerZoneNow);
      text = zone ? `бегунок остановлен: «${zone}»` : 'бегунок силы: тап-стоп по зонам';
    } else if (stageId === 'precision') {
      const pos = snap.counter && snap.counter.precisionPosNow;
      text = `целик в слоу-мо: ${pos == null ? '' : `${pos.toFixed(2)} · центр при |x| ≤ ${(snap.counter.centerRadius).toFixed(2)} · отпускание = удар`}`;
    }
    this.el.stageLabel.textContent = STAGE_TITLES[stageId] || (snap.over ? (snap.winner === 'p' ? 'ПОБЕДА' : 'ПОРАЖЕНИЕ') : '—');
    this.el.stageLabel.style.color = STAGE_COLORS[stageId] || '#e8e6df';
    this.el.subLabel.textContent = text;
  }

  _logFeed(snap, logEvents) {
    // лента последних событий: то же, что уходит в выгружаемый лог
    const events = logEvents || [];
    const fmt = (e) => {
      switch (e.ev) {
        case 'stage': return `→ ${e.stage}`;
        case 'input': return `⌨ ${e.action}${e.applied ? '' : ` ✗ ${e.reason}`}`;
        case 'contact': return `${e.choice} · −${e.dmgIn}`;
        case 'strike': return `удар −${e.dmg}`;
        case 'reveal': return `раскрытие: ${e.vulnerability}`;
        case 'direction': return `направление: ${e.zone}${e.match ? ' ✓' : ' ✗'}`;
        case 'power': return `сила: ${e.zone}`;
        case 'precision': return `точность: ${e.precision == null ? e.pos.toFixed(2) : ''}`;
        case 'round_start': return `РАУНД ${e.round}${e.tieBreak ? ' (тай-брейк)' : ''}`;
        case 'round_end': return `раунд ${e.round}: ${e.winner === 'p' ? 'игрок' : 'ИИ'} (${e.reason})`;
        case 'match_end': return `ИТОГ: ${e.winner === 'p' ? 'победа' : 'поражение'} ${e.score.p}:${e.score.a}`;
        case 'telegraph': return `замах ${e.id}`;
        case 'pause': return 'пауза';
        default: return e.ev;
      }
    };
    const tail = events.slice(-4);
    this.el.logFeed.innerHTML = tail.map((e) => `<span class="t">${String(e.t).padStart(5)}</span> ${fmt(e)}`).join('<br>');
  }
}
