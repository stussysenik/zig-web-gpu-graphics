const std = @import("std");
const math = std.math;

var width: u32 = 0;
var height: u32 = 0;
var frame: []u32 = &[_]u32{};
var seed: u32 = 1;
var scene_index: u32 = 0;

const labels = [_][]const u8{
    "Night Cinema",
    "Neon Alley",
    "Star Rail",
    "Mist Valley",
    "Ocean Beacon",
    "Oscilloscope Grid",
    "Thermal Field",
    "Spectral Analyzer",
    "CT Scan",
    "Engineering HUD",
    "Evangelion Mode",
    "Industrial Minimal",
    "Bauhaus Grid",
    "Material Study",
    "Pixel Platformer",
    "Topdown RPG",
    "Shmup Field",
    "Rogue Dungeon",
    "Vector Racer",
    "CAD Wireframe",
    "CAD Exploded View",
    "CAD Blueprint",
    "Kinetic Orbits",
    "Signal Matrix",
    "Particle Drift",
};

const scene_count: u32 = 25;

export fn init(w: u32, h: u32) void {
    width = w;
    height = h;
    if (frame.len != 0) std.heap.page_allocator.free(frame);
    frame = std.heap.page_allocator.alloc(u32, @as(usize, w) * @as(usize, h)) catch return;
}

export fn resize(w: u32, h: u32) void {
    init(w, h);
}

export fn set_scene(i: u32) void {
    scene_index = i % scene_count;
}

export fn set_seed(s: u32) void {
    seed = if (s == 0) 1 else s;
}

export fn render(time: f32) void {
    if (frame.len == 0) return;
    switch (scene_index) {
        0 => scene_vibe_night_cinema(time),
        1 => scene_vibe_neon_alley(time),
        2 => scene_vibe_star_rail(time),
        3 => scene_vibe_mist_valley(time),
        4 => scene_vibe_ocean_beacon(time),
        5 => scene_oscilloscope(time),
        6 => scene_thermal(time),
        7 => scene_spectral(time),
        8 => scene_ct_scan(time),
        9 => scene_engineering_hud(time),
        10 => scene_evangelion(time),
        11 => scene_industrial_minimal(time),
        12 => scene_bauhaus_grid(time),
        13 => scene_material_study(time),
        14 => scene_pixel_platformer(time),
        15 => scene_topdown_rpg(time),
        16 => scene_shmup_field(time),
        17 => scene_rogue_dungeon(time),
        18 => scene_vector_racer(time),
        19 => scene_cad_wireframe(time),
        20 => scene_cad_exploded(time),
        21 => scene_cad_blueprint(time),
        22 => scene_kinetic_orbits(time),
        23 => scene_signal_matrix(time),
        else => scene_particle_drift(time),
    }
}

export fn get_width() u32 {
    return width;
}

export fn get_height() u32 {
    return height;
}

export fn get_frame_ptr() [*]u8 {
    return @ptrCast(frame.ptr);
}

export fn get_frame_size() u32 {
    return @as(u32, @intCast(frame.len * 4));
}

export fn get_label_ptr() [*]u8 {
    return @ptrCast(@constCast(labels[scene_index].ptr));
}

export fn get_label_len() u32 {
    return @as(u32, @intCast(labels[scene_index].len));
}

export fn get_scene_count() u32 {
    return scene_count;
}

fn rgba(r: u8, g: u8, b: u8) u32 {
    return (@as(u32, 0xff) << 24) | (@as(u32, b) << 16) | (@as(u32, g) << 8) | @as(u32, r);
}

fn clamp_i32(v: i32, lo: i32, hi: i32) i32 {
    if (v < lo) return lo;
    if (v > hi) return hi;
    return v;
}

fn put(x: i32, y: i32, color: u32) void {
    if (x < 0 or y < 0) return;
    if (@as(u32, @intCast(x)) >= width or @as(u32, @intCast(y)) >= height) return;
    const idx = @as(usize, @intCast(y)) * @as(usize, width) + @as(usize, @intCast(x));
    frame[idx] = color;
}

