import { defineConfig } from "vite";
import { readFileSync } from "node:fs";
export default defineConfig({
  plugins: [
    {
      name: "licenses",
      generateBundle() {
        for (const [name, path] of Object.entries({
          orbitron: "assets/fonts/orbitron.txt",
          rajdhani: "assets/fonts/rajdhani.txt",
          phaser: "node_modules/phaser/LICENSE.md",
        })) {
          this.emitFile({
            type: "asset",
            fileName: "licenses/" + name + ".txt",
            source: readFileSync(path),
          });
        }
      },
    },
  ],
});
