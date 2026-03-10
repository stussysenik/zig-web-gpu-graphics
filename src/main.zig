const std = @import("std");
const math = std.math;

var width: u32 = 0;
var height: u32 = 0;
var frame: []u32 = &[_]u32{};
var seed: u32 = 1;
var scene_index: u32 = 0;

const labels = [_][]const u8{
    "Oscilloscope Grid",
    "Thermal Field",
    "Spectral Analyzer",
    "CT Scan",
    "Engineering HUD",
    "Evangelion Mode",
};

const scene_count: u32 = 6;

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
        0 => scene_night_cinema(time),
        1 => scene_neon_alley(time),
        2 => scene_star_rail(time),
        3 => scene_mist_valley(time),
        4 => scene_ocean_beacon(time),
        else => scene_evangelion(time),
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

fn scene_night_cinema(t: f32) void {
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

fn scene_neon_alley(t: f32) void {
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

fn scene_star_rail(t: f32) void {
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

fn scene_mist_valley(t: f32) void {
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

fn scene_ocean_beacon(t: f32) void {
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