fn fill_rect(x0: i32, y0: i32, x1: i32, y1: i32, color: u32) void {
    const maxx = @as(i32, @intCast(width));
    const maxy = @as(i32, @intCast(height));
    const sx = clamp_i32(x0, 0, maxx);
    const ex = clamp_i32(x1, 0, maxx);
    const sy = clamp_i32(y0, 0, maxy);
    const ey = clamp_i32(y1, 0, maxy);
    if (sx >= ex or sy >= ey) return;
    const w = @as(usize, width);
    var y: i32 = sy;
    while (y < ey) : (y += 1) {
        const row = @as(usize, @intCast(y)) * w;
        var x: i32 = sx;
        while (x < ex) : (x += 1) {
            frame[row + @as(usize, @intCast(x))] = color;
        }
    }
}

fn fill_circle(cx: i32, cy: i32, r: i32, color: u32) void {
    var y: i32 = -r;
    while (y <= r) : (y += 1) {
        var x: i32 = -r;
        while (x <= r) : (x += 1) {
            if (x * x + y * y <= r * r) {
                put(cx + x, cy + y, color);
            }
        }
    }
}

fn draw_line(x0: i32, y0: i32, x1: i32, y1: i32, color: u32) void {
    const dx: i32 = @intCast(@abs(x1 - x0));
    const sx: i32 = if (x0 < x1) 1 else -1;
    const dy: i32 = -@as(i32, @intCast(@abs(y1 - y0)));
    const sy: i32 = if (y0 < y1) 1 else -1;
    var err = dx + dy;
    var x = x0;
    var y = y0;
    while (true) {
        put(x, y, color);
        if (x == x1 and y == y1) break;
        const e2 = 2 * err;
        if (e2 >= dy) {
            err += dy;
            x += sx;
        }
        if (e2 <= dx) {
            err += dx;
            y += sy;
        }
    }
}

fn mix(a: u32, b: u32, t: f32) u32 {
    const ar = @as(f32, @floatFromInt(a & 0xff));
    const ag = @as(f32, @floatFromInt((a >> 8) & 0xff));
    const ab = @as(f32, @floatFromInt((a >> 16) & 0xff));
    const br = @as(f32, @floatFromInt(b & 0xff));
    const bg = @as(f32, @floatFromInt((b >> 8) & 0xff));
    const bb = @as(f32, @floatFromInt((b >> 16) & 0xff));
    const r = ar + (br - ar) * t;
    const g = ag + (bg - ag) * t;
    const b2 = ab + (bb - ab) * t;
    return rgba(@as(u8, @intFromFloat(r)), @as(u8, @intFromFloat(g)), @as(u8, @intFromFloat(b2)));
}

fn gradient(top: u32, bottom: u32) void {
    const h = @as(f32, @floatFromInt(height - 1));
    var y: u32 = 0;
    while (y < height) : (y += 1) {
        const t = @as(f32, @floatFromInt(y)) / h;
        const c = mix(top, bottom, t);
        const row = @as(usize, y) * @as(usize, width);
        var x: usize = 0;
        while (x < @as(usize, width)) : (x += 1) {
            frame[row + x] = c;
        }
    }
}

fn starfield(count: u32) void {
    var i: u32 = 0;
    while (i < count) : (i += 1) {
        const v = hash(seed ^ (i * 977));
        const x = @as(i32, @intCast(v % width));
        const y = @as(i32, @intCast((v >> 16) % height));
        const bright = @as(u8, @intCast(120 + (v & 0x3f)));
        put(x, y, rgba(bright, bright, bright));
    }
}

fn hash(v_in: u32) u32 {
    var v = v_in + 0x7ed55d16 + (v_in << 12);
    v = v ^ 0xc761c23c ^ (v >> 19);
    v = v + 0x165667b1 + (v << 5);
    v = v + 0xd3a2646c ^ (v << 9);
    v = v + 0xfd7046c5 + (v << 3);
    v = v ^ 0xb55a4f09 ^ (v >> 16);
    return v;
}

fn scene_vibe_night_cinema(t: f32) void {
    gradient(rgba(10, 12, 30), rgba(60, 30, 80));
    starfield(140);

    const moon_x = @as(i32, @intCast(width * 3 / 4));
    const moon_y = @as(i32, @intCast(height / 5));
    fill_circle(moon_x, moon_y, 14, rgba(220, 220, 240));

    const base_y = @as(i32, @intCast(height * 5 / 9));
    fill_rect(40, base_y, @as(i32, @intCast(width - 40)), @as(i32, @intCast(height - 18)), rgba(15, 15, 20));
    fill_rect(70, base_y - 14, @as(i32, @intCast(width - 70)), base_y + 12, rgba(190, 90, 30));

    var i: i32 = 0;
    while (i < 12) : (i += 1) {
        const phase = math.sin(@as(f32, @floatFromInt(i)) * 0.7 + t * 3.0);
        const glow: u8 = @as(u8, if (phase > 0.0) 230 else 150);
        const x = 76 + i * 14;
        fill_circle(x, base_y - 2, 3, rgba(@as(u8, @intCast(glow)), 200, 90));
    }

    fill_rect(0, @as(i32, @intCast(height - 18)), @as(i32, @intCast(width)), @as(i32, @intCast(height)), rgba(8, 8, 12));
    draw_line(0, @as(i32, @intCast(height - 12)), @as(i32, @intCast(width)), @as(i32, @intCast(height - 12)), rgba(30, 20, 40));
}

