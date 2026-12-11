// ТОЧКА ВХОДА (ТЗ-1 §2). Слои разведены (ТДД 5.1):
//   симуляция (чистый JS, фиксированный шаг 60 Гц) → ввод (Pointer Events,
//   event.timeStamp, очередь глубины 1) → рендер (Three.js, примитивы).
// Путь ввода один: автопилот и живые пальцы идут через один InputQueue.
import { CombatSim, TICK_MS, MAX_FRAME_MS } from './sim/sim.js';
import { Autopilot } from './sim/autopilot.js';
import { InputQueue } from './input/inputQueue.js';
import { PointerAdapter } from './input/pointerAdapter.js';
import { Renderer } from './render/renderer.js';
import { Hud } from './render/hud.js';
import { djb2 } from './sim/logger.js';

const $ = (id) => document.getElementById(id);

async function fetchConfig(name) {
  const res = await fetch(`config/${name}.json?t=${Date.now()}`, { cache: 'no-store' });
  if (!res.ok) throw new Error(`Не удалось загрузить config/${name}.json (HTTP ${res.status})`);
  return res.json();
}

function fatal(message) {
  const err = $('err');
  err.style.display = 'flex';
  err.textContent = message;
}

let configs;          // как есть из JSON (+ возможный override из демо-панели)
let sim;              // бой реального времени
let queue;            // общий слой ввода
let autopilot;        // синтетический игрок
let paused = false;
let speed = 1;
let lastExportText = null;

const renderer = new Renderer($('gl'), $('scene'));
const hud = new Hud();

function startRealtime() {
  sim = new CombatSim(configs);
  queue = new InputQueue((evt) => sim.logInput(evt, false, 'queue_full'));
  autopilot = new Autopilot(configs.autopilot, configs.combat);
  hud.reset();
  hud.setGear(sim.getSnapshot());
  hud.hideVerdict();
  paused = false;
  $('btnPause').textContent = '⏸ Пауза';
}

/** Один тик: автопилот думает → ввод проходит очередь → шаг симуляции. */
function tickOnce() {
  autopilot.think(sim.tick, sim.getSnapshot(), (evt) => queue.submit(evt));
  sim.step(queue.drain());
  if (window.__rk && window.__rk.watchStage && sim.stage.id === window.__rk.watchStage) {
    window.__rk.watchStage = null;
    paused = true;
    $('btnPause').textContent = '▶ Дальше';
  }
}

/** Полный бой мгновенно, тем же путём ввода (для проверки детерминизма). */
function runInstant() {
  const s = new CombatSim(configs);
  const q = new InputQueue((evt) => s.logInput(evt, false, 'queue_full'));
  const ap = new Autopilot(configs.autopilot, configs.combat);
  let guard = 0;
  while (s.phase !== 'over' && guard < 400000) {
    ap.think(s.tick, s.getSnapshot(), (evt) => q.submit(evt));
    s.step(q.drain());
    guard += 1;
  }
  return { sim: s, text: s.log.serialize(s.meta) };
}

function determinismCheck() {
  hud.showVerdict('… гоняю два полных боя …');
  // два прогона выполняются синхронно; отдаём управление для перерисовки
  setTimeout(() => {
    const a = runInstant();
    const b = runInstant();
    const same = a.text === b.text;
    const me = a.sim.log.events.find((e) => e.ev === 'match_end');
    const meB = b.sim.log.events.find((e) => e.ev === 'match_end');
    const hashA = djb2(a.text);
    const hashB = djb2(b.text);
    lastExportText = a.text;
    const ok = same && me && meB;
    hud.showVerdict(ok
      ? `<b class="ok">ДЕТЕРМИНИЗМ ПОДТВЕРЖДЁН</b><br>
         логи двух прогонов идентичны байт-в-байт: ${a.text.length} байт, hash <code>${hashA}</code><br>
         исход обоих: ${me.winner === 'p' ? 'игрок' : 'ИИ'} ${me.score.p}:${me.score.a}, событий ${a.sim.log.events.length}<br>
         configHash <code>${a.sim.meta.configHash}</code> · путь ввода автопилота — тот же InputQueue, что и для пальцев`
      : `<b class="bad">ДЕТЕРМИНИЗМ НАРУШЕН</b><br>hash <code>${hashA}</code> vs <code>${hashB}</code>`);
  }, 30);
}

