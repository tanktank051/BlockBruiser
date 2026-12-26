import Phaser from "phaser";
import {
  Run,
  range,
  region,
  edit,
  goals,
  lesson,
  X,
  Y,
  names,
  costs,
} from "./model.ts";
import {
  Painter,
  cyan,
  white,
  gold,
  pink,
  mint,
  muted,
  accents,
  comboColors,
  clamp,
} from "./art.ts";
import { profile, restore, save, cue } from "./profile.ts";
type Ptr = Phaser.Input.Pointer;
const transparent = "#00000000";
class Bruiser extends Phaser.Scene {
  g = new Run();
  saved?: Run;
  step = 0;
  next = 0;
  paused = false;
  offer = false;
  record = false;
  mode = -1;
  slot = -1;
  cut = -1;
  aim = 36;
  vertical = false;
  aiming = false;
  armed = false;
  pressX = 0;
  pressY = 0;
  lastPet = 0;
  flightTween?: Phaser.Tweens.Tween;
  drag = -1;
  owner = -1;
  at = -1;
  mx = 0;
  my = 0;
  dx = 0;
  dy = 0;
  tilt = 0;
  mobile = false;
  u = 76;
  ox = 70;
  oy = 56;
  px = 736;
  py = 22;
  w = 486;
  ty = 310;
  scaleUI = 1;
  left = 0;
  top = 0;
  W = 1280;
  H = 720;
  p!: Painter;
  face!: Painter;
  bru!: Phaser.GameObjects.Image;
  layer!: Phaser.GameObjects.Image;
  timeNow = 0;
  started = 0;
  awake = 0;
  flight = 0;
  emotion = "";
  until = 0;
  taps = 0;
  lastTap = -2;
  castUntil = 0;
  bx = 0;
  by = 0;
  tx = 0;
  tyEye = 0;
  note = "";
  noteUntil = 0;
  hits: { x: number; y: number; w: number; h: number; fn: () => void }[] = [];
  create() {
    const tex = this.textures.createCanvas("screen", 1280, 720)!;
    this.p = new Painter(tex.context);
    this.layer = this.add.image(0, 0, "screen").setOrigin(0);
    this.face = new Painter(
      this.textures.createCanvas("bru", 180, 180)!.context,
    );
    this.bru = this.add.image(0, 0, "bru").setDepth(10);
    this.scale.on("resize", () => this.layout());
    this.layout();
    this.input.mouse?.disableContextMenu();
    this.input.on("pointerdown", (p: Ptr) => this.down(p));
    this.input.on("pointermove", (p: Ptr) => this.move(p));
    this.input.on("pointerup", (p: Ptr) => {
      this.aiming = false;
      if (this.drag >= 0 && this.owner === p.id) {
        this.move(p);
        this.drop();
      }
    });
    this.input.on("pointerupoutside", () => this.cancel());
    this.game.events.on("blur", () => this.cancel());
    this.input.keyboard!.on("keydown", (e: KeyboardEvent) => {
      if (
        [
          "Space",
          "Tab",
          "ArrowUp",
          "ArrowDown",
          "ArrowLeft",
          "ArrowRight",
        ].includes(e.code)
      )
        e.preventDefault();
      if (!e.repeat || e.code.startsWith("Arrow")) this.key(e.code);
    });
  }
  layout() {
    const { width, height } = this.scale;
    const m = (this.mobile = width / height < 1.28);
    this.W = m ? 640 : 1280;
    this.H = m ? 1320 : 720;
    this.scaleUI = Math.min(width / this.W, height / this.H);
    this.left = (width - this.W * this.scaleUI) / 2;
    this.top = (height - this.H * this.scaleUI) / 2;
    this.u = m ? 70 : 76;
    this.ox = m ? 40 : 70;
    this.oy = m ? 322 : 56;
    this.px = m ? 40 : 736;
    this.py = m ? 34 : 22;
    this.w = m ? 560 : 486;
    this.ty = m ? 926 : 310;
    const tex = this.layer.texture as Phaser.Textures.CanvasTexture;
    tex.setSize(this.W, this.H);
    this.layer
      .setTexture("screen")
      .setPosition(this.left, this.top)
      .setScale(this.scaleUI);
    this.flightTween?.stop();
    this.bx = this.ox + this.u * 6;
    this.by = this.oy + this.u * 1.9;
    this.flight = this.timeNow + 6;
    this.cancel();
  }
  cancel() {
    this.drag = this.mode = this.slot = this.cut = -1;
    this.aiming = this.vertical = false;
    this.aim = 36;
    this.tilt = 0;
  }
  reset() {
    this.g = new Run();
    this.record = this.offer = false;
    this.started = this.timeNow;
    this.note = "";
    this.cancel();
    this.layout();
    cue(392, 494, 659);
  }
  practice(n = 0) {
    this.saved ??= this.g;
    this.paused = this.offer = false;
    this.next = 0;
    this.step = n;
    this.g = lesson(n);
    this.cancel();
    profile.practice_seen = true;
    save();
  }
  leave() {
    if (this.saved) this.g = this.saved;
    this.saved = undefined;
    this.next = 0;
    this.paused = false;
    this.cancel();
    this.layout();
  }
  revive() {
    const old = this.g.board.slice();
    const cells = this.g.revive();
    if (cells) {
      this.burst(cells, old);
      this.react("happy");
      cue(523, 659, 784, 1047);
    }
  }
  react(face: string, duration = 1) {
    this.emotion = face;
    this.until = this.timeNow + duration;
  }
  select(i: number) {
    if (i === this.mode) return this.cancel();
    if (!this.g.available(i) || (this.saved && i !== this.step))
      return cue(180);
    this.cancel();
    this.mode = i;
    cue(500);
  }
  pick(i: number, owner = -1) {
    const p = this.g.hand[i];
    if (!p || this.next) return;
    if (this.mode >= 0) {
      if (this.mode < 2) {
        if (
          (this.mode === 0 && !edit(p)) ||
          (this.mode === 1 && p.cells.length < 2)
        )
          return cue(180);
        this.slot = i;
        this.cut = -1;
        this.aim = p.cells[0];
        if (!this.mode) this.confirm();
      }
      return;
    }
    if (this.g.rescues.length || (this.saved && !this.g.used)) return;
    this.drag = i;
    this.owner = owner;
    this.at =
      owner < 0
        ? Math.floor((8 - p.w) / 2) + 8 * Math.floor((8 - p.h) / 2)
        : -1;
    this.dx = this.px + ((i + 0.5) * (this.w + 12)) / 3 - 6;
    this.dy = this.ty + 78;
    cue(460, 810);
  }
  correct() {
    if (!this.saved || this.mode < 2) return true;
    const r = region(this.mode, this.aim, this.vertical);
    return this.g.hand[0]!.cells.every((j) => r.includes(j + goals[this.step]));
  }
  confirm() {
    const id = this.mode,
      g = this.g,
      old = g.board.slice();
    if (
      !this.correct() ||
      !g.cast(id, this.slot, id === 1 ? this.cut : this.aim, this.vertical)
    ) {
      this.react("sad", 0.45);
      return cue(180);
    }
    const cells = range(64).filter((i) => old[i] && !g.board[i]);
    this.burst(cells, old);
    if (id >= 2) {
      const hit = region(id, this.aim, this.vertical);
      const [x0, y0] = this.center(hit[0]),
        [x1, y1] = this.center(hit[hit.length - 1]);
      const flash = this.add
        .rectangle(
          this.left + ((x0 + x1) / 2) * this.scaleUI,
          this.top + ((y0 + y1) / 2) * this.scaleUI,
          (x1 - x0 + this.u) * this.scaleUI,
          (y1 - y0 + this.u) * this.scaleUI,
          id === 2 ? 0xffef76 : 0xff8234,
          0.75,
        )
        .setDepth(3);
      this.tweens.add({
        targets: flash,
        alpha: 0,
        scaleX: id === 3 ? 1.35 : 1,
        scaleY: id === 3 ? 1.35 : 1,
        duration: 380,
        onComplete: () => flash.destroy(),
      });
    }
    this.react("happy");
    cue(196, 392, 784);
    const target =
      id < 2
        ? [this.px + ((this.slot + 0.5) * (this.w + 12)) / 3, this.ty]
        : this.center(this.aim);
    this.fly(target[0], target[1], 280);
    this.castUntil = this.timeNow + 0.48;
    this.flight = this.timeNow + 0.55;
    this.cancel();
  }
  center(i: number) {
    return [this.ox + (X(i) + 0.5) * this.u, this.oy + (Y(i) + 0.5) * this.u];
  }
  burst(cells: number[], board: string[]) {
    if (cells.length >= 8) this.cameras.main.shake(150, 0.004);
    for (const j of cells) {
      const [x, y] = this.center(j);
      for (let k = 0; k < 4; k++) {
        const a = this.add
          .rectangle(
            this.left + x * this.scaleUI,
            this.top + y * this.scaleUI,
            10 * this.scaleUI,
            14 * this.scaleUI,
            parseInt(board[j].slice(1), 16),
          )
          .setDepth(4);
        this.tweens.add({
          targets: a,
          x: a.x + (Math.random() - 0.5) * 210 * this.scaleUI,
          y: a.y + (Math.random() - 0.65) * 220 * this.scaleUI,
          angle: 320,
          alpha: 0,
          duration: 540,
          onComplete: () => a.destroy(),
        });
      }
    }
  }
  drop() {
    const g = this.g,
      i = this.at;
    const r =
      this.saved && i !== goals[this.step] ? undefined : g.place(this.drag, i);
    this.cancel();
    if (!r) {
      cue(220, 146);
      this.react("sad", 0.5);
      return;
    }
    this.burst(r.cells, r.b);
    if (this.saved) {
      this.next = this.timeNow + 1.15;
      g.hand.fill(null);
      g.rescues = [];
      g.over = false;
    } else {
      this.offer =
        !!r.count && !profile.practice_seen && !g.over && !g.rescues.length;
      if (this.offer) profile.practice_seen = true;
      if (r.count && !profile.introduced) {
        profile.introduced = true;
        this.note = "+" + r.gain + " energy! Clear again to build a combo.";
        this.noteUntil = this.timeNow + 5;
      }
      if (g.score > profile.best) {
        if (!this.record) this.react("star");
        this.record = true;
        profile.best = g.score;
      }
      save();
    }
    if (r.count) {
      if (r.gain > 0)
        for (const i of r.cells.slice(0, 12)) {
          const [sx, sy] = this.center(i);
          const orb = this.add
            .circle(
              this.left + sx * this.scaleUI,
              this.top + sy * this.scaleUI,
              5 * this.scaleUI,
              0x00ffa3,
            )
            .setDepth(3);
          this.tweens.add({
            targets: orb,
            x:
              this.left +
              (this.px + 96 + ((this.w - 210) * g.energy) / 100) * this.scaleUI,
            y: this.top + (this.ty + 184) * this.scaleUI,
            duration: 450 + Math.random() * 250,
            ease: "Sine.easeIn",
            onComplete: () => orb.destroy(),
          });
        }
      const [x, y] = this.center(r.cells[Math.floor(r.cells.length / 2)]);
      const a = this.add
        .text(
          this.left + clamp(x, 150, this.W - 150) * this.scaleUI,
          this.top + Math.max(110, y) * this.scaleUI,
          "+" + r.bonus,
          {
            fontFamily: "Orbit",
            fontSize: 42 * this.scaleUI + "px",
            color: gold,
            stroke: "#090c21",
            strokeThickness: 6,
          },
        )
        .setOrigin(0.5)
        .setDepth(5);
      this.tweens.add({
        targets: a,
        y: a.y - 70 * this.scaleUI,
        alpha: 0,
        duration: 900,
        onComplete: () => a.destroy(),
      });
      this.react(r.count >= 3 ? "star" : "happy");
      cue(...[392, 587, 784, 1175, 1568].slice(0, g.combo + 1));
    } else cue(112, 285);
    if (g.over) cue(330, 294, 220, 147);
  }
  loc(p: Ptr) {
    return [(p.x - this.left) / this.scaleUI, (p.y - this.top) / this.scaleUI];
  }
  cell(x: number, y: number) {
    const a = Math.floor((x - this.ox) / this.u),
      b = Math.floor((y - this.oy) / this.u);
    return a >= 0 && a < 8 && b >= 0 && b < 8 ? a + b * 8 : -1;
  }
  down(p: Ptr) {
    this.awake = this.timeNow;
    if (p.rightButtonDown()) return this.cancel();
    if (this.drag >= 0) return;
    const [x, y] = this.loc(p);
    for (const b of [...this.hits].reverse())
      if (x >= b.x && x <= b.x + b.w && y >= b.y && y <= b.y + b.h) {
        b.fn();
        return;
      }
    if (this.paused || this.g.over || this.next) return;
    if (this.mode >= 2 && this.cell(x, y) >= 0) {
      this.aiming = true;
      this.aim = this.cell(x, y);
      return;
    }
    if (
      y >= this.ty &&
      y < this.ty + 156 &&
      x >= this.px &&
      x < this.px + this.w &&
      this.slot < 0
    ) {
      this.armed = !p.wasTouch;
      this.pressX = x;
      this.pressY = y;
      this.pick(Math.floor(((x - this.px) * 3) / (this.w + 12)), p.id);
      this.move(p);
      return;
    }
    if (Math.hypot(x - this.bx, y - this.by) < 66) {
      this.taps = this.timeNow - this.lastTap < 0.6 ? this.taps + 1 : 1;
      this.lastTap = this.timeNow;
      this.react(this.taps >= 3 ? "angry" : "love");
    }
  }
  move(p: Ptr) {
    this.awake = this.timeNow;
    const [x, y] = this.loc(p);
    if (
      !p.isDown &&
      Math.hypot(x - this.bx, y - this.by) < 52 &&
      this.timeNow - this.lastPet > 0.8
    ) {
      this.react("love", 0.75);
      this.lastPet = this.timeNow;
    }
    if (!p.wasTouch || this.drag >= 0) {
      this.tx = x;
      this.tyEye = y;
    }
    if (this.aiming && this.cell(x, y) >= 0) this.aim = this.cell(x, y);
    if (this.drag < 0 || this.owner !== p.id) return;
    if (
      !this.armed &&
      Math.hypot(x - this.pressX, y - this.pressY) < this.u * 0.22
    ) {
      this.mx = x;
      this.my = y;
      this.at = -1;
      return;
    }
    this.armed = true;
    const q = this.g.hand[this.drag]!;
    this.mx = x;
    this.my = y - (p.wasTouch ? (q.h / 2 + 0.85) * this.u : 0);
    let a = (x - this.ox) / this.u - q.w / 2,
      b = (this.my - this.oy) / this.u - q.h / 2;
    if (p.wasTouch) {
      if (a > -0.72 && a < 8 - q.w + 0.72) a = clamp(a, 0, 8 - q.w);
      if (b > -0.72 && b < 8 - q.h + 0.72) b = clamp(b, 0, 8 - q.h);
    }
    if (this.at >= 0) {
      if (Math.abs(a - X(this.at)) < 0.56) a = X(this.at);
      if (Math.abs(b - Y(this.at)) < 0.56) b = Y(this.at);
    }
    a = Math.round(a);
    b = Math.round(b);
    this.at = a < 0 || b < 0 || a + q.w > 8 || b + q.h > 8 ? -1 : a + b * 8;
  }
  key(k: string) {
    this.awake = this.timeNow;
    if (this.next) return;
    if (k === "Escape") {
      if (this.mode >= 0 || this.drag >= 0) this.cancel();
      else if (this.saved) this.leave();
      else if (!this.g.over) this.paused = !this.paused;
      return;
    }
    if (this.g.over) {
      if (k === "Enter") this.reset();
      if (k === "KeyR") this.revive();
      return;
    }
    if (k === "KeyT" && !this.saved) return this.practice();
    if (this.paused) {
      if (k === "Enter") this.paused = false;
      return;
    }
    if (k === "KeyX" && this.g.rescues.length && this.mode < 0) {
      this.g.over = true;
      return;
    }
    const id = ["KeyQ", "KeyW", "KeyE", "KeyR"].indexOf(k);
    if (id >= 0 && this.drag < 0) return this.select(id);
    if (/^Digit[123]$/.test(k) && this.drag < 0 && this.slot < 0)
      return this.pick(+k[5] - 1);
    if (this.mode === 2 && k === "Tab") this.vertical = !this.vertical;
    if (this.drag >= 0 && this.owner >= 0) return;
    if (k === "Enter" || k === "Space") {
      if (this.drag >= 0) return this.drop();
      if (this.slot >= 0 && k === "Space") this.cut = this.aim;
      else if (this.mode >= 2 || this.slot >= 0) this.confirm();
    }
    const dx = +(k === "ArrowRight") - +(k === "ArrowLeft"),
      dy = +(k === "ArrowDown") - +(k === "ArrowUp");
    if (!dx && !dy) return;
    if (this.drag >= 0) {
      const p = this.g.hand[this.drag]!;
      this.at =
        clamp(X(this.at) + dx, 0, 8 - p.w) +
        8 * clamp(Y(this.at) + dy, 0, 8 - p.h);
    } else {
      const next =
        clamp(X(this.aim) + dx, 0, 7) + 8 * clamp(Y(this.aim) + dy, 0, 7);
      if (this.slot < 0 || this.g.hand[this.slot]!.cells.includes(next))
        this.aim = next;
    }
  }