fn scene_vibe_neon_alley(t: f32) void {
    gradient(rgba(5, 8, 20), rgba(10, 10, 30));

    var x: i32 = 10;
    while (x < @as(i32, @intCast(width - 10))) : (x += 30) {
        const hue = @as(u8, @intCast(120 + (hash(@as(u32, @intCast(x)) + seed) & 0x7f)));
        const h1 = @as(i32, @intCast(height / 2 + (hash(@as(u32, @intCast(x * 3)) + seed) % 40)));
        fill_rect(x, h1, x + 16, h1 + 40, rgba(hue, 60, 200));
        fill_rect(x + 3, h1 + 6, x + 13, h1 + 10, rgba(240, 240, 255));
    }

    const scan = @as(i32, @intFromFloat(@mod(t * 40.0, @as(f32, @floatFromInt(height)))));
    draw_line(0, scan, @as(i32, @intCast(width)), scan, rgba(120, 40, 180));

    fill_rect(0, @as(i32, @intCast(height - 30)), @as(i32, @intCast(width)), @as(i32, @intCast(height)), rgba(5, 5, 10));
    draw_line(0, @as(i32, @intCast(height - 25)), @as(i32, @intCast(width)), @as(i32, @intCast(height - 2)), rgba(40, 15, 60));
}

fn scene_vibe_star_rail(t: f32) void {
    gradient(rgba(8, 5, 15), rgba(20, 10, 30));
    starfield(220);

    const rail_y = @as(i32, @intCast(height * 2 / 3));
    draw_line(0, rail_y, @as(i32, @intCast(width)), rail_y + 12, rgba(60, 60, 80));
    draw_line(0, rail_y + 10, @as(i32, @intCast(width)), rail_y + 22, rgba(40, 40, 60));

    const train_y = rail_y - 18;
    fill_rect(20, train_y, @as(i32, @intCast(width - 20)), train_y + 16, rgba(20, 20, 30));

    var i: i32 = 0;
    while (i < 10) : (i += 1) {
        const blink = math.sin(t * 4.0 + @as(f32, @floatFromInt(i))) * 0.5 + 0.5;
        const color = if (blink > 0.55) rgba(200, 200, 160) else rgba(80, 80, 90);
        fill_rect(28 + i * 26, train_y + 4, 40 + i * 26, train_y + 12, color);
    }
}

fn scene_vibe_mist_valley(t: f32) void {
    gradient(rgba(10, 15, 20), rgba(50, 60, 80));

    var layer: i32 = 0;
    while (layer < 4) : (layer += 1) {
        const base = @as(i32, @intCast(height / 2)) + layer * 18;
        const color = mix(rgba(20, 25, 30), rgba(90, 100, 120), @as(f32, @floatFromInt(layer)) / 4.0);
        var x: i32 = 0;
        while (x < @as(i32, @intCast(width))) : (x += 1) {
            const wave = math.sin(@as(f32, @floatFromInt(x)) * 0.08 + t * 0.4 + @as(f32, @floatFromInt(layer)));
            const y = base + @as(i32, @intFromFloat(wave * 10.0));
            fill_rect(x, y, x + 1, @as(i32, @intCast(height)), color);
        }
    }

    fill_rect(0, @as(i32, @intCast(height - 20)), @as(i32, @intCast(width)), @as(i32, @intCast(height)), rgba(8, 10, 15));
}

