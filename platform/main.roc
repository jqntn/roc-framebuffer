platform ""
	requires {
		size : () -> { width : I32, height : I32 },
		pixel : I32, I32, I32, I32, U64, { x : I32, y : I32, down : Bool } -> U32,
	}
	exposes []
	packages {}
	provides { "roc_pixel": pixel_for_host, "roc_size": size_for_host }
	hosted {}
	targets: {
		inputs_dir: "targets/",
		x64win: { inputs: ["host.lib", app, "kernel32.lib", "user32.lib", "gdi32.lib", "ucrtbase.lib", "ntdll.lib", "dwmapi.lib"] },
		arm64win: { inputs: ["host.lib", app, "kernel32.lib", "user32.lib", "gdi32.lib", "ucrtbase.lib", "ntdll.lib", "dwmapi.lib"] },
		x64glibc: { inputs: ["Scrt1.o", "crti.o", "libhost.a", app, "crtn.o", "libc.so", "libX11.so"] },
		arm64glibc: { inputs: ["Scrt1.o", "crti.o", "libhost.a", app, "crtn.o", "libc.so", "libX11.so"] },
		x64mac: { inputs: ["libhost.a", app] },
		arm64mac: { inputs: ["libhost.a", app] },
	}

size_for_host : () -> { width : I32, height : I32 }
size_for_host = size

pixel_for_host : I32, I32, I32, I32, U64, { x : I32, y : I32, down : Bool } -> U32
pixel_for_host = pixel
