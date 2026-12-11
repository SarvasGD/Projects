// СЛОЙ РЕНДЕРА (ТДД 5.1, ТЗ-1 §2 п.4): только отображение, игровой логики нет.
// Three.js, примитивы (капсулы, боксы), цвет-код стадий: жёлтый телеграф →
// красное окно → зелёное раскрытие (ГДД 11), подписи и виджеты стадий.
import * as THREE from 'three';
import { TICK_MS } from '../sim/sim.js';

export const STAGE_COLORS = {
  telegraph: '#ffc53d',
  window: '#ff4d4d',
  contact: '#ffffff',
  transition: '#8fa3bf',
  reveal: '#46ff9e',
  direction: '#43e97b',
  power: '#7ee081',
  precision: '#a8e063',
  strike: '#ffd24d',
  pause: '#8fa3bf',
  over: '#ffd24d',
};

const ZONE_LIST = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
// угол зоны: N = от игрока вглубь экрана (−Z), далее по часовой (E = +X)
const zoneAngle = (z) => (ZONE_LIST.indexOf(z) * Math.PI) / 4;
// якорь зоны на теле ИИ (вид игрока): N — голова, S — ноги, E/W — бока
const ZONE_ANCHOR = {
  N: [0, 1.62, 0.1], NE: [0.44, 1.32, 0.12], E: [0.56, 1.02, 0], SE: [0.44, 0.52, 0.12],
  S: [0, 0.34, 0.14], SW: [-0.44, 0.52, 0.12], W: [-0.56, 1.02, 0], NW: [-0.44, 1.32, 0.12],
};

const V = (x, y, z) => new THREE.Vector3(x, y, z);
const lerp = (a, b, t) => a + (b - a) * t;
const clamp01 = (v) => Math.min(1, Math.max(0, v));

function mat(color, opts) {
  return new THREE.MeshStandardMaterial(Object.assign({ color, roughness: 0.62, metalness: 0.25 }, opts || {}));
}

/** Боец из примитивов (ТДД 7: капсулы и боксы). */
function buildKnight(primary, metal) {
  const g = new THREE.Group();
  const parts = {};
  const skin = mat(0x8c7355, { roughness: 0.9 });
  const steel = mat(metal, { roughness: 0.35, metalness: 0.8 });
  const cloth = mat(primary, { roughness: 0.85 });

  // ноги
  for (const s of [-1, 1]) {
    const leg = new THREE.Mesh(new THREE.CapsuleGeometry(0.09, 0.34, 4, 10), mat(0x3d4250));
    leg.position.set(0.13 * s, 0.34, 0); g.add(leg);
  }
  // торс
  const torso = new THREE.Mesh(new THREE.CapsuleGeometry(0.24, 0.42, 6, 14), cloth);
  torso.position.y = 1.02; g.add(torso); parts.torso = torso;
  // наплечники
  for (const s of [-1, 1]) {
    const pad = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.12, 0.22), steel);
    pad.position.set(0.27 * s, 1.28, 0); g.add(pad);
  }
  // голова: шлем
  const head = new THREE.Mesh(new THREE.BoxGeometry(0.27, 0.26, 0.3), steel);
  head.position.y = 1.55; g.add(head); parts.head = head;
  const plume = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.14, 0.24), mat(primary));
  plume.position.y = 1.74; g.add(plume);

  // щит (левая рука)
  const shield = new THREE.Group();
  const board = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.6, 0.46), cloth);
  const boss = new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.16, 0.16), steel);
  boss.position.x = 0.02; shield.add(board, boss);
  shield.position.set(-0.42, 1.0, 0.1); g.add(shield); parts.shield = shield;

  // меч (правая рука): группа с осью в плече
  const arm = new THREE.Group();
  arm.position.set(0.34, 1.3, 0);
  const limb = new THREE.Mesh(new THREE.CapsuleGeometry(0.055, 0.34, 4, 8), skin);
  limb.rotation.z = Math.PI / 2.6; limb.position.set(0.04, -0.1, 0.06); arm.add(limb);
  const sword = new THREE.Group();
  const blade = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.78, 0.016), mat(0xd8dde6, { metalness: 0.9, roughness: 0.25 }));
  blade.position.y = 0.5;
  const guard = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.05, 0.05), steel);
  guard.position.y = 0.1;
  sword.add(blade, guard); sword.position.set(0.02, -0.02, 0.14);
  arm.add(sword); g.add(arm); parts.arm = arm; parts.sword = sword;
  return { group: g, parts };
}

