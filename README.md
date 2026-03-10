# Zig WebGPU Pixel Showcase

A Zig + WebGPU showcase designed for fast 2D pixel rendering and cinematic gallery scenes.

## Zig Version

This project is pinned to **Zig 0.15.2**. Use a version manager:

```bash
# example with zvm
zvm install 0.15.2
zvm use 0.15.2
```

## Build

```bash
cd zig-web-gpu-graphics
zig build -Doptimize=ReleaseFast
python3 -m http.server 8080
```

Open: http://localhost:8080/public/

Note: Zig installs the wasm to zig-out/public/renderer.wasm. The app loads it from ../zig-out/public/renderer.wasm.

## Controls

- Left / Right: browse scenes
- R: remix palette seed

## Notes

- Base resolution: 360x200 (scaled with nearest-neighbor).
- Uses WebGPU for presentation and Zig WASM for CPU pixel synthesis.
- Native mobile can be added later via wgpu + Metal/Vulkan.