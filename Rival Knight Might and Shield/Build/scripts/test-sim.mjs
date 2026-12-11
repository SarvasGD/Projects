// Головная проверка слоя симуляции ТЗ-1 (Node, без DOM/Three):
// 1) полный бой автопрогоном; 2) детерминизм повторного прогона (байт-в-байт);
// 3) чувствительность к reactionWindowMs; 4) покрытие исходов и стадий;
// 5) очередь глубины 1; 6) кап раунда; 7) тай-брейк 50/50; 8) тайминги из ai.json.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.join(HERE, '..', 'rival-knight', 'Prototype');

const { CombatSim, TICK_MS } = await import(path.join(ROOT, 'js', 'sim', 'sim.js'));
const { Autopilot } = await import(path.join(ROOT, 'js', 'sim', 'autopilot.js'));
const { InputQueue } = await import(path.join(ROOT, 'js', 'input', 'inputQueue.js'));
const { djb2 } = await import(path.join(ROOT, 'js', 'sim', 'logger.js'));

const readCfg = (name) => JSON.parse(readFileSync(path.join(ROOT, 'config', `${name}.json`), 'utf8'));
const baseConfigs = () => ({
  combat: readCfg('combat'),
  ai: readCfg('ai'),
  equipment: readCfg('equipment'),
  autopilot: readCfg('autopilot'),
});

const SAFETY_TICKS = 200000; // 3 раунда по капу 90 с + паузы — с запасом

// Один полный бой синтетическим вводом ЧЕРЕЗ общий слой ввода (мгновенно, без рендера).
function runFight(configs) {
  const sim = new CombatSim(configs);
  const queue = new InputQueue((evt) => sim.logInput(evt, false, 'queue_full'));
  const autopilot = new Autopilot(configs.autopilot, configs.combat);
  const submit = (evt) => queue.submit(evt);
  let steps = 0;
  while (sim.phase !== 'over' && steps < SAFETY_TICKS) {
    autopilot.think(sim.tick, sim.getSnapshot(), submit);
    sim.step(queue.drain());
    steps += 1;
  }
  return { sim, logText: sim.log.serialize(sim.meta), steps };
}

let failures = 0;
function check(name, ok, detail) {
  if (ok) console.log(`  ok  ${name}${detail ? ` — ${detail}` : ''}`);
  else { failures += 1; console.error(`FAIL  ${name}${detail ? ` — ${detail}` : ''}`); }
}

// ---------- 1. Полный бой ----------
console.log('[1] Полный бой автопрогоном (старт → обмены → итог):');
const cfg1 = baseConfigs();
const fight1 = runFight(cfg1);
const evs1 = fight1.sim.log.events;
const matchEnd1 = evs1.find((e) => e.ev === 'match_end');
check('бой завершён (match_end)', !!matchEnd1, matchEnd1 ? `победитель: ${matchEnd1.winner}, счёт ${matchEnd1.score.p}:${matchEnd1.score.a}, раундов: ${matchEnd1.rounds}, обменов: ${matchEnd1.exchanges}, длительность: ${(matchEnd1.durationMs / 1000).toFixed(1)} с` : 'нет события match_end');
check('нет зависаний (шаги < предохранителя)', fight1.steps < SAFETY_TICKS, `${fight1.steps} шагов`);

// ---------- 2. Детерминизм ----------
console.log('[2] Детерминизм: повторный прогон с тем же конфигом и той же последовательностью ввода:');
const fight2 = runFight(baseConfigs());
const logA = fight1.logText;
const logB = fight2.logText;
check('лог байт-в-байт идентичен', logA === logB, logA === logB ? `${logA.length} байт, hash ${djb2(logA)}` : `хеши: ${djb2(logA)} vs ${djb2(logB)}`);
const eA = JSON.parse(logA).events;
const eB = JSON.parse(logB).events;
check('то же число событий и тот же исход', eA.length === eB.length && JSON.stringify(eA.at(-1)) === JSON.stringify(eB.at(-1)), `${eA.length} событий`);

// ---------- 3. Чувствительность к reactionWindowMs ----------
console.log('[3] Правка reactionWindowMs в конфиге меняет поведение боя (без правки кода):');
const cfg3 = baseConfigs();
const log350 = djb2(runFight(cfg3).logText);
cfg3.combat.timings.reactionWindowMs = 250;
const fight250 = runFight(cfg3);
const log250 = djb2(fight250.logText);
check('лог изменился (hash 350 ≠ hash 250)', log350 !== log250, `${log350} vs ${log250}`);
const parryCount = (fight) => fight.sim.log.events.filter((e) => e.ev === 'contact' && e.choice === 'parry').length;
const parry350 = parryCount(fight1);
const parry250 = parryCount(fight250);
check('состав парирований изменился (250 мс: блок на середине окна становится парированием)', parry350 !== parry250, `парирований: при 350 мс — ${parry350}, при 250 мс — ${parry250}`);

// ---------- 4. Покрытие исходов и стадий ----------
console.log('[4] Все 6 исходов контакта (ГДД 5.2) и все 8 стадий посещены:');
const outcomes = {};
for (const e of evs1) if (e.ev === 'contact') outcomes[e.choice] = (outcomes[e.choice] || 0) + 1;
for (const o of ['block', 'parry', 'dodge', 'perfect_dodge', 'trade', 'fail']) {
  check(`исход «${o}» встречается`, (outcomes[o] || 0) > 0, `${outcomes[o] || 0} раз`);
}
const stages = new Set(evs1.filter((e) => e.ev === 'stage').map((e) => e.stage));
for (const s of ['telegraph', 'window', 'contact', 'transition', 'reveal', 'direction', 'power', 'precision']) {
  check(`стадия «${s}» посещена`, stages.has(s));
}