export class Renderer {
  constructor(canvas, container) {
    this.canvas = canvas;
    this.container = container;
    this.three = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
    this.three.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
    this.three.toneMapping = THREE.ACESFilmicToneMapping;
    this.three.toneMappingExposure = 1.12;

    this.scene = new THREE.Scene();
    this.scene.background = new THREE.Color(0x11141a);
    this.scene.fog = new THREE.Fog(0x11141a, 7, 15);
    this.camera = new THREE.PerspectiveCamera(55, 9 / 16, 0.1, 60);
    // композиция «из-за плеча игрока»: игрок крупно в нижнем правом углу,
    // ИИ — в верхней части кадра; 8-зонное кольцо читается в перспективе (ТДД 2)
    this.camera.position.set(0.62, 1.85, 2.95);
    this.camera.lookAt(-0.18, 1.18, -1.3);

    // свет
    this.scene.add(new THREE.HemisphereLight(0xcfd8ff, 0x2c3038, 0.95));
    const key = new THREE.DirectionalLight(0xfff1d6, 1.0);
    key.position.set(2.6, 5.2, 2.4); this.scene.add(key);
    this.torchL = new THREE.PointLight(0xff9a3d, 5, 6, 1.8); this.torchL.position.set(-2.2, 1.9, 0.2);
    this.torchR = new THREE.PointLight(0xff9a3d, 5, 6, 1.8); this.torchR.position.set(2.2, 1.9, 0.2);
    this.scene.add(this.torchL, this.torchR);

    // арена: круглая площадка + низкие стены
    const arena = new THREE.Mesh(new THREE.CylinderGeometry(3.4, 3.6, 0.3, 42), mat(0x3a3f47, { roughness: 0.95 }));
    arena.position.y = -0.15; this.scene.add(arena);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(2.7, 0.045, 8, 64), mat(0xc9a959, { metalness: 0.7, roughness: 0.4 }));
    ring.rotation.x = Math.PI / 2; ring.position.y = 0.02; this.scene.add(ring);
    for (const s of [-1, 1]) {
      const wall = new THREE.Mesh(new THREE.BoxGeometry(7.5, 1.1, 0.35), mat(0x23262d));
      wall.position.set(0, 0.4, -3.4 * s); wall.rotation.y = Math.PI / 2; this.scene.add(wall);
    }
    for (const s of [-1, 1]) {
      const post = new THREE.Mesh(new THREE.BoxGeometry(0.16, 1.9, 0.16), mat(0x2c2f36));
      post.position.set(2.55 * s, 0.85, 0.2); this.scene.add(post);
      const flame = new THREE.Mesh(new THREE.SphereGeometry(0.09, 8, 8), new THREE.MeshBasicMaterial({ color: 0xffa64d }));
      flame.position.set(2.55 * s, 1.95, 0.2); this.scene.add(flame);
    }

    // бойцы
    this.player = buildKnight(0x2f6db5, 0xb9c2cc);
    this.player.group.position.set(0, 0, 1.18);
    this.player.group.rotation.y = Math.PI; // лицом к ИИ
    this.scene.add(this.player.group);

    this.ai = buildKnight(0x8c2f2f, 0x9aa3ad);
    this.ai.group.position.set(0, 0, -1.18);
    this.scene.add(this.ai.group);

    // индикаторы
    this.indicators = {};

