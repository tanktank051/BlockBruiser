export const colors = [
  "#00e5ff",
  "#9945ff",
  "#ff287f",
  "#00ffa3",
  "#ffe600",
  "#ff7628",
];
export const costs = [20, 45, 75, 100],
  names = ["ROTATE", "CUT", "LIGHTNING", "HAMMER"];
export type Piece = { cells: number[]; color: string; w: number; h: number };
export const range = (n: number) => Array.from({ length: n }, (_, i) => i);
export const X = (i: number) => i % 8,
  Y = (i: number) => Math.floor(i / 8);
function shape(cells: number[], color: string): Piece {
  const left = Math.min(...cells.map(X)),
    top = Math.min(...cells.map(Y));
  cells = cells.map((i) => i - left - top * 8).sort((a, b) => a - b);
  return {
    cells,
    color,
    w: Math.max(...cells.map(X)) + 1,
    h: Math.max(...cells.map(Y)) + 1,
  };
}
export function edit(p: Piece, cut = -1): Piece | null {
  if (cut < 0) {
    const q = shape(
      p.cells.map((i) => 8 * X(i) + p.h - 1 - Y(i)),
      p.color,
    );
    return String(q.cells) === String(p.cells) ? null : q;
  }
  const cells = p.cells.filter((i) => i !== cut);
  if (!cells.length || cells.length === p.cells.length) return null;
  const seen = new Set([cells[0]]);
  for (const i of seen)
    for (const j of cells)
      if (Math.abs(X(i) - X(j)) + Math.abs(Y(i) - Y(j)) === 1) seen.add(j);
  return seen.size === cells.length ? shape(cells, p.color) : null;
}
const catalog: [string, number, number, number][] = [
  ["1", 3, 4, 1],
  ["11", 4, 3, 2],
  ["111", 5, 0, 2],
  ["1111", 3, 5, 2],
  ["11111", 2, 4, 2],
  ["11/11", 7, 2, 1],
  ["111/111/111", 2, 1, 1],
  ["11/11/11", 3, 3, 2],
  ["10/11", 4, 1, 4],
  ["10/10/11", 3, 5, 4],
  ["01/01/11", 2, 0, 4],
  ["111/010", 3, 2, 4],
  ["110/011", 2, 4, 2],
  ["011/110", 2, 3, 2],
  ["110/111", 2, 1, 4],
];
const pool: Piece[] = [];
export const pieces = catalog.map(([mask, weight, color, n]) => {
  let p = shape(
    mask
      .split("/")
      .flatMap((row, y) =>
        [...row].flatMap((v, x) => (v === "1" ? [8 * y + x] : [])),
      ),
    colors[color],
  );
  const base = p;
  for (let i = 0; i < n; i++) {
    pool.push(...Array(weight).fill(p));
    if (i < n - 1) p = edit(p)!;
  }
  return base;
});
function deal(turn: number) {
  const opening = [
    [2, 4, 5],
    [2, 2, 1],
    [3, 2, 4],
  ][turn];
  if (opening) return opening.map((i) => pieces[i]);
  const pick = () => pool[Math.floor(Math.random() * pool.length)];
  const hand = [pick(), pick(), pick()];
  while (hand.every((p) => p === hand[0])) hand[2] = pick();
  return hand;
}
const grid = range(64),
  lines = range(16).map((i) =>
    range(8).map((j) => (i < 8 ? 8 * i + j : i - 8 + j * 8)),
  );