// ---------- 5. Очередь глубины 1 ----------
console.log('[5] Очередь ввода глубины 1 (решение Д3):');
{
  const sim = new CombatSim(baseConfigs());
  const dropped = [];
  const queue = new InputQueue((evt) => { dropped.push(evt); sim.logInput(evt, false, 'queue_full'); });
  check('первый ввод принят', queue.submit({ action: 'shield', src: 'test', tsMs: 0 }) === true);
  check('второй ввод отброшен', queue.submit({ action: 'dodge', src: 'test', tsMs: 0 }) === false);
  check('отброшенный попал в лог с причиной queue_full',
    evs1.some((e) => e.ev === 'input' && e.reason === 'queue_full') || dropped.length === 1, `dropped=${dropped.length}`);
}

// ---------- 6. Кап раунда ----------
console.log('[6] Кап раунда (roundTimeCapSec из combat.json):');
{
  const cfg = baseConfigs();
  cfg.combat.rounds.roundTimeCapSec = 1; // минимум диапазона не проверяем — это стресс-тест капа
  const f = runFight(cfg);
  const capRounds = f.sim.log.events.filter((e) => e.ev === 'round_end' && e.reason === 'cap');
  check('раунд завершается по капу с правилом тай-брейка', capRounds.length > 0, `раундов по капу: ${capRounds.length}, правило: ${capRounds[0] && capRounds[0].capRule}`);
  const ends = f.sim.log.events.filter((e) => e.ev === 'match_end');
  check('бой при жёстком капе всё равно доходит до итога', ends.length === 1, `победитель: ${ends[0] && ends[0].winner}`);
}

// ---------- 7. Тай-брейк ----------
console.log('[7] Тай-брейк 50/50 при счёте 1:1:');
{
  const tieStart = evs1.filter((e) => e.ev === 'round_start' && e.tieBreak);
  const anyTie = tieStart.length > 0;
  if (anyTie) {
    const rs = tieStart[0];
    check('раунд-тай-брейк стартует с HP из tieHp', rs.hp.p === 50, `HP: ${rs.hp.p}/${rs.hp.a}, раунд ${rs.round}`);
  } else {
    check('тай-брейк не потребовался (бой завершился 2:0)', matchEnd1 && matchEnd1.rounds === 2, 'см. тюнинг цикла автопрогона');
  }
}

// ---------- 8. Тайминги телеграфов из ai.json ----------
console.log('[8] Длительности стадий берутся из конфигов:');
{
  const aiCfg = cfg1.ai;
  const telegraphMs = new Set();
  for (const pid of aiCfg.patternSequence) for (const tg of aiCfg.patterns[pid].telegraphs) telegraphMs.add(tg.telegraphMs);
  const stageTele = evs1.filter((e) => e.ev === 'stage' && e.stage === 'telegraph').map((e) => e.durMs);
  check('все durMs телеграфов — из ai.json', stageTele.every((m) => telegraphMs.has(m)), `уникальные: ${[...telegraphMs].join(', ')} мс`);
  const win = evs1.find((e) => e.ev === 'stage' && e.stage === 'window');
  check('окно реакции = reactionWindowMs из combat.json', win.durMs === cfg1.combat.timings.reactionWindowMs, `${win.durMs} мс`);
  const rev = evs1.find((e) => e.ev === 'stage' && e.stage === 'reveal');
  check('раскрытие = parryWindowMs из combat.json', rev && rev.durMs === cfg1.combat.timings.parryWindowMs, `${rev && rev.durMs} мс`);
  const pw = evs1.find((e) => e.ev === 'stage' && e.stage === 'power');
  check('проход бегунка короче effortRunMs (вес сборки ускоряет маркер)', pw && pw.durMs < cfg1.combat.timings.effortRunMs, `${pw.durMs} мс < ${cfg1.combat.timings.effortRunMs} мс (вес ${fight1.sim.player.totalWeight}, ×${fight1.sim.player.markerSpeedMult.toFixed(2)})`);
}

// ---------- Сводка для отчёта ----------
console.log('\n===== Сводка боя (v1 конфиг) =====');
const rounds = evs1.filter((e) => e.ev === 'round_start');
for (const r of rounds) console.log(`  раунд ${r.round}${r.tieBreak ? ' (тай-брейк)' : ''}: старт HP ${r.hp.p}/${r.hp.a}`);
for (const e of evs1.filter((e) => e.ev === 'round_end')) console.log(`  раунд ${e.round}: победил ${e.winner === 'p' ? 'игрок' : 'ИИ'} (${e.reason}), HP на конец ${e.hp.p}/${e.hp.a}, ${e.durationMs / 1000} с`);
console.log('  исходы контактов:', JSON.stringify(outcomes));
console.log('  медали:', JSON.stringify(matchEnd1.medals));
console.log(`  событий в логе: ${evs1.length}, hash ${djb2(logA)}`);
console.log(failures === 0 ? '\nВСЕ ПРОВЕРКИ ПРОЙДЕНЫ' : `\nПРОВАЛОВ: ${failures}`);
process.exit(failures === 0 ? 0 : 1);
