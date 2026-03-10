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
};

const scene_count: u32 = 5;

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
        else => scene_ocean_beacon(time),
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

fn scene_neon_alley(t: f32) void {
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

fn scene_star_rail(t: f32) void {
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

fn scene_mist_valley(t: f32) void {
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

fn scene_ocean_beacon(t: f32) void {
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