fn scene_vibe_ocean_beacon(t: f32) void {
    gradient(rgba(4, 10, 20), rgba(10, 20, 40));

    const horizon = @as(i32, @intCast(height / 2));
    fill_rect(0, horizon, @as(i32, @intCast(width)), @as(i32, @intCast(height)), rgba(8, 20, 40));

    var x: i32 = 0;
    while (x < @as(i32, @intCast(width))) : (x += 1) {
        const wave = math.sin(@as(f32, @floatFromInt(x)) * 0.1 + t * 1.2) * 2.0;
        const y = horizon + @as(i32, @intFromFloat(wave)) + 8;
        put(x, y, rgba(40, 80, 120));
    }

    const tower_x = @as(i32, @intCast(width / 5));
    fill_rect(tower_x, horizon - 30, tower_x + 12, horizon + 4, rgba(60, 60, 70));
    fill_rect(tower_x - 4, horizon - 36, tower_x + 16, horizon - 30, rgba(120, 120, 130));

    const beam_len = @as(i32, @intCast(width / 2));
    var i: i32 = 0;
    while (i < beam_len) : (i += 1) {
        const fade = 1.0 - @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(beam_len));
        const light = rgba(@as(u8, @intFromFloat(200.0 * fade)), @as(u8, @intFromFloat(200.0 * fade)), @as(u8, @intFromFloat(150.0 * fade)));
        const y = horizon - 32 + @as(i32, @intFromFloat(math.sin(t * 0.7) * 2.0));
        put(tower_x + 6 + i, y + @divTrunc(i, 12), light);
    }
}

fn scene_oscilloscope(t: f32) void {
    gradient(rgba(0, 0, 0), rgba(0, 20, 8));

    const grid = rgba(0, 40, 20);
    var y: i32 = 0;
    while (y < @as(i32, @intCast(height))) : (y += 16) {
        draw_line(0, y, @as(i32, @intCast(width)), y, grid);
    }
    var xg: i32 = 0;
    while (xg < @as(i32, @intCast(width))) : (xg += 16) {
        draw_line(xg, 0, xg, @as(i32, @intCast(height)), grid);
    }

    const mid = @as(i32, @intCast(height / 2));
    var x: i32 = 0;
    while (x < @as(i32, @intCast(width))) : (x += 1) {
        const fx = @as(f32, @floatFromInt(x));
        const wave = math.sin(fx * 0.08 + t * 3.0) * 24.0 + math.sin(fx * 0.02 - t) * 8.0;
        const yv = mid + @as(i32, @intFromFloat(wave));
        put(x, yv, rgba(80, 255, 170));
        put(x, yv - 1, rgba(40, 160, 110));
        put(x, yv + 1, rgba(40, 160, 110));
    }

    draw_line(0, mid, @as(i32, @intCast(width)), mid, rgba(40, 120, 80));
}

fn scene_thermal(t: f32) void {
    const cold = rgba(5, 10, 20);
    const mid = rgba(0, 160, 255);
    const hot = rgba(255, 90, 30);

    var y: u32 = 0;
    while (y < height) : (y += 1) {
        var x: u32 = 0;
        while (x < width) : (x += 1) {
            const fx = @as(f32, @floatFromInt(x));
            const fy = @as(f32, @floatFromInt(y));
            const v = math.sin(fx * 0.05 + t) + math.sin(fy * 0.04 - t * 0.7) + math.sin((fx + fy) * 0.02 + t * 0.3);
            const n = (v + 3.0) / 6.0;
            const c = if (n < 0.5) mix(cold, mid, n * 2.0) else mix(mid, hot, (n - 0.5) * 2.0);
            const idx = @as(usize, y) * @as(usize, width) + @as(usize, x);
            frame[idx] = c;
        }
    }

    var gx: i32 = 0;
    while (gx < @as(i32, @intCast(width))) : (gx += 24) {
        draw_line(gx, 0, gx, @as(i32, @intCast(height)), rgba(10, 20, 30));
    }
    var gy: i32 = 0;
    while (gy < @as(i32, @intCast(height))) : (gy += 24) {
        draw_line(0, gy, @as(i32, @intCast(width)), gy, rgba(10, 20, 30));
    }
}

fn scene_spectral(t: f32) void {
    gradient(rgba(0, 0, 0), rgba(10, 12, 30));

    const base = @as(i32, @intCast(height - 8));
    var x: i32 = 6;
    while (x < @as(i32, @intCast(width - 6))) : (x += 8) {
        const fx = @as(f32, @floatFromInt(x));
        const v = math.sin(t * 2.2 + fx * 0.18) * 0.5 + 0.5;
        const h = @as(i32, @intFromFloat(v * @as(f32, @floatFromInt(height)) * 0.65));
        const color = mix(rgba(0, 120, 255), rgba(255, 220, 120), v);
        draw_line(x, base, x, base - h, color);
        put(x, base - h - 1, rgba(255, 255, 255));
    }

    draw_line(0, base, @as(i32, @intCast(width)), base, rgba(40, 60, 90));
}

