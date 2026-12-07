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
extern fn calloc(n: usize, size: usize) ?*anyopaque;
extern fn realloc(ptr: *anyopaque, size: usize) ?*anyopaque;
extern fn free(ptr: *anyopaque) void;
extern fn write(fd: c_int, buf: [*]const u8, len: c_uint) c_int;
extern fn exit(code: c_int) noreturn;
extern fn roc_main() void;

const RocList = extern struct { bytes: ?[*]u32, len: usize, cap: usize };
const Mouse = extern struct { x: i32, y: i32, down: bool };
const Update = extern struct { pixels: RocList, open: bool };

var f: Fenster = undefined;
var last: i64 = 0;
var t0: i64 = 0;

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

export fn roc_fb_open(w: u64, h: u64) RocList {
    if (w == 0 or h == 0 or w > 8192 or h > 8192) die("open!: width and height must be in 1..8192");
    const n: usize = @intCast(w * h);
    const mem: [*]usize = @ptrCast(@alignCast(calloc(1, @sizeOf(usize) + n * 4) orelse die("out of memory")));
    mem[0] = 1;
    f = .{ .title = "Roc", .width = @intCast(w), .height = @intCast(h), .buf = @ptrCast(mem + 1) };
    if (fenster_open(&f) != 0) die("open!: could not open a window");
    last = fenster_time();
    t0 = last;
    return .{ .bytes = f.buf, .len = n, .cap = n << 1 };
}

export fn roc_fb_update(pixels: RocList) Update {
    if (pixels.len < @as(usize, @intCast(f.width * f.height))) die("update!: pixels must have width * height entries");
    f.buf = pixels.bytes.?;
    const open = fenster_loop(&f) == 0;
    if (builtin.os.tag == .windows) {
        _ = DwmFlush();
    } else {
        const elapsed = fenster_time() - last;
        if (elapsed < 16) fenster_sleep(16 - elapsed);
        last = fenster_time();
    }
    return .{ .pixels = pixels, .open = open };
}

export fn roc_fb_mouse() Mouse {
    return .{ .x = f.x, .y = f.y, .down = f.mouse != 0 };
}

export fn roc_fb_time() u64 {
    return @intCast(@max(0, fenster_time() - t0));
}

export fn roc_fb_key(k: u8) bool {
    return f.keys[k] != 0;
}

fn start() callconv(.c) c_int {
    roc_main();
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
