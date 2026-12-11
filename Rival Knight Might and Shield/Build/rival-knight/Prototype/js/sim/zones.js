// 8 зон направлений (ГДД 5.3): система координат — вид игрока.
// N — сверху, S — снизу, E/W — бока, диагонали между ними. Символы, не числа.
export const ZONES = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];

export function oppositeZone(zone) {
  const i = ZONES.indexOf(zone);
  if (i < 0) throw new Error(`Неизвестная зона: ${zone}`);
  return ZONES[(i + 4) % 8];
}
