# Zig WebGPU Pixel Showcase

![Demo](demo.gif)


Zig + WebGPU procedural pixel art rendered in the browser through WebAssembly. The project ships a compact 360x200 software frame buffer in Zig, then presents it with WebGPU for a crisp nearest-neighbor gallery of 25 animated scenes.

## Highlights

- 25 scene variations ranging from cinematic skylines to engineering overlays and game-inspired layouts
- Zig `wasm32-freestanding` renderer with a WebGPU fullscreen presentation pass
- Pixel-first output at 360x200, scaled to the viewport with nearest-neighbor filtering
- Lightweight browser controls for scene browsing and palette reseeding

## Gallery

| Night Cinema | Ocean Beacon |
| --- | --- |
| ![Night Cinema screenshot](docs/screenshots/night-cinema.png) | ![Ocean Beacon screenshot](docs/screenshots/ocean-beacon.png) |
| Engineering HUD | Pixel Platformer |
| ![Engineering HUD screenshot](docs/screenshots/engineering-hud.png) | ![Pixel Platformer screenshot](docs/screenshots/pixel-platformer.png) |

## Requirements

- Zig 0.15.2
- A browser with WebGPU support
- Python 3 for the local static server command below

## Run Locally

```bash
zig build -Doptimize=ReleaseFast
python3 -m http.server 8080
```

Then open `http://localhost:8080/public/`.

The build emits `renderer.wasm` to `zig-out/public/renderer.wasm`, and the browser app loads it from there at runtime.

## Controls

- `Left` / `Right`: browse scenes
- `R`: reseed the palette and scene variation

## Technical Notes

- The Zig renderer writes directly into an RGBA frame buffer exposed to JavaScript.
- `public/app.js` uploads that frame each animation frame into a WebGPU texture and draws a fullscreen triangle.
- The project keeps presentation simple so scene logic stays focused in `src/main.zig`.
