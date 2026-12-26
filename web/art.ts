import { X, Y, type Piece } from "./model.ts";
export const cyan = "#00e5ff",
  white = "#eff6ff",
  gold = "#ffe600",
  muted = "#97acd2",
  pink = "#ff4593",
  mint = "#00ffa3";
export const accents = [cyan, pink, gold, "#ff853a"];
export const comboColors = [muted, cyan, mint, "#b177ff", "#ff893d", pink];
export const clamp = (v: number, a: number, b: number) =>
  Math.max(a, Math.min(v, b));
export class Painter {
  constructor(public c: CanvasRenderingContext2D) {}
  box(
    x: number,
    y: number,
    w: number,
    h: number,
    bg: string | CanvasGradient = "#101930",
    border = "",
    r = 13,
    l = 2,
  ) {
    const c = this.c;
    c.beginPath();
    c.roundRect(x, y, w, h, r);
    c.fillStyle = bg;
    c.fill();
    if (border) {
      c.strokeStyle = border;
      c.lineWidth = l;
      c.stroke();
    }
  }
  label(
    str: string | number,
    x: number,
    y: number,
    size: number,
    color = white,
    width = 600,
    title = false,
  ) {
    const c = this.c;
    c.textAlign = "center";
    c.textBaseline = "middle";
    c.fillStyle = color;
    c.font = title
      ? "900 " + size + "px Orbit, sans-serif"
      : "700 " + size + "px Raj, sans-serif";
    c.fillText(String(str), x, y + 1, width);
  }
  line(x: number, y: number, a: number, b: number, color: string, w = 3) {
    let c = this.c;
    c.strokeStyle = color;
    c.lineWidth = w;
    c.beginPath();
    c.moveTo(x, y);
    c.lineTo(a, b);
    c.stroke();
  }
  dot(x: number, y: number, r: number, color: string) {
    const c = this.c;
    c.fillStyle = color;
    c.beginPath();
    c.arc(x, y, r, 0, Math.PI * 2);
    c.fill();
  }
  private tiles = new Map<string, HTMLCanvasElement>();
  block(x: number, y: number, u: number, t: string) {
    let tile = this.tiles.get(t);
    if (!tile) {
      tile = document.createElement("canvas");
      tile.width = tile.height = 144;
      new Painter(tile.getContext("2d")!).paintTile(72, 72, 96, t);
      this.tiles.set(t, tile);
    }
    this.c.drawImage(tile, x - u * 0.75, y - u * 0.75, u * 1.5, u * 1.5);
  }
  private paintTile(x: number, y: number, u: number, t: string) {
    const c = this.c,
      s = u * 0.91,
      r = u * 0.095;
    c.save();
    c.translate(x, y);
    const g = c.createLinearGradient(-s / 2, -s / 2, s / 2, s / 2);
    g.addColorStop(0, t);
    g.addColorStop(0.52, t + "94");
    g.addColorStop(0.8, t + "bf");
    g.addColorStop(1, t);
    c.shadowColor = t;
    c.shadowBlur = u * 0.18;
    this.box(-s / 2, -s / 2, s, s, "#101531", t, r, u * 0.052);
    c.shadowBlur = 0;
    this.box(-s / 2, -s / 2, s, s, g, "#ffffff8a", r, u * 0.021);
    this.box(
      -s * 0.43,
      -s * 0.43,
      s * 0.86,
      s * 0.86,
      "#070d2436",
      t,
      s * 0.065,
      u * 0.017,
    );
    this.line(
      -s * 0.39,
      -s * 0.46,
      s * 0.38,
      -s * 0.46,
      "#ffffffba",
      u * 0.026,
    );
    c.restore();
  }
  piece(p: Piece, x: number, y: number, u: number, angle = 0) {
    this.c.save();
    this.c.translate(x, y);
    this.c.rotate(angle);
    for (const j of p.cells)
      this.block(
        (X(j) + 0.5 - p.w / 2) * u,
        (Y(j) + 0.5 - p.h / 2) * u,
        u,
        p.color,
      );
    this.c.restore();
  }
  bru(t: number, dx: number, dy: number, tint: string, face: string) {
    const c = this.c;
    c.clearRect(0, 0, 180, 180);
    c.save();
    c.translate(90, 90);
    const side = c.createLinearGradient(-58, -56, 58, 56);
    side.addColorStop(0, white);
    side.addColorStop(0.3, tint);
    side.addColorStop(1, "#0648b9");
    c.shadowColor = tint;
    c.shadowBlur = 24;
    this.box(-58, -58, 116, 116, side, tint, 23, 3);
    c.shadowBlur = 0;
    c.translate(dx * 12, dy * 12);
    const g = c.createRadialGradient(-6, -9, 12, 0, 0, 68);
    g.addColorStop(0, "#ffffff");
    g.addColorStop(0.58, "#c7fcff");
    g.addColorStop(1, tint);
    this.box(-48, -48, 96, 96, g, "#ffffffaa", 17);
    c.translate(dx * 8, dy * 8);
    const ink = "#170f2b";
    for (const k of [-1, 1]) {
      const x = k * 23;
      if (face === "sleep" || t % 4 < 0.13)
        this.line(x - 8, 0, x + 8, 0, ink, 5);
      else if (face === "happy") {
        this.line(x - 8, 1, x, -6, ink, 5);
        this.line(x, -6, x + 8, 1, ink, 5);
      } else if (face === "love" || face === "star")
        this.label(
          face === "love" ? "♥" : "★",
          x,
          0,
          27,
          face === "love" ? pink : "#ff9d00",
        );
      else {
        this.dot(x, 0, 9, ink);
        this.dot(x - 3, -3, 2, white);
        if (face === "sad") this.dot(x, 15 + ((t * 16) % 22), 4, "#4080ff");
      }
      if (face === "angry") this.line(x + k * 10, -15, x - k * 9, -8, ink, 5);
      this.box(x - 8, 10, 16, 6, "#ff74a677", "", 4);
    }
    c.beginPath();
    c.arc(
      0,
      face === "sad" ? 17 : 6,
      7,
      face === "sad" ? Math.PI : 0,
      face === "sad" ? 2 * Math.PI : Math.PI,
    );
    c.strokeStyle = ink;
    c.lineWidth = 4;
    c.stroke();
    c.restore();
  }
}
