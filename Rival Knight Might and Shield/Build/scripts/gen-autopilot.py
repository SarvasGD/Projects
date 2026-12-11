#!/usr/bin/env python3
# Генератор config/autopilot.json (ТЗ-1): синтетический игрок автопрогона.
# Скрипт-инструмент разработчика; артефакт — сам JSON в Prototype/config/.
import json
import os

D = "/home/z/my-project/rival-knight/Prototype/config"

reaction = lambda action, anchor, off: {"action": action, "anchor": anchor, "offsetMs": off}

counter_ideal = {"direction": "match", "power": "ideal", "precision": "center"}
counter_closed = {"direction": "opposite", "power": "good", "precision": "center"}

# Раунды 1 и 3 — агрессивные: парирование раскрытий (соседние позиции 1/2 и 3/4
# с parryOnReveal накрывают обе чётности телеграфов), раунд 2 — пассивный.
aggressive = [
    {"id": "block_early", "reaction": reaction("shield", "windowStart", 110)},
    {"id": "parry_showcase", "parryOnReveal": True,
     "reaction": reaction("shield", "windowStart", 110), "counter": counter_ideal},
    {"id": "parry_showcase_alt", "parryOnReveal": True,
     "reaction": reaction("dodge", "windowStart", 40), "counter": counter_ideal},
    {"id": "parry_closed", "parryOnReveal": True,
     "reaction": reaction("shield", "windowFraction", 0.5), "counter": counter_closed},
    {"id": "parry_closed_alt", "parryOnReveal": True,
     "reaction": reaction("shield", "windowStart", 150), "counter": counter_closed},
    {"id": "fail_window", "reaction": reaction("none", "windowStart", 0)},
    {"id": "dodge_perfect", "reaction": reaction("dodge", "windowStart", 40)},
    {"id": "trade_hit", "reaction": reaction("sword", "windowStart", 120)},
]

passive = [
    {"id": "block_early", "reaction": reaction("shield", "windowStart", 110)},
    {"id": "dodge_late", "reaction": reaction("dodge", "windowStart", 200)},
    {"id": "fail_window", "reaction": reaction("none", "windowStart", 0)},
    {"id": "block_late", "reaction": reaction("shield", "windowStart", 150)},
    {"id": "fail_window2", "reaction": reaction("none", "windowStart", 0)},
    {"id": "trade_hit", "reaction": reaction("sword", "windowStart", 120)},
    {"id": "block_early2", "reaction": reaction("shield", "windowStart", 110)},
    {"id": "fail_window3", "reaction": reaction("none", "windowStart", 0)},
]

cfg = {
    "$comment": (
        "ТЗ-1 §2 п.9: автопрогон полного боя. Конфиг ТЕСТОВОГО ИНСТРУМЕНТА "
        "(синтетический игрок), не баланса: все действия идут через общий слой "
        "ввода — путь один для скрипта и для живых пальцев. cycleByRound — "
        "сценарий по раундам: 1 и 3 агрессивные (парирование раскрытий, "
        "контрудары, тай-брейк), 2 пассивный — полный бой гарантированно "
        "показывает все 6 исходов контакта, весь блок парирования и тай-брейк "
        "50/50. Флаг parryOnReveal: парировать только телеграфы из ритма "
        "раскрытия ИИ (каждый revealAfterEvery-й, ai.json); соседние позиции "
        "1/2 и 3/4 с parryOnReveal накрывают обе чётности телеграфов. Якоря "
        "реакций: windowStart / windowEnd (offsetMs — смещение) / "
        "windowFraction (offsetMs — доля окна). Направление: match — в "
        "уязвимую зону, opposite — в закрытую."
    ),
    "powerStopAt": {"weak": 0.18, "good": 0.45, "ideal": 0.7, "over": 0.9},
    "precisionRelease": {
        "center": {"minDelayFrac": 0.55, "radiusFrac": 0.6},
        "edge": {"minDelayFrac": 0.5},
    },
    "parryAnchorOffsetTailFrac": 0.5,
    "dodgeFallbackWhenCooldown": reaction("shield", "windowStart", 120),
    "counterDefault": counter_ideal,
    "cycleByRound": {"1": aggressive, "2": passive, "3": aggressive},
}

out = os.path.join(D, "autopilot.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(cfg, f, ensure_ascii=False, indent=2)
    f.write("\n")

# самопроверка: ключевые поля на месте
with open(out, encoding="utf-8") as f:
    check = json.load(f)
assert len(check["cycleByRound"]["1"]) == 8
assert all("reaction" in b and "action" in b["reaction"] and "anchor" in b["reaction"] and "offsetMs" in b["reaction"] for r in ("1", "2", "3") for b in check["cycleByRound"][r])
assert all(("counter" not in b) or ("direction" in b["counter"] and "power" in b["counter"] and "precision" in b["counter"]) for r in ("1", "2", "3") for b in check["cycleByRound"][r])
print("OK: autopilot.json перегенерирован и валиден")