fn scene_ct_scan(t: f32) void {
    gradient(rgba(5, 5, 8), rgba(30, 30, 40));

    const cx = @as(i32, @intCast(width / 2));
    const cy = @as(i32, @intCast(height / 2));
    var r: i32 = 12;
    while (r < @as(i32, @intCast(height / 2))) : (r += 12) {
        var a: f32 = 0.0;
        while (a < 6.283) : (a += 0.2) {
            const x = cx + @as(i32, @intFromFloat(math.cos(a) * @as(f32, @floatFromInt(r))));
            const y = cy + @as(i32, @intFromFloat(math.sin(a) * @as(f32, @floatFromInt(r))));
            put(x, y, rgba(140, 160, 180));
        }
    }

    const scan = @as(i32, @intFromFloat(@mod(t * 40.0, @as(f32, @floatFromInt(height)))));
    draw_line(0, scan, @as(i32, @intCast(width)), scan, rgba(220, 220, 230));
}

fn scene_engineering_hud(t: f32) void {
    gradient(rgba(0, 0, 0), rgba(8, 14, 22));

    const grid = rgba(12, 26, 40);
    var y: i32 = 0;
    while (y < @as(i32, @intCast(height))) : (y += 20) {
        draw_line(0, y, @as(i32, @intCast(width)), y, grid);
    }
    var x: i32 = 0;
    while (x < @as(i32, @intCast(width))) : (x += 20) {
        draw_line(x, 0, x, @as(i32, @intCast(height)), grid);
    }

    fill_rect(18, 18, 140, 70, rgba(20, 40, 60));
    draw_line(18, 44, 140, 44, rgba(80, 160, 200));
    draw_line(18, 18, 140, 70, rgba(80, 160, 200));

    const pulse = math.sin(t * 3.0) * 0.5 + 0.5;
    fill_rect(200, 28, 330, 56, mix(rgba(10, 20, 30), rgba(0, 200, 180), pulse));
    draw_line(200, 42, 330, 42, rgba(220, 220, 220));
}

fn scene_evangelion(t: f32) void {
    gradient(rgba(0, 0, 0), rgba(30, 0, 0));

    const cx = @as(i32, @intCast(width / 2));
    const cy = @as(i32, @intCast(height / 2));
    const pulse = math.sin(t * 2.0) * 0.5 + 0.5;
    const red = mix(rgba(120, 0, 0), rgba(255, 0, 0), pulse);

    fill_circle(cx, cy, 34, red);
    draw_line(cx, 0, cx, @as(i32, @intCast(height)), rgba(220, 0, 0));
    draw_line(0, cy, @as(i32, @intCast(width)), cy, rgba(220, 0, 0));

    fill_rect(0, @as(i32, @intCast(height - 26)), @as(i32, @intCast(width)), @as(i32, @intCast(height)), rgba(40, 0, 0));
    draw_line(0, @as(i32, @intCast(height - 20)), @as(i32, @intCast(width)), @as(i32, @intCast(height - 20)), rgba(255, 0, 0));
}
fn scene_industrial_minimal(t: f32) void {
    _ = t;
    gradient(rgba(245, 245, 245), rgba(220, 220, 220));

    fill_rect(24, 24, 140, 90, rgba(30, 30, 30));
    fill_rect(160, 32, 320, 72, rgba(180, 180, 180));
    fill_rect(180, 36, 300, 68, rgba(250, 250, 250));

    draw_line(24, 106, 330, 106, rgba(60, 60, 60));
    draw_line(24, 124, 200, 124, rgba(120, 120, 120));
    fill_rect(24, 140, 90, 164, rgba(20, 20, 20));
}

