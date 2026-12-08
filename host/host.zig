const std = @import("std");
const builtin = @import("builtin");

const Fenster = extern struct {
    title: [*:0]const u8,
    width: c_int,
    height: c_int,
    buf: [*]u32,
    keys: [256]c_int = @splat(0),
    mod: c_int = 0,
    x: c_int = 0,
    y: c_int = 0,
    mouse: c_int = 0,
    native: [4]usize = @splat(0),
};

extern fn fenster_open(f: *Fenster) c_int;
extern fn fenster_loop(f: *Fenster) c_int;
extern fn fenster_time() i64;
extern fn fenster_sleep(ms: i64) void;
extern fn DwmFlush() c_long;
extern fn malloc(size: usize) ?*anyopaque;
extern fn realloc(ptr: *anyopaque, size: usize) ?*anyopaque;
extern fn free(ptr: *anyopaque) void;
extern fn write(fd: c_int, buf: [*]const u8, len: c_uint) c_int;
extern fn exit(code: c_int) noreturn;
extern fn roc_size() Size;
extern fn roc_init() Frame;
extern fn roc_update(state: *anyopaque, items: RocList) Frame;
extern fn roc_pixel(state: *anyopaque, items: RocList, x: i32, y: i32, w: i32, h: i32) u32;

const Size = extern struct { height: i32, width: i32 };
const Mouse = extern struct { x: i32, y: i32, down: bool };
const RocList = extern struct { bytes: ?[*]u8, len: usize, cap: usize };
const Frame = extern struct { items: RocList, state: *anyopaque };

var f: Fenster = undefined;
var t0: i64 = 0;
var next_row: std.atomic.Value(usize) = .init(0);

fn rows(state: *anyopaque, items: RocList) void {
    const w: usize = @intCast(f.width);
    while (true) {
        const y = next_row.fetchAdd(1, .monotonic);
        if (y >= f.height) return;
        for (f.buf[y * w ..][0..w], 0..) |*p, x| p.* = roc_pixel(state, items, @intCast(x), @intCast(y), f.width, f.height);
    }
}

fn refcount(box: *anyopaque) *isize {
    return @ptrFromInt(@intFromPtr(box) - @sizeOf(isize));
}

fn listRefcount(list: RocList) ?*isize {
    if (list.cap == 0) return null;
    const data = if (list.cap & 1 != 0) list.cap & ~@as(usize, 1) else @intFromPtr(list.bytes);
    if (data == 0) return null;
    return @ptrFromInt(data - @sizeOf(isize));
}

fn print(prefix: []const u8, bytes: [*]const u8, len: usize) void {
    _ = write(2, prefix.ptr, @intCast(prefix.len));
    _ = write(2, bytes, @intCast(len));
    _ = write(2, "\n", 1);
}

fn die(msg: []const u8) noreturn {
    print("roc-framebuffer: ", msg.ptr, msg.len);
    exit(1);
}

export fn roc_alloc(len: usize, _: usize) *anyopaque {
    return malloc(len) orelse die("out of memory");
}

export fn roc_realloc(ptr: *anyopaque, len: usize, _: usize) *anyopaque {
    return realloc(ptr, len) orelse die("out of memory");
}

export fn roc_dealloc(ptr: *anyopaque, _: usize) void {
    free(ptr);
}

export fn roc_dbg(bytes: [*]const u8, len: usize) void {
    print("[dbg] ", bytes, len);
}

export fn roc_expect_failed(bytes: [*]const u8, len: usize) void {
    print("expect failed: ", bytes, len);
}

export fn roc_crashed(bytes: [*]const u8, len: usize) void {
    print("Roc crashed: ", bytes, len);
    exit(1);
}

export fn roc_fb_mouse() Mouse {
    return .{ .x = f.x, .y = f.y, .down = f.mouse != 0 };
}

export fn roc_fb_key(k: u8) bool {
    return f.keys[k] != 0;
}

export fn roc_fb_time() u64 {
    return @intCast(@max(0, fenster_time() - t0));
}

fn start() callconv(.c) c_int {
    const size = roc_size();
    if (size.width < 1 or size.height < 1 or size.width > 8192 or size.height > 8192) die("size: width and height must be in 1..8192");
    const n: usize = @intCast(size.width * size.height);
    const buf: [*]u32 = @ptrCast(@alignCast(malloc(n * 4) orelse die("out of memory")));
    f = .{ .title = "Roc", .width = size.width, .height = size.height, .buf = buf };
    if (fenster_open(&f) != 0) die("could not open a window");
    var pool: std.Io.Threaded = .init(std.heap.c_allocator, .{});
    const io = pool.io();
    const workers = std.Thread.getCpuCount() catch 1;
    t0 = fenster_time();
    var last = t0;
    var frame = roc_init();
    while (true) {
        frame = roc_update(frame.state, frame.items);
        refcount(frame.state).* = 0;
        const items_rc = listRefcount(frame.items);
        const items_count = if (items_rc) |rc| rc.* else 0;
        if (items_rc) |rc| rc.* = 0;
        next_row.store(0, .monotonic);
        var group: std.Io.Group = .init;
        for (1..workers) |_| group.async(io, rows, .{ frame.state, frame.items });
        rows(frame.state, frame.items);
        group.await(io) catch {};
        if (items_rc) |rc| rc.* = items_count;
        refcount(frame.state).* = 1;
        if (fenster_loop(&f) != 0) break;
        if (builtin.os.tag == .windows) {
            _ = DwmFlush();
        } else {
            const elapsed = fenster_time() - last;
            if (elapsed < 16) fenster_sleep(16 - elapsed);
            last = fenster_time();
        }
    }
    exit(0);
}

const tls = struct {
    export var _tls_index: u32 = 0xFFFFFFFF;
    export var _tls_start: ?*anyopaque linksection(".tls") = null;
    export var _tls_end: ?*anyopaque linksection(".tls$ZZZ") = null;
    export var __xl_a: ?*const anyopaque linksection(".CRT$XLA") = null;
    export var __xl_z: ?*const anyopaque linksection(".CRT$XLZ") = null;
    export const _tls_used linksection(".rdata$T") = extern struct {
        start: *?*anyopaque,
        end: *?*anyopaque,
        index: *u32,
        callbacks: [*]?*const anyopaque,
        zero_fill: u32 = 0,
        characteristics: u32 = 0,
    }{ .start = &_tls_start, .end = &_tls_end, .index = &_tls_index, .callbacks = @as([*]?*const anyopaque, @ptrCast(&__xl_a)) + 1 };
};

comptime {
    @export(&start, .{ .name = if (builtin.os.tag == .windows) "mainCRTStartup" else "main" });
    if (builtin.os.tag == .windows) _ = tls;
}
