const std = @import("std");

pub fn build(b: *std.Build) void {
    const native = b.graph.host;
    const os = native.result.os.tag;
    const arch = native.result.cpu.arch;
    const target = if (os == .windows) b.resolveTargetQuery(.{ .cpu_arch = arch, .os_tag = .windows, .abi = .gnu }) else native;
    const dir = b.fmt("platform/targets/{s}{s}", .{
        if (arch == .aarch64) "arm64" else "x64",
        switch (os) {
            .windows => "win",
            .linux => "glibc",
            .macos => "mac",
            else => @panic("unsupported OS"),
        },
    });

    const host = b.addLibrary(.{ .name = "host", .linkage = .static, .root_module = b.createModule(.{
        .root_source_file = b.path("host/host.zig"),
        .target = target,
        .optimize = .ReleaseFast,
        .link_libc = true,
    }) });
    host.root_module.addCSourceFile(.{ .file = b.path("vendor/fenster/fenster.h"), .language = .c });
    host.bundle_compiler_rt = true;

    const out = b.addUpdateSourceFiles();
    out.addCopyFileToSource(host.getEmittedBin(), b.fmt("{s}/{s}", .{ dir, if (os == .windows) "host.lib" else "libhost.a" }));
    b.getInstallStep().dependOn(&out.step);

    switch (os) {
        .windows => for ([_][]const u8{ "kernel32.def.in", "user32.def.in", "gdi32.def", "ucrtbase.def.in", "ntdll.def.in", "dwmapi.def" }) |def_in| {
            const name = def_in[0..std.mem.indexOfScalar(u8, def_in, '.').?];
            const cpp = std.Build.Step.Run.create(b, "zig cc");
            cpp.addFileArg(.zig_exe);
            cpp.addArgs(&.{ "cc", "-E", "-P", "-w", "-x", "c", "-target", b.fmt("{t}-windows-gnu", .{arch}), "-I" });
            cpp.addDirectoryArg(std.Build.LazyPath.zig_lib.path(b, "libc/mingw/def-include"));
            cpp.addFileArg(std.Build.LazyPath.zig_lib.path(b, b.fmt("libc/mingw/lib-common/{s}", .{def_in})));
            cpp.addArg("-o");
            const def = cpp.addOutputFileArg(b.fmt("{s}.def", .{name}));
            const dlltool = std.Build.Step.Run.create(b, "zig dlltool");
            dlltool.addFileArg(.zig_exe);
            dlltool.addArgs(&.{ "dlltool", "-m", if (arch == .aarch64) "arm64" else "i386:x86-64", "-d" });
            dlltool.addFileArg(def);
            dlltool.addArg("-l");
            out.addCopyFileToSource(dlltool.addOutputFileArg(b.fmt("{s}.lib", .{name})), b.fmt("{s}/{s}.lib", .{ dir, name }));
        },
        .linux => b.getInstallStep().dependOn(&b.addSystemCommand(&.{ "sh", "-c", "mkdir -p $0 && for f in Scrt1.o crti.o crtn.o libc.so libX11.so libX11-xcb.so libxcb.so libxcb-present.so; do cp -L \"$(cc -print-file-name=$f)\" $0/; done", dir }).step),
        .macos => b.getInstallStep().dependOn(&b.addSystemCommand(&.{ "sh", "-c", "s=$(xcrun --show-sdk-path) d=$0/../macos-sysroot && mkdir -p $d/usr/lib && cp $s/usr/lib/libSystem*.tbd $s/usr/lib/libobjc*.tbd $d/usr/lib/ && for f in AppKit CoreGraphics CoreVideo Foundation; do mkdir -p $d/System/Library/Frameworks/$f.framework && cp $s/System/Library/Frameworks/$f.framework/$f.tbd $d/System/Library/Frameworks/$f.framework/; done", dir }).step),
        else => unreachable,
    }
}