fn scene_bauhaus_grid(t: f32) void {
    _ = t;
    gradient(rgba(240, 240, 240), rgba(250, 250, 250));

    const grid = rgba(30, 30, 30);
    var y: i32 = 18;
    while (y < @as(i32, @intCast(height - 18))) : (y += 20) {
        draw_line(18, y, @as(i32, @intCast(width - 18)), y, grid);
    }
    var x: i32 = 18;
    while (x < @as(i32, @intCast(width - 18))) : (x += 20) {
        draw_line(x, 18, x, @as(i32, @intCast(height - 18)), grid);
    }

    fill_circle(90, 90, 20, rgba(220, 40, 40));
    fill_rect(170, 54, 230, 120, rgba(40, 80, 200));
    fill_rect(250, 120, 310, 160, rgba(240, 200, 40));
}

fn scene_material_study(t: f32) void {
    const pulse = math.sin(t * 1.6) * 0.5 + 0.5;
    gradient(rgba(16, 16, 18), rgba(40, 40, 44));

    fill_rect(30, 30, 140, 160, mix(rgba(60, 60, 70), rgba(100, 100, 120), pulse));
    fill_rect(160, 30, 320, 80, rgba(200, 200, 210));
    draw_line(160, 56, 320, 56, rgba(120, 120, 130));

    fill_rect(170, 100, 320, 160, rgba(30, 30, 32));
    draw_line(170, 130, 320, 130, rgba(90, 90, 95));
}
fn scene_pixel_platformer(t: f32) void {
    gradient(rgba(80, 150, 220), rgba(120, 190, 255));
    const ground = @as(i32, @intCast(height - 36));
    fill_rect(0, ground, @as(i32, @intCast(width)), @as(i32, @intCast(height)), rgba(30, 90, 40));

    fill_rect(40, ground - 26, 120, ground - 16, rgba(90, 60, 30));
    fill_rect(180, ground - 46, 280, ground - 36, rgba(90, 60, 30));

    var i: i32 = 0;
    while (i < 6) : (i += 1) {
        fill_circle(60 + i * 20, ground - 40, 3, rgba(250, 220, 80));
    }

    const bob = @as(i32, @intFromFloat(math.sin(t * 3.0) * 3.0));
    fill_rect(86, ground - 20 + bob, 94, ground - 8 + bob, rgba(30, 30, 40));
    fill_rect(84, ground - 24 + bob, 96, ground - 20 + bob, rgba(250, 80, 80));
}

fn scene_topdown_rpg(t: f32) void {
    _ = t;
    gradient(rgba(40, 120, 60), rgba(70, 160, 80));

    fill_rect(24, 30, 120, 90, rgba(120, 80, 50));
    fill_rect(30, 36, 114, 84, rgba(200, 140, 80));
    fill_rect(52, 56, 70, 84, rgba(60, 40, 30));

    fill_rect(150, 20, 260, 80, rgba(30, 80, 140));
    fill_rect(150, 80, 260, 110, rgba(20, 60, 110));

    fill_rect(0, 120, @as(i32, @intCast(width)), 140, rgba(120, 100, 70));
    fill_rect(0, 140, @as(i32, @intCast(width)), 150, rgba(100, 80, 60));

    fill_rect(200, 120, 210, 132, rgba(240, 220, 180));
    fill_rect(198, 116, 212, 120, rgba(200, 80, 80));
}

fn scene_shmup_field(t: f32) void {
    gradient(rgba(0, 0, 10), rgba(5, 5, 25));
    starfield(180);

    const player_x = @as(i32, @intCast(width / 2));
    const player_y = @as(i32, @intCast(height - 24));
    draw_line(player_x, player_y - 10, player_x - 8, player_y + 8, rgba(80, 200, 255));
    draw_line(player_x, player_y - 10, player_x + 8, player_y + 8, rgba(80, 200, 255));
    draw_line(player_x - 8, player_y + 8, player_x + 8, player_y + 8, rgba(80, 200, 255));

    var i: i32 = 0;
    while (i < 5) : (i += 1) {
        const y = @as(i32, @intFromFloat(@mod(t * 30.0 + @as(f32, @floatFromInt(i * 28)), @as(f32, @floatFromInt(height)))));
        fill_rect(40 + i * 50, y, 52 + i * 50, y + 8, rgba(200, 80, 80));
        fill_rect(42 + i * 50, y + 2, 50 + i * 50, y + 6, rgba(240, 200, 200));
    }

    var b: i32 = 0;
    while (b < 4) : (b += 1) {
        const y = player_y - b * 12;
        put(player_x, y, rgba(255, 255, 220));
        put(player_x - 1, y, rgba(255, 255, 220));
    }
}