    // стрелка телеграфа (жёлтая) над ИИ
    const arrow = new THREE.Group();
    const shaft = new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.09, 0.55), new THREE.MeshBasicMaterial({ color: 0xffc53d }));
    shaft.position.z = -0.3;
    const tip = new THREE.Mesh(new THREE.ConeGeometry(0.13, 0.3, 4), new THREE.MeshBasicMaterial({ color: 0xffc53d }));
    tip.rotation.x = -Math.PI / 2; tip.position.z = -0.68;
    arrow.add(shaft, tip);
    arrow.position.set(0, 2.35, -1.18);
    arrow.visible = false; this.scene.add(arrow);
    this.indicators.arrow = arrow;

    // пульс уязвимости (зелёная сфера)
    const vuln = new THREE.Mesh(new THREE.SphereGeometry(0.11, 12, 12), new THREE.MeshBasicMaterial({ color: 0x46ff9e, transparent: true, opacity: 0.9 }));
    vuln.visible = false; this.scene.add(vuln);
    this.indicators.vuln = vuln;

    // кольцо 8 направлений вокруг ИИ
    const zoneRing = new THREE.Group();
    const zoneCones = {};
    for (const z of ZONE_LIST) {
      const a = zoneAngle(z);
      const cx = Math.sin(a) * 1.12;
      const cz = -Math.cos(a) * 1.12 + -1.18;
      const cone = new THREE.Mesh(new THREE.ConeGeometry(0.09, 0.3, 4), new THREE.MeshBasicMaterial({ color: 0x35543f, transparent: true, opacity: 0.9 }));
      cone.position.set(cx, 1.18, cz);
      cone.rotation.x = -Math.PI / 2; // остриём от центра
      cone.rotation.z = -a;
      // направить конус наружу от ИИ
      cone.lookAt(V(cx * 2.2, 1.18, cz * 2.2 - 1.18));
      zoneRing.add(cone); zoneCones[z] = cone;
    }
    zoneRing.visible = false; this.scene.add(zoneRing);
    this.indicators.zoneRing = zoneRing;
    this.indicators.zoneCones = zoneCones;

    // целик: кольцо + маркер (стадия точности)
    const reticle = new THREE.Group();
    const rRing = new THREE.Mesh(new THREE.TorusGeometry(0.34, 0.022, 8, 40), new THREE.MeshBasicMaterial({ color: 0xa8e063 }));
    const center = new THREE.Mesh(new THREE.SphereGeometry(0.06, 10, 10), new THREE.MeshBasicMaterial({ color: 0xffffff }));
    const marker = new THREE.Mesh(new THREE.SphereGeometry(0.055, 10, 10), new THREE.MeshBasicMaterial({ color: 0xffd24d }));
    reticle.add(rRing, center, marker);
    reticle.visible = false; this.scene.add(reticle);
    this.indicators.reticle = reticle;
    this.indicators.retMarker = marker;

    // вспышка удара (сфера-«спарк»)
    const spark = new THREE.Mesh(new THREE.SphereGeometry(0.3, 12, 12), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0 }));
    spark.visible = false; this.scene.add(spark);
    this.indicators.spark = spark;

    this._resize();
    this.ro = new ResizeObserver(() => this._resize());
    this.ro.observe(container);
    this._animT = 0;
    this._aiLunge = 0;
    this._pLunge = 0;
  }

  _resize() {
    const w = Math.max(1, this.container.clientWidth);
    const h = Math.max(1, this.container.clientHeight);
    this.three.setSize(w, h, false);
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
  }

  projectToScreen(worldPos) {
    const v = worldPos.clone().project(this.camera);
    const r = this.container.getBoundingClientRect();
    return { x: (v.x * 0.5 + 0.5) * r.width, y: (-v.y * 0.5 + 0.5) * r.height };
  }

  aiChestScreenPos() { return this.projectToScreen(V(0, 1.5, -1.18)); }
  playerChestScreenPos() { return this.projectToScreen(V(0, 1.5, 1.18)); }

  /** Основной вызов кадра: snapshot симуляции + alpha (доля тика для плавности). */
  update(snap, alpha, hitStopMs) {
    this._animT += 1 / 60;
    const t = this._animT;

    // факелы
    this.torchL.intensity = 4.6 + Math.sin(t * 13.0) * 0.6 + Math.sin(t * 7.3) * 0.3;
    this.torchR.intensity = 5.2 + Math.sin(t * 11.0 + 2) * 0.6;

    const stage = snap.stage && snap.stage.id;
    const vtick = snap.tick + alpha;
    const inReaction = snap.stage && snap.stage.block === 'reaction';
    const inParry = snap.stage && snap.stage.block === 'parry';

    // ---- позы бойцов (цели, к которым лерпаем) ----
    const P = this.player.parts;
    const A = this.ai.parts;
    let pArmX = 0.5, pArmZ = -0.5;        // меч игрока: поднят, отведён
    let aArmX = -0.4, aArmZ = 0.6;        // меч ИИ: опущен
    let pShieldZ = 0, pLean = 0, aLean = 0;
    this._aiLunge = Math.max(0, this._aiLunge - 0.09);
    this._pLunge = Math.max(0, this._pLunge - 0.09);

    if (snap.phase === 'pause' || stage === 'transition') { /* стойка «между» */ aArmX = -0.3; pArmX = 0.35; }
    if (stage === 'telegraph') {
      const prog = clamp01((vtick - snap.stage.startTick) / Math.max(1, snap.stage.durTicks));
      aArmX = -0.4 - prog * 1.5; aArmZ = 0.6 + prog * 0.5;
      aLean = 0.06 + prog * 0.1;
    } else if (stage === 'window') {
      const prog = clamp01((vtick - snap.stage.startTick) / Math.max(1, snap.stage.durTicks));
      aArmX = -1.9 + prog * 1.2; aArmZ = 1.1 - prog * 0.6;
      aLean = 0.16;
    } else if (inParry) {
      aArmX = -0.1; aArmZ = 0.2; aLean = -0.12; // ИИ раскрыт, привал
      if (stage === 'power' && snap.counter) {
        const p = this._powerP(snap, vtick);
        pArmX = 0.5 + p * 1.6; pArmZ = -0.5 - p * 1.2; pLean = p * 0.12;
      } else if (stage === 'direction' || stage === 'reveal' || stage === 'precision') {
        pArmX = 0.9; pArmZ = -0.9;
      }
    }

    // реакция по последнему контакту/удару (вспышки поз)
    const contactAgeMs = snap.lastContact ? (snap.tick - snap.lastContact.t) * TICK_MS : 1e9;
    const strikeAgeMs = snap.lastStrike ? (snap.tick - snap.lastStrike.t) * TICK_MS : 1e9;
    if (contactAgeMs < hitStopMs) {
      const c = snap.lastContact;
      this._aiLunge = c.choice === 'trade' ? 0.35 : 0.55;
      if (c.choice === 'block' || c.choice === 'parry') { pShieldZ = 0.45; pArmX = 0.2; }
      if (c.choice === 'dodge' || c.choice === 'perfect_dodge') { pLean = -0.5; }
      if (c.choice === 'fail' || c.choice === 'fail_dodge_cooldown') { pLean = 0.45; }
    }
    if (strikeAgeMs < hitStopMs * 1.6) { this._pLunge = 0.85; }

    // применяем лерпы
    const lerpRot = (obj, x, z, k) => { obj.rotation.x = lerp(obj.rotation.x, x, k); obj.rotation.z = lerp(obj.rotation.z, z, k); };
    lerpRot(P.arm, pArmX, pArmZ, 0.22);
    lerpRot(A.arm, aArmX, aArmZ, 0.22);
    P.shield.position.z = lerp(P.shield.position.z, 0.1 + pShieldZ, 0.25);
    this.player.group.rotation.x = lerp(this.player.group.rotation.x, pLean * 0.25, 0.2);
    this.ai.group.rotation.x = lerp(this.ai.group.rotation.x, aLean * 0.5, 0.2);
    this.player.group.position.z = 1.18 - this._pLunge * 0.5;
    this.ai.group.position.z = -1.18 + this._aiLunge * 0.5;
    // дыхание
    this.player.parts.torso.position.y = 1.02 + Math.sin(t * 2.1) * 0.012;
    this.ai.parts.torso.position.y = 1.02 + Math.sin(t * 2.4 + 1) * 0.012;

    // ---- индикаторы ----
    const ind = this.indicators;
    // стрелка телеграфа
    if (stage === 'telegraph' && snap.telegraph) {
      ind.arrow.visible = true;
      const a = zoneAngle(snap.telegraph.direction);
      ind.arrow.rotation.y = -a;
      const pulse = 0.75 + Math.sin(t * (10 - snap.telegraph.telegraphMs / 130)) * 0.25; // короче замах — чаще пульс
      ind.arrow.children.forEach((m) => { m.material.color.setHex(0xffc53d); m.material.opacity = pulse; });
    } else ind.arrow.visible = false;

    // пульс уязвимости
    if (inParry && snap.reveal) {
      ind.vuln.visible = true;
      const anchor = ZONE_ANCHOR[snap.reveal.vulnerability];
      ind.vuln.position.set(anchor[0], anchor[1], anchor[2] - 1.18);
      const pu = 1 + Math.sin(t * 8) * 0.35;
      ind.vuln.scale.setScalar(pu);
    } else ind.vuln.visible = false;

    // кольцо направлений
    if ((stage === 'direction' || stage === 'reveal') && snap.reveal) {
      ind.zoneRing.visible = true;
      for (const z of ZONE_LIST) {
        const cone = ind.zoneCones[z];
        const isVuln = z === snap.reveal.vulnerability;
        cone.material.color.setHex(isVuln ? 0x46ff9e : 0x35543f);
      }
      if (stage === 'direction' && snap.counter && snap.counter.zone) {
        ind.zoneCones[snap.counter.zone].material.color.setHex(0xffffff);
      }
    } else ind.zoneRing.visible = false;

    // целик (стадия точности)
    if (stage === 'precision' && snap.counter) {
      ind.reticle.visible = true;
      const anchor = ZONE_ANCHOR[snap.reveal.vulnerability];
      ind.reticle.position.set(anchor[0], anchor[1] - 1.18 + 0.6, anchor[2] - 1.18);
      const pos = this._precisionPos(snap, vtick);
      ind.retMarker.position.set(pos * 0.34, 0, 0);
      ind.retMarker.material.color.setHex(Math.abs(pos) <= snap.counter.centerRadius ? 0x46ff9e : 0xffd24d);
    } else ind.reticle.visible = false;

    // вспышка контакта/удара
    if (contactAgeMs < hitStopMs || strikeAgeMs < hitStopMs) {
      ind.spark.visible = true;
      ind.spark.material.opacity = 0.85 * (1 - Math.min(contactAgeMs, strikeAgeMs) / hitStopMs);
      const at = strikeAgeMs < contactAgeMs ? -1.18 : 1.18;
      ind.spark.position.set(0, 1.35, at);
      ind.spark.scale.setScalar(0.6 + (1 - ind.spark.material.opacity) * 0.8);
    } else ind.spark.visible = false;

    // тонировка сцены по стадии (цвет-код, ГДД 11)
    const color = new THREE.Color(STAGE_COLORS[stage] || '#8fa3bf');
    const k = stage === 'window' ? 0.16 : inParry ? 0.12 : 0.10;
    this.scene.background.lerp(new THREE.Color(0x11141a).lerp(color, k), 0.08);
    this.scene.fog.color.copy(this.scene.background);

    this.three.render(this.scene, this.camera);
  }

  _powerP(snap, vtick) {
    const st = snap.stage;
    return clamp01((vtick - st.startTick) / Math.max(1, st.durTicks));
  }

  _precisionPos(snap, vtick) {
    const st = snap.stage;
    const d = vtick - st.startTick;
    return Math.sin((2 * Math.PI * d * TICK_MS) / snap.counter.periodMs);
  }
}
