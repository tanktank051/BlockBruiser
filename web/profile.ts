const key = "block-bruiser-profile";
export const profile = {
  best: 0,
  sound: true,
  introduced: false,
  practice_seen: false,
};
export function save() {
  try {
    localStorage.setItem(key, JSON.stringify(profile));
  } catch {}
}
function read(data: string) {
  const v = JSON.parse(data);
  if (Number.isSafeInteger(v.best)) profile.best = Math.max(0, v.best);
  for (const k of ["sound", "introduced", "practice_seen"] as const)
    if (typeof v[k] === "boolean") profile[k] = v[k];
}
// Godot's web export uses Emscripten IDBFS. Never modify the legacy database.
export async function restore() {
  try {
    const local = localStorage.getItem(key);
    if (local) return read(local);
    const dbs = await indexedDB.databases();
    for (const { name } of dbs)
      if (name === "/userfs" || name === "/userfs/") {
        await new Promise<void>((resolve) => {
          const req = indexedDB.open(name);
          req.onerror = req.onblocked = () => resolve();
          req.onsuccess = () => {
            const db = req.result;
            if (!db.objectStoreNames.contains("FILE_DATA")) {
              db.close();
              resolve();
              return;
            }
            const cursor = db
              .transaction("FILE_DATA")
              .objectStore("FILE_DATA")
              .openCursor();
            cursor.onerror = () => resolve();
            cursor.onsuccess = () => {
              const r = cursor.result;
              if (r && !String(r.key).endsWith("/bruiser.json")) {
                r.continue();
                return;
              }
              try {
                if (r) read(new TextDecoder().decode(r.value.contents));
              } catch {}
              resolve();
            };
            db.close();
          };
        });
      }
  } catch {}
}
let audio: AudioContext | undefined;
export function cue(...notes: number[]) {
  if (!profile.sound || !window.AudioContext) return;
  audio ??= new AudioContext();
  if (audio.state === "suspended") void audio.resume();
  const a = audio;
  notes.forEach((f, i) => {
    const osc = a.createOscillator(),
      gain = a.createGain(),
      t = a.currentTime + i * 0.045;
    osc.frequency.setValueAtTime(f * 1.14, t);
    osc.frequency.exponentialRampToValueAtTime(f, t + 0.04);
    gain.gain.setValueAtTime(0.001, t);
    gain.gain.linearRampToValueAtTime(0.095, t + 0.006);
    gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.23);
    osc.connect(gain).connect(a.destination);
    osc.start(t);
    osc.stop(t + 0.25);
  });
}