fn scene_rogue_dungeon(t: f32) void {
    gradient(rgba(8, 8, 10), rgba(20, 20, 24));

    fill_rect(24, 24, 140, 90, rgba(50, 50, 60));
    fill_rect(160, 30, 310, 80, rgba(50, 50, 60));
    fill_rect(60, 110, 220, 160, rgba(50, 50, 60));

    fill_rect(140, 54, 160, 62, rgba(30, 30, 40));
    fill_rect(140, 62, 156, 118, rgba(30, 30, 40));

    const flicker = math.sin(t * 8.0) * 0.5 + 0.5;
    fill_circle(80, 60, 6, mix(rgba(120, 80, 40), rgba(220, 180, 120), flicker));

    fill_rect(170, 120, 178, 132, rgba(180, 220, 120));
    fill_rect(168, 116, 180, 120, rgba(120, 160, 80));
}

fn scene_vector_racer(t: f32) void {
    gradient(rgba(0, 0, 0), rgba(0, 0, 10));

    const horizon = @as(i32, @intCast(height / 3));
    const center = @as(i32, @intCast(width / 2));

    var i: i32 = 1;
    while (i <= 6) : (i += 1) {
        const offset = i * 12;
        draw_line(center - offset, horizon, center - offset * 3, @as(i32, @intCast(height)), rgba(0, 220, 220));
        draw_line(center + offset, horizon, center + offset * 3, @as(i32, @intCast(height)), rgba(0, 220, 220));
    }

    var z: i32 = 0;
    while (z < 8) : (z += 1) {
        const y = horizon + @as(i32, @intFromFloat(@mod(t * 50.0 + @as(f32, @floatFromInt(z * 16)), @as(f32, @floatFromInt(@as(i32, @intCast(height)) - horizon)))));
        draw_line(center - (y - horizon), y, center + (y - horizon), y, rgba(0, 140, 140));
    }

    draw_line(center - 10, @as(i32, @intCast(height - 20)), center, @as(i32, @intCast(height - 40)), rgba(255, 255, 255));
    draw_line(center + 10, @as(i32, @intCast(height - 20)), center, @as(i32, @intCast(height - 40)), rgba(255, 255, 255));
}
fn scene_cad_wireframe(t: f32) void {
    _ = t;
    gradient(rgba(4, 8, 12), rgba(10, 16, 24));

    const grid = rgba(12, 28, 36);
    var y: i32 = 12;
    while (y < @as(i32, @intCast(height))) : (y += 12) {
        draw_line(0, y, @as(i32, @intCast(width)), y, grid);
    }
    var x: i32 = 12;
    while (x < @as(i32, @intCast(width))) : (x += 12) {
        draw_line(x, 0, x, @as(i32, @intCast(height)), grid);
    }

    draw_line(60, 40, 140, 40, rgba(0, 200, 220));
    draw_line(140, 40, 170, 60, rgba(0, 200, 220));
    draw_line(170, 60, 90, 60, rgba(0, 200, 220));
    draw_line(90, 60, 60, 40, rgba(0, 200, 220));

    draw_line(90, 60, 90, 120, rgba(0, 200, 220));
    draw_line(170, 60, 170, 120, rgba(0, 200, 220));
    draw_line(60, 40, 60, 100, rgba(0, 200, 220));
    draw_line(140, 40, 140, 100, rgba(0, 200, 220));

    draw_line(60, 100, 90, 120, rgba(0, 200, 220));
    draw_line(140, 100, 170, 120, rgba(0, 200, 220));
    draw_line(90, 120, 170, 120, rgba(0, 200, 220));
}

fn scene_cad_exploded(t: f32) void {
    const offset = @as(i32, @intFromFloat(math.sin(t) * 6.0));
    gradient(rgba(6, 8, 12), rgba(10, 12, 18));

    fill_rect(60, 70 - offset, 140, 110 - offset, rgba(40, 60, 80));
    fill_rect(80, 50 - offset * 2, 120, 70 - offset * 2, rgba(80, 110, 140));

    fill_rect(200, 60 + offset, 300, 100 + offset, rgba(40, 60, 80));
    fill_rect(220, 40 + offset * 2, 280, 60 + offset * 2, rgba(80, 110, 140));

    draw_line(140, 90 - offset, 200, 80 + offset, rgba(200, 200, 220));
    draw_line(120, 50 - offset * 2, 240, 40 + offset * 2, rgba(200, 200, 220));
}