export function region(id: number, at: number, vertical = false) {
  if (id === 2) return lines[vertical ? X(at) + 8 : Y(at)];
  const clamp = (v: number) => Math.max(1, Math.min(6, v));
  const center = clamp(X(at)) + 8 * clamp(Y(at));
  return [-9, -8, -7, -1, 0, 1, 7, 8, 9].map((n) => center + n);
}
export function fits(b: string[], p: Piece, i: number) {
  return (
    i >= 0 &&
    X(i) + p.w <= 8 &&
    Y(i) + p.h <= 8 &&
    p.cells.every((j) => !b[i + j])
  );
}
function movable(b: string[], p: Piece) {
  return grid.some((i) => fits(b, p, i));
}
// A rescue path only needs to modify the shape it eventually places.
function rescue(
  board: string[],
  p: Piece,
  budget: number,
  first: number,
  seen = new Set<string>(),
): boolean {
  if (first < 0 && movable(board, p)) return true;
  if (budget < 20) return false;
  const key = first + "|" + budget + "|" + p.cells + "|" + board.join(",");
  if (seen.has(key)) return false;
  seen.add(key);
  for (const id of [0, 1, 2, 3]) {
    const left = budget - costs[id];
    if (left < 0 || (first >= 0 && id !== first)) continue;
    if (id < 2) {
      for (const cell of id ? p.cells : [-1]) {
        const q = edit(p, cell);
        if (q && rescue(board, q, left, -1, seen)) return true;
      }
    } else {
      for (const group of id === 2
        ? lines
        : grid
            .filter((i) => X(i) > 0 && X(i) < 7 && Y(i) > 0 && Y(i) < 7)
            .map((i) => region(3, i))) {
        if (!group.some((i) => board[i])) continue;
        const next = board.slice();
        group.forEach((i) => (next[i] = ""));
        if (rescue(next, p, left, -1, seen)) return true;
      }
    }
  }
  return false;
}
export class Run {
  board: string[] = Array(64).fill("");
  turn = 0;
  hand: (Piece | null)[] = deal(0);
  score = 0;
  energy = 0;
  combo = 0;
  safe = 0;
  streak = 0;
  bestCombo = 0;
  longest = 0;
  earned = 0;
  used = 0;
  destroyed = 0;
  cleared = 0;
  revived = false;
  over = false;
  rescues: number[] = [];
  evaluate() {
    this.rescues = [];
    this.over = false;
    if (this.hand.some((p) => p && movable(this.board, p))) return;
    this.rescues = range(4).filter((id) =>
      this.hand.some((p) => p && rescue(this.board, p, this.energy, id)),
    );
    this.over = !this.rescues.length;
  }
  preview(p: Piece, i: number) {
    if (!fits(this.board, p, i)) return null;
    const b = this.board.slice();
    p.cells.forEach((j) => (b[i + j] = p.color));
    const full = lines.filter((line) => line.every((j) => b[j]));
    return { b, count: full.length, cells: [...new Set(full.flat())] };
  }
  place(slot: number, i: number) {
    const p = this.hand[slot];
    if (!p || this.over || this.rescues.length) return;
    const result = this.preview(p, i);
    if (!result) return;
    const { b, count, cells } = result;
    this.board = b.slice();
    cells.forEach((j) => (this.board[j] = ""));
    this.destroyed += cells.length;
    this.cleared += count;
    let gain = 0;
    if (count) {
      this.combo = Math.min(5, this.combo + 1);
      this.safe = 2;
      this.streak++;
      this.bestCombo = Math.max(this.combo, this.bestCombo);
      this.longest = Math.max(this.longest, this.streak);
      gain = Math.min(
        100 - this.energy,
        ([0, 6, 15, 26, 40][count] ?? 40 + 14 * (count - 4)) +
          [0, 0, 1, 2, 3, 5][this.combo] +
          (this.board.some(Boolean) ? 0 : 14),
      );
      this.energy += gain;
      this.earned += gain;
    } else if (this.safe) this.safe--;
    else this.combo = this.streak = 0;
    const bonus = count * 100 * this.combo;
    this.score += p.cells.length + bonus;
    this.hand[slot] = null;
    if (!this.hand.some(Boolean)) this.hand = deal(++this.turn);
    this.evaluate();
    return { ...result, gain, bonus };
  }
  available(id: number) {
    return (
      !this.over &&
      this.energy >= costs[id] &&
      (!this.rescues.length || this.rescues.includes(id)) &&
      (id >= 2
        ? this.board.some(Boolean)
        : this.hand.some((p) => p && (id ? p.cells.length > 1 : edit(p))))
    );
  }
  cast(id: number, slot: number, cell: number, vertical = false) {
    if (!this.available(id)) return false;
    if (id < 2) {
      const p = this.hand[slot];
      if (!p || (id === 1 && cell < 0)) return false;
      const q = edit(p, id ? cell : -1);
      if (!q) return false;
      this.hand[slot] = q;
    } else {
      if (cell < 0 || cell >= 64) return false;
      const hit = region(id, cell, vertical).filter((i) => this.board[i]);
      if (!hit.length) return false;
      hit.forEach((i) => (this.board[i] = ""));
      this.destroyed += hit.length;
    }
    this.energy -= costs[id];
    this.used++;
    this.evaluate();
    return true;
  }
  revive() {
    if (this.revived || !this.over) return;
    let best: number[] = [];
    for (const p of this.hand)
      if (p) {
        const w = p.w > 3 ? p.w : p.h > 3 ? 2 : 3,
          h = p.h > 3 ? p.h : p.w > 3 ? 2 : 3;
        for (const i of grid)
          if (X(i) + w <= 8 && Y(i) + h <= 8) {
            const patch = range(h)
              .flatMap((y) => range(w).map((x) => i + x + y * 8))
              .filter((j) => this.board[j]);
            if (patch.length > best.length) best = patch;
          }
      }
    best.forEach((i) => (this.board[i] = ""));
    this.revived = true;
    this.combo = this.safe = this.streak = 0;
    this.evaluate();
    return best;
  }
}
export const goals = [27, 43, 21, 18];
export function lesson(id: number) {
  const g = new Run();
  const p = [pieces[2], pieces[2], edit(pieces[4])!, pieces[6]][id];
  g.hand = [p, null, null];
  g.energy = costs[id];
  const goal = goals[id],
    target = [edit(p)!, edit(p, 0)!, p, p][id];
  for (const i of grid) {
    const x = X(i),
      y = Y(i);
    let fill =
      (x + y) % 3 === 0 || (id === 0 ? x === 3 : y === (id === 1 ? 5 : 3));
    if (target.cells.includes(i - goal)) fill = false;
    if (id === 0 && [2, 4].includes(x) && y >= 3 && y <= 5) fill = true;
    if (id >= 2 && i === 25) fill = false;
    if (
      (id === 2 && [21, 29, 45, 53].includes(i)) ||
      (id === 3 && [18, 27, 36].includes(i))
    )
      fill = true;
    if (fill) g.board[i] = colors[(x + 2 * y) % 4];
  }
  return g;
}
