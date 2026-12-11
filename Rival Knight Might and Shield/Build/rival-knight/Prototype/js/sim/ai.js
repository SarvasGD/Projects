// ИИ «ДВОРОВЫЙ ЗАБИЯКА» (ГДД 14, ТДД 5.4 и 6.4, ТЗ-1 §2 п.7).
// Скриптованный, без обучения: паттерны A/B/C — последовательности телеграфов
// {направление, telegraphMs, dmg} из ai.json; выбор паттернов детерминирован —
// фиксированная последовательность patternSequence (сид seed зарезервирован).
// Раскрытие — после каждого revealAfterEvery-го телеграфа.
import { ZONES } from './zones.js';

export class YardBullyAI {
  constructor(aiCfg) {
    this.cfg = aiCfg;
    this.patternIdx = 0;
    this.tgIdx = 0;
    this.tgCount = 0;   // счёт телеграфов от начала боя (глобальный)
    this.revealIdx = 0; // счёт раскрытий
  }

  nextTelegraph() {
    const seq = this.cfg.patternSequence;
    const pat = this.cfg.patterns[seq[this.patternIdx]];
    const tg = pat.telegraphs[this.tgIdx];
    this.tgIdx += 1;
    if (this.tgIdx >= pat.telegraphs.length) {
      this.tgIdx = 0;
      this.patternIdx = (this.patternIdx + 1) % seq.length;
    }
    this.tgCount += 1;
    // раскрытие после каждого revealAfterEvery-го телеграфа (ai.json)
    const revealEligible = this.tgCount % this.cfg.revealAfterEvery === 0;
    let vulnerability = null;
    if (revealEligible) {
      const zones = this.cfg.revealVulnerabilityZones;
      vulnerability = zones[this.revealIdx % zones.length];
      this.revealIdx += 1;
      if (!ZONES.includes(vulnerability)) {
        throw new Error(`ai.json: зона уязвимости «${vulnerability}» не входит в 8 зон ${ZONES.join(',')}`);
      }
    }
    return { ...tg, revealEligible, vulnerability };
  }
}