  button(
    x: number,
    y: number,
    w: number,
    h: number,
    text: string,
    fn: () => void,
    color = cyan,
    size = 26,
  ) {
    this.hits.push({ x, y, w, h, fn });
    this.p.box(x, y, w, h, "#14223f", color);
    this.p.label(text, x + w / 2, y + h / 2, size, color, w - 15, true);
  }
  hud() {
    const { p, g, px: x, py: y, w, ty: t, mobile: m } = this,
      c = p.c;
    const top = y + (m ? 84 : 96),
      mid = x + w / 2,
      accent = comboColors[g.combo];
    c.save();
    c.translate(x, y);
    c.transform(1, 0, -0.1, 1, 6, 0);
    p.label("BLOCK", m ? 78 : 147, m ? 34 : 20, 40, white, 156, true);
    p.label(
      "BRUISER",
      m ? 272 : 150,
      m ? 34 : 65,
      m ? 40 : 51,
      cyan,
      m ? 205 : 296,
      true,
    );
    if (!m)
      for (const side of [-1, 1])
        for (let i = 0; i < 3; i++)
          p.line(
            148 + side * 87,
            12 + i * 8,
            148 + side * (135 - i * 8),
            12 + i * 8,
            "#a966ff",
            4,
          );
    c.restore();
    this.button(
      x + w - 162,
      y + 6,
      72,
      66,
      "Ⅱ",
      () => {
        this.cancel();
        this.paused = true;
      },
      white,
    );
    this.button(
      x + w - 72,
      y + 6,
      72,
      66,
      profile.sound ? "◖))" : "×",
      () => {
        profile.sound = !profile.sound;
        save();
        cue(460);
      },
      white,
    );
    if (!this.saved) {
      for (let i = 0; i < 2; i++) {
        const a = x + i * (w / 2 + 7),
          b = w / 2 - 7;
        p.box(a, top, b, 93, "#101831", "#30416a");
        if (i && this.offer && this.mode < 0) {
          this.button(a, top, b, 93, "", () => this.practice());
          p.label("LEARN POWERS", a + b / 2, top + 31, 23, cyan, b - 20, true);
          p.label("Try 4 puzzles", a + b / 2, top + 64, 24);
        } else {
          p.label(
            i ? "♛ BEST" : "SCORE",
            a + b / 2,
            top + 21,
            23,
            i ? gold : cyan,
          );
          p.label(
            i ? profile.best : g.score,
            a + b / 2,
            top + 63,
            42,
            white,
            b - 18,
            true,
          );
        }
      }
      const sy = top + 105;
      p.box(x, sy, w, 70, "#101831", accent);
      p.label(
        g.combo ? "×" + g.combo : "—",
        x + 46,
        sy + 33,
        31,
        accent,
        72,
        true,
      );
      p.line(x + 91, sy + 12, x + 91, sy + 56, "#384974", 2);
      p.label(
        ["COMBO", "GOOD", "GREAT", "SMASH", "BRUTAL", "BRUISER"][g.combo],
        x + 180,
        sy + 34,
        24,
        accent,
        155,
        true,
      );
      p.label(
        g.combo && !g.safe ? "LAST CHANCE" : "SAFE MOVES",
        x + w - 133,
        sy + 34,
        20,
        muted,
        110,
      );
      for (let i = 0; i < 2; i++)
        p.label(
          g.safe > i ? "◆" : "◇",
          x + w - 54 + i * 27,
          sy + 34,
          24,
          accent,
        );
      if (g.combo)
        p.box(x + 8, sy + 61, ((w - 16) * g.combo) / 5, 5, accent, "", 2);
    } else this.instructions(top);
    for (let i = 0; i < 3; i++) {
      const a = x + (i * (w + 12)) / 3,
        b = (w + 12) / 3 - 12,
        q = g.hand[i];
      const lit =
        q &&
        (this.mode === 0 ? edit(q) : this.mode === 1 && q.cells.length > 1);
      p.box(a, t, b, 156, "#0e162e", lit ? accents[this.mode] : "#30416a");
      if (!m) p.label(i + 1, a + 17, t + 17, 18, muted);
      if (q && i !== this.drag)
        p.piece(q, a + b / 2, t + 78, Math.min(39, 125 / Math.max(q.w, q.h)));
    }
    p.label("ENERGY", x + 40, t + 184, 21, mint, 80, true);
    p.box(x + 96, t + 177, w - 210, 14, "#1c2a4d", "#31406a", 7);
    if (g.energy)
      p.box(
        x + 96,
        t + 177,
        ((w - 210) * g.energy) / 100,
        14,
        g.energy === 100 ? gold : mint,
        "",
        7,
      );
    p.label(g.energy + " / 100", x + w - 53, t + 184, 22, white, 100, true);
    for (let i = 0; i < 4; i++) {
      const a = x + (i * (w + 10)) / 4,
        b = (w + 10) / 4 - 10,
        active = g.available(i) && (!this.saved || this.step === i);
      const color = active ? accents[i] : "#8291b3";
      this.button(
        a,
        t + 213,
        b,
        108,
        "",
        () => this.select(i),
        active ? color : "#31416a",
      );
      if (this.mode === i || (this.saved && this.step === i && !g.used))
        p.box(a + 4, t + 217, b - 8, 100, color + "32", white);
      p.label(["↻", "✂", "ϟ", "⚒"][i], a + b / 2, t + 242, 36, color);
      p.label(names[i], a + b / 2, t + 273, 20, color, b - 5);
      p.label(costs[i], a + b / 2, t + 298, 22);
      if (!m) p.label("QWER"[i], a + 14, t + 228, 16, muted);
    }
    if (this.mode >= 2) {
      p.box(x, t, w, 156, "#101931", accents[this.mode]);
      p.label(
        region(this.mode, this.aim, this.vertical).filter((i) => g.board[i])
          .length + " BLOCKS",
        x + w / 4,
        t + 39,
        27,
        accents[this.mode],
      );
      if (this.mode === 2)
        this.button(
          mid + 6,
          t + 8,
          w / 2 - 16,
          58,
          this.vertical ? "COLUMN" : "ROW",
          () => (this.vertical = !this.vertical),
          gold,
          22,
        );
      this.actions(mid, t + 111);
    } else if (this.mode >= 0 && this.slot < 0)
      p.label("Select a piece  •  Tap again to cancel", mid, t + 343, 22);
  }
  actions(x: number, y: number) {
    this.button(
      x - 224,
      y - 33,
      212,
      66,
      "CANCEL",
      () => this.cancel(),
      muted,
      22,
    );
    this.button(
      x + 12,
      y - 33,
      212,
      66,
      "CONFIRM",
      () => this.confirm(),
      this.correct() ? accents[this.mode] : muted,
      22,
    );
  }
  instructions(top: number) {
    const { p, step: i, px: x, w, g } = this,
      color = accents[i];
    p.box(x, top, w, 176, "#101a35", color);
    p.label(
      i + 1 + " / 4   " + names[i],
      x + w / 2 - 16,
      top + 30,
      26,
      color,
      w - 202,
      true,
    );
    p.label(
      "Practice energy • " + costs[i],
      x + w / 2 - 16,
      top + 65,
      22,
      muted,
    );
    this.button(
      x + w - 110,
      top + 9,
      100,
      70,
      "EXIT",
      () => this.leave(),
      white,
      20,
    );
    p.label(
      [
        "Turn the bar to fill the column.",
        "Trim the bar to fit two spaces.",
        "Clear a column for the long bar.",
        "Make room for the big square.",
      ][i],
      x + w / 2,
      top + 104,
      25,
      white,
      w - 22,
    );
    const msg = this.next
      ? "Great! " + (i === 3 ? "Back to your game." : "Next puzzle...")
      : g.used
        ? "Place the piece in the outline."
        : this.mode < 0
          ? "Choose " + names[i]
          : i < 2 && this.slot < 0
            ? "Select the bar in slot 1."
            : i === 1 && ![0, 2].includes(this.cut)
              ? "Mark either end of the bar."
              : i === 2 && !this.vertical
                ? "Switch ROW to COLUMN."
                : !this.correct()
                  ? "Aim at the outlined area."
                  : "Confirm to use " + names[i] + ".";
    p.label(msg, x + w / 2, top + 143, 29, color, w - 22);
  }
  guides() {
    const { p, u, g, ox, oy } = this;
    const draw = (at: number, w: number, h: number, t: string) =>
      p.box(
        ox + X(at) * u + 4,
        oy + Y(at) * u + 4,
        w * u - 8,
        h * u - 8,
        t + "20",
        t,
        8,
        3,
      );
    if (this.saved) {
      if (!this.next)
        draw(
          goals[this.step],
          [1, 2, 1, 3][this.step],
          [3, 1, 5, 3][this.step],
          white,
        );
      return;
    }
    if (this.mode >= 0 || g.over || this.paused) return;
    const elapsed = this.timeNow - this.started;
    let msg = this.timeNow < this.noteUntil ? this.note : "";
    if (!profile.introduced && elapsed < 25 && !g.turn && !g.used) {
      msg = "Fill a row or column to earn energy.";
      let slot = -1,
        at = -1;
      if (g.hand[0] && g.hand[1]) {
        slot = this.drag === 1 ? 1 : 0;
        const row = [5, 4, 3, 6, 2, 7, 1, 0].find(
          (y) => !g.board.slice(y * 8, y * 8 + 8).some(Boolean),
        )!;
        at = row * 8 + slot * 3;
        msg = "Drag the two bars into one row.";
      } else
        for (const n of [0, 1]) {
          const piece = g.hand[n];
          if (!piece) continue;
          at = range(64).find((i) => g.preview(piece, i)?.count) ?? -1;
          if (at >= 0) {
            slot = n;
            msg = "Fit the other bar into the gap.";
            break;
          }
        }
      if (slot >= 0 && (this.drag < 0 || this.drag === slot)) {
        const q = g.hand[slot]!,
          size = (this.w + 12) / 3;
        p.box(
          this.px + slot * size,
          this.ty,
          size - 12,
          156,
          transparent,
          q.color,
          14,
          3,
        );
        for (const j of q.cells) draw(at + j, 1, 1, q.color);
      }
      if (elapsed < 4.5 && !g.score && this.drag < 0) {
        const a = this.bx - 226,
          b = this.by;
        p.box(a - 151, b - 50, 302, 100, "#101e39", cyan, 20);
        p.label("Hi, I'm Bru!", a, b - 19, 28, cyan, 280, true);
        p.label("Let's fill a row together.", a, b + 21, 25);
      }
    }
    if (this.drag < 0)
      p.label(msg, this.px + this.w / 2, this.ty + 343, 24, cyan, this.w);
  }
  modal() {
    const { p, g } = this,
      x = this.W / 2,
      y = this.H / 2;
    if (this.paused || g.over) {
      this.hits = [];
      p.box(0, 0, this.W, this.H, "#020416dd", "", 0);
      p.box(x - 270, y - 324, 540, 648, "#11182d", "#775bee", 24);
      p.label(
        g.over ? "GAME OVER" : "PAUSED",
        x,
        y - 265,
        40,
        white,
        460,
        true,
      );
      p.label(g.score, x, y - 195, 54, cyan, 445, true);
      p.label(
        g.over && this.record ? "NEW RECORD" : "SCORE",
        x,
        y - 143,
        24,
        gold,
      );
      const values = [
        profile.best,
        g.cleared,
        "×" + g.bestCombo,
        g.longest,
        g.earned,
        g.used,
        g.destroyed,
      ];
      [
        "BEST",
        "LINES CLEARED",
        "BEST COMBO",
        "LONGEST STREAK",
        "ENERGY EARNED",
        "ABILITIES USED",
        "BLOCKS DESTROYED",
      ].forEach((label, i) => {
        const h = y - 92 + i * 32;
        p.label(label, x - 102, h, 21, muted, 243);
        p.label(values[i], x + 156, h, 23, white, 133, true);
      });
      this.button(
        x - 180,
        y + 139,
        360,
        68,
        g.over ? "PLAY AGAIN" : "RESUME",
        () => {
          if (g.over) this.reset();
          else this.paused = false;
        },
      );
      if (g.over && !g.revived)
        this.button(
          x - 180,
          y + 223,
          360,
          70,
          "REVIVE",
          () => this.revive(),
          mint,
        );
      else if (this.paused)
        this.button(
          x - 180,
          y + 223,
          360,
          70,
          this.saved ? "EXIT PRACTICE" : "PRACTICE",
          () => (this.saved ? this.leave() : this.practice()),
          mint,
        );
      return;
    }
    const a = this.ox + 4 * this.u,
      b = this.oy + 4 * this.u;
    if (this.slot >= 0) {
      const q = g.hand[this.slot]!;
      this.hits = this.saved
        ? this.hits.filter((h) => h.x === this.px + this.w - 110)
        : [];
      p.box(a - 267, b - 267, 534, 534, "#0c1229", pink, 22);
      p.label("CUT", a, b - 224, 32, pink, 200, true);
      p.label(
        this.cut >= 0 && !edit(q, this.cut)
          ? "Keep the piece connected"
          : "Remove one block",
        a,
        b - 183,
        25,
      );
      for (const j of q.cells) {
        const cx = a + (X(j) - (q.w - 1) / 2) * 64,
          cy = b - 17 + (Y(j) - (q.h - 1) / 2) * 64;
        p.block(cx, cy, 64, q.color);
        if (this.aim === j)
          p.box(cx - 31, cy - 31, 62, 62, transparent, white, 5);
        if (this.cut === j) p.label("×", cx, cy, 60);
        this.hits.push({
          x: cx - 32,
          y: cy - 32,
          w: 64,
          h: 64,
          fn: () => {
            this.aim = j;
            this.cut = this.cut === j ? -1 : j;
          },
        });
      }
      this.actions(a, b + 206);
    } else if (g.rescues.length && this.mode < 0) {
      p.box(a - 240, b - 110, 480, 220, "#111932", gold, 20);
      p.label("LAST STAND", a, b - 63, 35, gold, 425, true);
      p.label("No moves — use an ability", a, b - 13, 28);
      this.button(
        a - 114,
        b + 22,
        228,
        56,
        "END RUN",
        () => (g.over = true),
        muted,
        22,
      );
    }
  }

