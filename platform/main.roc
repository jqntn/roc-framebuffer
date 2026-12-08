platform ""
	requires {
		[State : state] for init : () -> state,
		size : () -> { width : I32, height : I32 },
		update! : State => State,
		pixel : State, I32, I32, I32, I32 -> U32,
	}
	exposes [Fb]
	packages {}
	provides { "roc_init": init_for_host, "roc_pixel": pixel_for_host, "roc_size": size_for_host, "roc_update": update_for_host! }
	hosted {
		"roc_fb_key": Fb.key!,
		"roc_fb_mouse": Fb.mouse!,
		"roc_fb_time": Fb.time!,
	}
	targets: {
		inputs_dir: "targets/",
		x64win: { inputs: ["host.lib", app, "kernel32.lib", "user32.lib", "gdi32.lib", "ucrtbase.lib", "ntdll.lib", "dwmapi.lib"] },
		arm64win: { inputs: ["host.lib", app, "kernel32.lib", "user32.lib", "gdi32.lib", "ucrtbase.lib", "ntdll.lib", "dwmapi.lib"] },
		x64glibc: { inputs: ["Scrt1.o", "crti.o", "libhost.a", app, "crtn.o", "libc.so", "libX11.so"] },
		arm64glibc: { inputs: ["Scrt1.o", "crti.o", "libhost.a", app, "crtn.o", "libc.so", "libX11.so"] },
		x64mac: { inputs: ["libhost.a", app] },
		arm64mac: { inputs: ["libhost.a", app] },
	}

import Fb

init_for_host : () -> Box(State)
init_for_host = || Box.box(init())

size_for_host : () -> { width : I32, height : I32 }
size_for_host = size

update_for_host! : Box(State) => Box(State)
update_for_host! = |state| Box.box(update!(Box.unbox(state)))

pixel_for_host : Box(State), I32, I32, I32, I32 -> U32
pixel_for_host = |state, x, y, width, height| pixel(Box.unbox(state), x, y, width, height)
