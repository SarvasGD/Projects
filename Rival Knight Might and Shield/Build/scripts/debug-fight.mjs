// Отладка: сводка обменов по раундам с исходами.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.join(HERE, '..', 'rival-knight', 'Prototype');
const { CombatSim } = await import(path.join(ROOT, 'js', 'sim', 'sim.js'));
const { Autopilot } = await import(path.join(ROOT, 'js', 'sim', 'autopilot.js'));
const { InputQueue } = await import(path.join(ROOT, 'js', 'input', 'inputQueue.js'));

const readCfg = (name) => JSON.parse(readFileSync(path.join(ROOT, 'config', `${name}.json`), 'utf8'));
const configs = { combat: readCfg('combat'), ai: readCfg('ai'), equipment: readCfg('equipment'), autopilot: readCfg('autopilot') };

const sim = new CombatSim(configs);
const queue = new InputQueue((evt) => sim.logInput(evt, false, 'queue_full'));
const autopilot = new Autopilot(configs.autopilot, configs.combat);
while (sim.phase !== 'over') {
  autopilot.think(sim.tick, sim.getSnapshot(), (e) => queue.submit(e));
  sim.step(queue.drain());
}
let tgNo = 0;
let exInRound = 0;
for (const e of sim.log.events) {
  if (e.ev === 'round_start') { exInRound = 0; console.log(`\n--- РАУНД ${e.round}${e.tieBreak ? ` (тай-брейк, HP ${e.hp.p}/${e.hp.a})` : ''} ---`); }
  if (e.ev === 'telegraph') { tgNo += 1; exInRound += 1; process.stdout.write(`  tg#${String(tgNo).padStart(2)} (exR${String(exInRound).padStart(2)}) ${e.id.padEnd(10)} ${e.revealEligible ? 'РАСКРЫТ ' : '        '}`); }
  if (e.ev === 'contact') process.stdout.write(` ${e.choice.padEnd(16)} in=${e.dmgIn} out=${e.dmgOut} hp=${e.hp.p}/${e.hp.a}\n`);
  if (e.ev === 'strike') process.stdout.write(`      └ удар ${e.powerZone}×${e.zoneMult} dir=${e.dirMatch ? 'совпало' : 'закрыто'} prec=${e.precision} → ${e.dmg} (hp ИИ ${e.hp.a})\n`);
  if (e.ev === 'input' && e.applied === false) process.stdout.write(`      └ ввод ${e.action} отклонён: ${e.reason}\n`);
  if (e.ev === 'round_end') console.log(`  == раунд закончен: ${e.winner} (${e.reason}), ${e.durationMs / 1000} с ==`);
}
