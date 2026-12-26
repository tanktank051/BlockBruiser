import test from "node:test";
import assert from "node:assert/strict";
import {
  Run,
  lesson,
  edit,
  pieces,
  goals,
  range,
  fits,
  region,
  costs,
  X,
  Y,
} from "./model.ts";

test("0.5.2 reference opening", () => {
  const g = new Run();
  const sequence = [0, 3, 8, 10, 13, 18, 20, 24, 27];
  sequence.forEach((at, i) => assert.ok(g.place(i % 3, at)));
  assert.deepEqual(
    [g.score, g.combo, g.energy, g.cleared, g.destroyed],
    [1032, 4, 72, 4, 32],
  );
});
test("practice requires the indicated rescue and placement", () => {
  for (let id = 0; id < 4; id++) {
    const g = lesson(id);
    assert.ok(!range(64).some((i) => fits(g.board, g.hand[0]!, i)));
    g.evaluate();
    assert.ok(g.rescues.includes(id));
    assert.ok(g.cast(id, 0, [0, 0, 29, 27][id], true));
    assert.equal(g.energy, 0);
    assert.ok(g.place(0, goals[id]));
  }
});
test("cross clears once per cell and advances combo once", () => {
  const g = new Run();
  g.hand[0] = pieces[0];
  for (let i = 1; i < 8; i++) g.board[i] = g.board[i * 8] = "red";
  const r = g.place(0, 0)!;
  assert.deepEqual(
    [r.cells.length, g.combo, g.energy, g.score],
    [15, 1, 29, 201],
  );
  assert.equal(g.place(0, 1), undefined);
  g.place(1, 0);
  g.place(2, 8);
  assert.equal(g.safe, 0);
  assert.equal(g.combo, 1);
  g.place(0, 32);
  assert.equal(g.combo, 0);
});
test("cut, rotation, invalid strikes cannot spend energy", () => {
  const g = new Run();
  g.energy = 100;
  assert.equal(edit(pieces[2], 1), null);
  assert.ok(!g.cast(0, 2, 0) && !g.cast(1, 0, 1) && !g.cast(3, 0, 0));
  assert.equal(g.energy, 100);
  assert.ok(g.cast(0, 0, 0) && g.cast(1, 0, 8 * 2));
  assert.deepEqual([g.energy, g.hand[0]?.h, g.used], [35, 2, 2]);
  assert.deepEqual(region(3, 63), [45, 46, 47, 53, 54, 55, 61, 62, 63]);
});
test("last stand, then one free revive", () => {
  const g = new Run();
  g.board = range(64).map((i) => (X(i) === Y(i) ? "" : "red"));
  g.hand = [pieces[5], null, null];
  g.energy = 75;
  g.evaluate();
  assert.ok(g.over);
  g.energy = 100;
  g.evaluate();
  assert.ok(g.rescues.includes(3));
  g.over = true;
  assert.ok(g.revive()?.length);
  assert.equal(g.energy, 100);
  assert.ok(!g.over);
  g.over = true;
  assert.equal(g.revive(), undefined);
});
test("random legal play always respects energy, preview, combo and bounds", () => {
  for (let n = 0; n < 20; n++) {
    const g = new Run();
    for (let move = 0; move < 200 && !g.over; move++) {
      if (g.rescues.length) break;
      const slot = g.hand.findIndex(
        (q) => q && range(64).some((i) => fits(g.board, q, i)),
      );
      assert.ok(slot >= 0);
      const q = g.hand[slot]!,
        i = range(64).find((i) => fits(g.board, q, i))!;
      const preview = g.preview(q, i)!;
      const r = g.place(slot, i)!;
      assert.deepEqual(r.cells, preview.cells);
      assert.ok(
        g.combo <= 5 &&
          g.energy <= 100 &&
          g.energy >= 0 &&
          g.board.length === 64,
      );
      for (const id of g.rescues) assert.ok(g.energy >= costs[id]);
    }
  }
});