function exportLog() {
  const text = lastExportText || sim.log.serialize(sim.meta);
  const blob = new Blob([text], { type: 'application/json' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'rival-knight-tz1-combat-log.json';
  a.click();
  URL.revokeObjectURL(a.href);
}

// ---------- цикл: фиксированный шаг 60 Гц + аккумулятор (ТДД 5.1) ----------
let lastFrame = performance.now();
let acc = 0;
function frame(now) {
  requestAnimationFrame(frame);
  const dt = Math.min(now - lastFrame, MAX_FRAME_MS); // защита от скачка после сворачивания
  lastFrame = now;
  if (!paused && sim.phase !== 'over') {
    acc += dt * speed;
    let guard = 0;
    while (acc >= TICK_MS && guard < 240) {
      tickOnce();
      acc -= TICK_MS;
      guard += 1;
    }
  } else {
    acc = 0;
  }
  const snap = sim.getSnapshot();
  hud.logEvents = sim.log.events;
  hud.update(snap, renderer, configs.combat);
  renderer.update(snap, Math.min(1, acc / TICK_MS), configs.combat.timings.hitStopMs);
}

// ---------- кнопки инструментов ----------
$('btnPause').addEventListener('click', () => {
  paused = !paused;
  $('btnPause').textContent = paused ? '▶ Дальше' : '⏸ Пауза';
});
$('btnSpeed').addEventListener('click', () => {
  speed = speed === 1 ? 2 : 1;
  $('btnSpeed').textContent = speed === 1 ? '×1' : '×2';
});
$('btnRestart').addEventListener('click', () => startRealtime());
$('btnDet').addEventListener('click', determinismCheck);
$('btnLog').addEventListener('click', exportLog);
$('btnApply').addEventListener('click', () => {
  const v = parseFloat($('rwInput').value);
  if (!Number.isFinite(v) || v < 50 || v > 2000) {
    hud.showVerdict('Укажите число 50–2000 мс (диапазон тюнинга ТДД 6.1: 250–500).');
    return;
  }
  // чек-лист №2: правка конфига меняет поведение боя без правки кода.
  // В репозитории то же самое делает правка config/combat.json.
  configs.combat.timings.reactionWindowMs = v;
  startRealtime();
  hud.showVerdict(`reactionWindowMs = ${v} мс применён, бой перезапущен.<br>Постоянная правка — через <code>config/combat.json</code> в репозитории (подхватывается перезапуском страницы).`);
});

// ---------- Pointer Events → общий слой ввода (ТЗ-1 §2 п.3) ----------
// Раскладка действий появляется в ТЗ-2; касания пока пишутся в лог как unmapped.
function bindPointer() {
  const scene = $('scene');
  new PointerAdapter(scene, {
    onInput: (evt) => queue.submit(evt),
    onUnmapped: (e) => sim.logInput({ action: 'unmapped', src: 'pointer', tsMs: e.timeStamp }, false, 'tz2_no_layout'),
  });
}

// ---------- запуск ----------
(async () => {
  try {
    const [combat, ai, equipment, autopilotCfg] = await Promise.all(
      ['combat', 'ai', 'equipment', 'autopilot'].map(fetchConfig),
    );
    configs = { combat, ai, equipment, autopilot: autopilotCfg };
    startRealtime();
    bindPointer();
    window.__rk = { getSim: () => sim, renderer }; // отладка/приёмка (только чтение)
    requestAnimationFrame((t) => { lastFrame = t; frame(t); });
  } catch (e) {
    fatal(`${e && e.message ? e.message : e}\n\nПроверьте конфиги в Prototype/config/ — число баланса в коде не правится (ТЗ-1 §5).`);
  }
})();
