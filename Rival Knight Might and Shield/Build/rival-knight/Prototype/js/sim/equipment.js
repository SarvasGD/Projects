// ЭКИПИРОВКА ИГРОКА (ТДД 6.3, ГДД 9, ТЗ-1 §2 п.6).
// Стартовая сборка фиксирована — 5 слотов из equipment.json (playerLoadout).
// Вес → скорость маркера бегунка: маркер = база × (1 + maxSpeedBonus × вес/maxWeight) — ДЕЙСТВУЕТ.
// Уровень 1 = базовые значения; уровни 2–5 растят основной стат (+5–8% за уровень, ГДД 9):
//   меч/щит — ×(1+mainStatMultPerLevel×(L−1)); шлем/доспех HP — +hpAddPerLevel за уровень;
//   перчатки (кулдаун) — −dodgeCdPerLevel за уровень. Побочные статы предмета не растут.
export function buildPlayerStats(equipmentCfg, combatCfg) {
  const lg = equipmentCfg.playerLoadout;
  const items = equipmentCfg.items;
  const g = equipmentCfg.levelGrowth;
  const w = equipmentCfg.weightToSlider;

  const item = (slot) => {
    const it = items[lg[slot]];
    if (!it) throw new Error(`equipment.json: в слоте ${slot} указан отсутствующий предмет «${lg[slot]}»`);
    return it;
  };
  const lvl = (it) => it.level || 1;
  const mainMult = (it) => 1 + g.mainStatMultPerLevel * (lvl(it) - 1);

  const sword = item('sword');
  const shield = item('shield');
  const helmet = item('helmet');
  const armor = item('armor');
  const gloves = item('gloves');

  const swordBase = round2(sword.stats.damage * mainMult(sword));
  const swordRange = combatCfg.damage.swordBaseDmgRange;
  if (swordBase < swordRange.min || swordBase > swordRange.max) {
    throw new Error(`equipment.json: база меча ${swordBase} вне диапазона ${swordRange.min}–${swordRange.max} (combat.json damage.swordBaseDmgRange)`);
  }

  const stats = {
    swordBase,
    absorption: clamp01(shield.stats.absorption * mainMult(shield)),
    blockWindowBonus: shield.stats.blockWindowBonus || 0,      // побочный: ширина окна блока (ГДД 9)
    overheadReduction: clamp01(helmet.stats.overheadReduction || 0), // побочный: снижение урона ударов сверху
    residualReduction: clamp01(armor.stats.residualReduction || 0), // побочный: снижение остаточного урона после блока
    hpBonus: round2((helmet.stats.hp || 0) + g.hpAddPerLevel * (lvl(helmet) - 1)
      + (armor.stats.hp || 0) + g.hpAddPerLevel * (lvl(armor) - 1)),
    dodgeCdReduction: clamp01((gloves.stats.dodgeCooldownReduction || 0)
      + g.dodgeCdReductionPerLevel * (lvl(gloves) - 1)),
    parryTailBonus: gloves.stats.parryWindowBonus || 0,       // побочный: окно парирования (ГДД 9)
    loadout: ['sword', 'shield', 'helmet', 'armor', 'gloves'].map((slot) => {
      const it = items[lg[slot]];
      return { slot, id: lg[slot], level: lvl(it), weight: it.weight, name: equipmentCfg.categories[slot].name };
    }),
  };

  stats.totalWeight = stats.loadout.reduce((s, it) => s + it.weight, 0);
  // вес → скорость маркера: линейно, вес 0–100 → +0–40% (ТДД 6.3)
  stats.markerSpeedMult = 1 + w.maxSpeedBonus * Math.min(1, stats.totalWeight / w.maxWeight);
  return stats;
}

function clamp01(v) {
  return Math.min(1, Math.max(0, v));
}
function round2(v) {
  return Math.round(v * 100) / 100;
}
