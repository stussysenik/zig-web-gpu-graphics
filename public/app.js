const canvas = document.querySelector("#gpu");
const label = document.querySelector("#label");
const fpsEl = document.querySelector("#fps");

const baseWidth = 360;
const baseHeight = 200;

let wasm;
let device;
let context;
let pipeline;
let bindGroup;
let texture;
let sampler;
let frameView;
let memory;
let framePtr = 0;
let frameSize = 0;
let sceneIndex = 0;
let sceneCount = 5;


const decoder = new TextDecoder();

function resizeCanvas() {
  const scale = Math.min(
    window.innerWidth / baseWidth,
    window.innerHeight / baseHeight
  );
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  canvas.width = Math.floor(baseWidth * dpr);
  canvas.height = Math.floor(baseHeight * dpr);
  canvas.style.width = `${baseWidth * scale}px`;
  canvas.style.height = `${baseHeight * scale}px`;
}

async function initWebGPU() {
  if (!navigator.gpu) {
    label.textContent = "WebGPU not supported";
    throw new Error("WebGPU not supported");
  }

  const adapter = await navigator.gpu.requestAdapter();
  device = await adapter.requestDevice();
  context = canvas.getContext("webgpu");
  const format = navigator.gpu.getPreferredCanvasFormat();

  context.configure({
    device,
    format,
    alphaMode: "opaque",
  });

  const shader = device.createShaderModule({
    code: `
      struct VSOut { @builtin(position) pos: vec4f, @location(0) uv: vec2f };

      @vertex fn vs_main(@builtin(vertex_index) idx: u32) -> VSOut {
        var pos = array<vec2f, 3>(
          vec2f(-1.0, -1.0),
          vec2f(3.0, -1.0),
          vec2f(-1.0, 3.0)
        );
        var uv = array<vec2f, 3>(
          vec2f(0.0, 1.0),
          vec2f(2.0, 1.0),
          vec2f(0.0, -1.0)
        );
        var out: VSOut;
        out.pos = vec4f(pos[idx], 0.0, 1.0);
        out.uv = uv[idx];
        return out;
      }

      @group(0) @binding(0) var img: texture_2d<f32>;
      @group(0) @binding(1) var samp: sampler;

      @fragment fn fs_main(in: VSOut) -> @location(0) vec4f {
        return textureSample(img, samp, in.uv);
      }
    `,
  });

  pipeline = device.createRenderPipeline({
    layout: "auto",
    vertex: {
      module: shader,
      entryPoint: "vs_main",
    },
    fragment: {
      module: shader,
      entryPoint: "fs_main",
      targets: [{ format }],
    },
    primitive: { topology: "triangle-list" },
  });

  texture = device.createTexture({
    size: [baseWidth, baseHeight],
    format: "rgba8unorm",
    usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.COPY_DST,
  });

  sampler = device.createSampler({
    magFilter: "nearest",
    minFilter: "nearest",
  });

  bindGroup = device.createBindGroup({
    layout: pipeline.getBindGroupLayout(0),
    entries: [
      { binding: 0, resource: texture.createView() },
      { binding: 1, resource: sampler },
    ],
  });
}

async function initWasm() {
  const response = await fetch("../zig-out/public/renderer.wasm");
  if (!response.ok) {
    throw new Error(`WASM fetch failed: ${response.status} ${response.statusText}`);
  }
  const bytes = await response.arrayBuffer();
  const { instance } = await WebAssembly.instantiate(bytes, {});
  wasm = instance.exports;
  memory = wasm.memory;
  wasm.init(baseWidth, baseHeight);
  refreshFrameView();
  sceneCount = wasm.get_scene_count();
  updateLabel();
}

function refreshFrameView() {
  framePtr = wasm.get_frame_ptr();
  frameSize = wasm.get_frame_size();
  frameView = new Uint8Array(memory.buffer, framePtr, frameSize);
}

function updateLabel() {
  const ptr = wasm.get_label_ptr();
  const len = wasm.get_label_len();
  const bytes = new Uint8Array(memory.buffer, ptr, len);
  label.textContent = decoder.decode(bytes);
}

let lastTime = performance.now();
let frames = 0;
let fpsTime = lastTime;

function frame(now) {
  const timeSec = now / 1000;
  if (memory.buffer.byteLength < framePtr + frameSize) {
    refreshFrameView();
  }

  wasm.render(timeSec);

  device.queue.writeTexture(
    { texture },
    frameView,
    { bytesPerRow: baseWidth * 4 },
    { width: baseWidth, height: baseHeight }
  );

  const encoder = device.createCommandEncoder();
  const pass = encoder.beginRenderPass({
    colorAttachments: [
      {
        view: context.getCurrentTexture().createView(),
        clearValue: { r: 0, g: 0, b: 0, a: 1 },
        loadOp: "clear",
        storeOp: "store",
      },
    ],
  });

  pass.setPipeline(pipeline);
  pass.setBindGroup(0, bindGroup);
  pass.draw(3);
  pass.end();
  device.queue.submit([encoder.finish()]);

  frames += 1;
  if (now - fpsTime > 500) {
    const fps = (frames * 1000) / (now - fpsTime);
    fpsEl.textContent = `${fps.toFixed(0)} fps`;
    frames = 0;
    fpsTime = now;
  }

  lastTime = now;
  requestAnimationFrame(frame);
}

function setupControls() {
  window.addEventListener("keydown", (event) => {
    if (event.key === "ArrowRight") {
      sceneIndex = (sceneIndex + 1) % sceneCount;
      wasm.set_scene(sceneIndex);
      updateLabel();
    }
    if (event.key === "ArrowLeft") {
      sceneIndex = (sceneIndex + sceneCount - 1) % sceneCount;
      wasm.set_scene(sceneIndex);
      updateLabel();
    }
    if (event.key.toLowerCase() === "r") {
      wasm.set_seed(Math.floor(Math.random() * 0xffffffff));
    }
  });
}

async function main() {
  resizeCanvas();
  window.addEventListener("resize", resizeCanvas);

  await initWebGPU();
  await initWasm();
  setupControls();
  requestAnimationFrame(frame);
}

main().catch((err) => {
  label.textContent = `Initialization failed: ${err.message}`;
  console.error(err);
});