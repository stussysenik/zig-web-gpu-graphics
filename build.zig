const std = @import("std");

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});
    const target = b.standardTargetOptions(.{
        .default_target = .{ .cpu_arch = .wasm32, .os_tag = .freestanding },
    });

    const module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    module.single_threaded = true;
    module.export_symbol_names = &[_][]const u8{
        "init",
        "render",
        "resize",
        "set_scene",
        "set_seed",
        "get_width",
        "get_height",
        "get_frame_ptr",
        "get_frame_size",
        "get_label_ptr",
        "get_label_len",
        "get_scene_count",
    };

    const exe = b.addExecutable(.{
        .name = "renderer",
        .root_module = module,
    });

    exe.entry = .disabled;

    const wasm = b.addInstallArtifact(exe, .{
        .dest_dir = .{ .override = .{ .custom = "public" } },
    });

    b.default_step.dependOn(&wasm.step);
}