  fly(x: number, y: number, duration: number) {
    this.flightTween?.stop();
    const path = new Phaser.Curves.QuadraticBezier(
      new Phaser.Math.Vector2(this.bx, this.by),
      new Phaser.Math.Vector2(
        (x + this.bx) / 2,
        Math.max(44, (this.by + y) / 2 - 180),
      ),
      new Phaser.Math.Vector2(x, y),
    );
    this.flightTween = this.tweens.addCounter({
      from: 0,
      to: 1,
      duration,
      ease: "Sine.easeInOut",
      onUpdate: (t) => {
        const v = path.getPoint(t.getValue() ?? 0);
        this.bx = v.x;
        this.by = v.y;
      },
    });
  }
  watch() {
    const { g, timeNow: t, bru: b } = this;
    b.visible = !this.paused && (!g.rescues.length || g.over) && this.mode < 0;
    if (!b.visible) return;
    const sleep = t - this.awake > 20;
    if (t > this.flight && !sleep && !this.saved && !g.over) {
      this.flight = t + 5 + Math.random() * 3;
      let x = Math.random() * this.W,
        y = Math.random() * this.H;
      if (Math.random() < 0.28) {
        x = clamp(this.tx + 120, 32, this.W - 40);
        y = clamp(this.tyEye - 90, 54, this.H - 70);
      }
      if (x > this.px - 60 && (y < this.py + 322 || y > this.ty - 56)) {
        x = this.ox + Math.random() * 8 * this.u;
        y = this.oy + Math.random() * 8 * this.u;
      }
      if (Math.random() < 0.2) x = 22;
      this.fly(x, y, 1040);
    }
    let x = this.bx,
      y = this.by,
      size = this.mobile ? 0.86 : 1;
    if (this.saved && t > this.castUntil) {
      x = this.px + 48;
      y = this.py + (this.mobile ? 131 : 142);
      size = 0.57;
    }
    if (g.over) {
      x = this.W / 2 - 204;
      y = this.H / 2 - 266;
      size = 0.61;
    }
    const dance = g.combo >= 4 && !sleep && !g.over;
    const dist = Math.hypot(this.tx - x, this.tyEye - y);
    const alpha =
      this.drag >= 0 && !(x > this.px - 70 && y < this.py + 275)
        ? clamp((dist - 130) / 130, 0, 1)
        : 1;
    const mood = g.over
      ? "sad"
      : sleep
        ? "sleep"
        : t < this.until
          ? this.emotion
          : g.board.filter(Boolean).length > 48
            ? "sad"
            : g.combo === 5
              ? "star"
              : "";
    this.face.bru(
      t,
      clamp((this.tx - x) / 150, -1, 1),
      clamp((this.tyEye - y) / 150, -1, 1),
      g.combo ? comboColors[g.combo] : cyan,
      mood,
    );
    b.setAlpha(alpha)
      .setScale(this.scaleUI * size)
      .setRotation(Math.sin(t * (dance ? 8 : 2.7)) * (dance ? 0.32 : 0.1))
      .setPosition(
        this.left + (x + (dance ? 15 * Math.sin(t * 7) : 0)) * this.scaleUI,
        this.top +
          (y +
            Math.sin(t * 3) * 7 -
            (dance ? 20 * Math.abs(Math.sin(t * 7)) : 0)) *
            this.scaleUI,
      );
  }
  update(_: number, dt: number) {
    if (!this.p) return;
    if (!this.paused) this.timeNow += Math.min(dt, 60) / 1000;
    if (this.next && this.timeNow > this.next) {
      if (this.step === 3) this.leave();
      else this.practice(this.step + 1);
    }
    const { g, p, u, ox, oy } = this,
      c = p.c;
    this.hits = [];
    const bg = c.createLinearGradient(0, 0, this.W, this.H);
    bg.addColorStop(0, "#090e25");
    bg.addColorStop(0.55, "#080e20");
    bg.addColorStop(1, "#211039");
    p.box(0, 0, this.W, this.H, bg, "", 0);
    for (let i = 0; i < 80; i++)
      p.dot((i * 177.43) % this.W, (i * 113.31) % this.H, 1.3, "#7c9aff55");
    for (let i = -16; i <= 16; i++)
      p.line(
        this.W / 2 + i * 32,
        this.H * 0.74,
        this.W / 2 + i * 105,
        this.H,
        "#683ab044",
        1,
      );
    for (let i = 0; i < 9; i++)
      p.line(
        0,
        this.H * 0.74 + i * i * 5,
        this.W,
        this.H * 0.74 + i * i * 5,
        "#683ab044",
        1,
      );
    const color = g.combo ? comboColors[g.combo] : cyan;
    c.shadowColor = color;
    c.shadowBlur = 18;
    p.box(ox - 14, oy - 14, u * 8 + 28, u * 8 + 28, "#0c1327", color, 22, 3);
    c.shadowBlur = 0;
    for (const i of range(64)) {
      const [x, y] = this.center(i);
      if (g.board[i]) p.block(x, y, u, g.board[i]);
      else
        p.box(
          x - u / 2 + 2,
          y - u / 2 + 2,
          u - 4,
          u - 4,
          "#192540",
          "#243252",
          8,
          1,
        );
    }
    if (this.mode >= 2) {
      const cells = region(this.mode, this.aim, this.vertical),
        i = cells[0],
        j = cells[cells.length - 1],
        t = accents[this.mode];
      p.box(
        ox + X(i) * u,
        oy + Y(i) * u,
        (X(j) - X(i) + 1) * u,
        (Y(j) - Y(i) + 1) * u,
        t + "4d",
        t,
        3,
        4,
      );
    }
    this.hud();
    this.guides();
    if (this.drag >= 0) {
      const q = g.hand[this.drag]!,
        r = this.at >= 0 ? g.preview(q, this.at) : null;
      let x = this.mx,
        y = this.my;
      if (this.at >= 0) {
        const a = ox + (X(this.at) + q.w / 2) * u,
          b = oy + (Y(this.at) + q.h / 2) * u;
        x = this.owner < 0 ? a : a + (x - a) * 0.22;
        y = this.owner < 0 ? b : b + (y - b) * 0.22;
        for (const i of q.cells) {
          if (X(i) + X(this.at) >= 8 || Y(i) + Y(this.at) >= 8) continue;
          const [cx, cy] = this.center(i + this.at);
          p.box(
            cx - u / 2 + 2,
            cy - u / 2 + 2,
            u - 4,
            u - 4,
            r ? q.color + "55" : "#ff335577",
            r ? white : pink,
          );
          if (!r) p.label("×", cx, cy, 45, pink);
        }
        if (r)
          for (const i of r.cells) {
            const [cx, cy] = this.center(i);
            p.box(cx - u / 2, cy - u / 2, u, u, "#ffde0044", gold, 5);
          }
      }
      this.tilt += (clamp((x - this.dx) / 430, -0.17, 0.17) - this.tilt) * 0.32;
      const smoothing = 1 - Math.exp(-dt / 32);
      this.dx += (x - this.dx) * smoothing;
      this.dy += (y - this.dy) * smoothing;
      c.globalAlpha = 0.83;
      p.piece(q, this.dx, this.dy, u, this.tilt);
      c.globalAlpha = 1;
    }
    this.modal();
    this.watch();
  }
}
Promise.all([
  document.fonts.load("900 40px Orbit"),
  document.fonts.load("700 24px Raj"),
  restore(),
]).then(
  () =>
    new Phaser.Game({
      type: Phaser.CANVAS,
      backgroundColor: "#060a1a",
      scale: {
        mode: Phaser.Scale.RESIZE,
        width: window.innerWidth,
        height: window.innerHeight,
      },
      audio: { noAudio: true },
      scene: Bruiser,
    }),
);