fn scene_cad_blueprint(t: f32) void {
    _ = t;
    gradient(rgba(6, 18, 30), rgba(8, 24, 38));

    const grid = rgba(16, 40, 60);
    var y: i32 = 10;
    while (y < @as(i32, @intCast(height))) : (y += 10) {
        draw_line(0, y, @as(i32, @intCast(width)), y, grid);
    }
    var x: i32 = 10;
    while (x < @as(i32, @intCast(width))) : (x += 10) {
        draw_line(x, 0, x, @as(i32, @intCast(height)), grid);
    }

    fill_rect(40, 50, 120, 120, rgba(20, 60, 90));
    draw_line(40, 50, 120, 50, rgba(200, 220, 240));
    draw_line(120, 50, 120, 120, rgba(200, 220, 240));
    draw_line(40, 120, 120, 120, rgba(200, 220, 240));
    draw_line(40, 50, 40, 120, rgba(200, 220, 240));

    draw_line(160, 40, 280, 40, rgba(200, 220, 240));
    draw_line(160, 40, 160, 120, rgba(200, 220, 240));
    draw_line(280, 40, 280, 120, rgba(200, 220, 240));
    draw_line(160, 120, 280, 120, rgba(200, 220, 240));

    draw_line(160, 80, 280, 80, rgba(90, 160, 200));
    draw_line(220, 40, 220, 120, rgba(90, 160, 200));
}
fn scene_kinetic_orbits(t: f32) void {
    gradient(rgba(0, 0, 0), rgba(12, 8, 16));
    const cx = @as(i32, @intCast(width / 2));
    const cy = @as(i32, @intCast(height / 2));

    var r: i32 = 18;
    while (r < 80) : (r += 14) {
        var a: f32 = 0.0;
        while (a < 6.283) : (a += 0.28) {
            const x = cx + @as(i32, @intFromFloat(math.cos(a) * @as(f32, @floatFromInt(r))));
            const y = cy + @as(i32, @intFromFloat(math.sin(a) * @as(f32, @floatFromInt(r))));
            put(x, y, rgba(30, 30, 50));
        }
    }

    var i: i32 = 0;
    while (i < 4) : (i += 1) {
        const angle = t * (1.0 + @as(f32, @floatFromInt(i)) * 0.4) + @as(f32, @floatFromInt(i)) * 1.2;
        const radius = 18 + i * 16;
        const x = cx + @as(i32, @intFromFloat(math.cos(angle) * @as(f32, @floatFromInt(radius))));
        const y = cy + @as(i32, @intFromFloat(math.sin(angle) * @as(f32, @floatFromInt(radius))));
        fill_circle(x, y, 4, rgba(120, 200, 255));
    }
}

fn scene_signal_matrix(t: f32) void {
    gradient(rgba(0, 0, 0), rgba(6, 12, 18));

    var x: i32 = 12;
    while (x < @as(i32, @intCast(width))) : (x += 12) {
        const phase = math.sin(t * 2.2 + @as(f32, @floatFromInt(x)) * 0.1) * 0.5 + 0.5;
        const y0 = @as(i32, @intCast(height / 2)) - @as(i32, @intFromFloat(phase * 70.0));
        const y1 = @as(i32, @intCast(height / 2)) + @as(i32, @intFromFloat(phase * 70.0));
        draw_line(x, y0, x, y1, rgba(0, 200, 160));
        put(x, y0 - 2, rgba(120, 240, 220));
        put(x, y1 + 2, rgba(120, 240, 220));
    }

    draw_line(20, @as(i32, @intCast(height / 2)), @as(i32, @intCast(width - 20)), @as(i32, @intCast(height / 2)), rgba(20, 60, 80));
}

fn scene_particle_drift(t: f32) void {
    gradient(rgba(2, 6, 10), rgba(10, 16, 22));

    var i: u32 = 0;
    while (i < 180) : (i += 1) {
        const v = hash(seed ^ (i * 997));
        const fx = @as(f32, @floatFromInt(v % width));
        const fy = @as(f32, @floatFromInt((v >> 16) % height));
        const drift = math.sin(t * 0.8 + @as(f32, @floatFromInt(i)) * 0.13) * 6.0;
        const x = @mod(@as(i32, @intFromFloat(fx + drift)), @as(i32, @intCast(width)));
        const y = @mod(@as(i32, @intFromFloat(fy + drift * 0.4)), @as(i32, @intCast(height)));
        put(x, y, rgba(120, 160, 220));
    }
}
