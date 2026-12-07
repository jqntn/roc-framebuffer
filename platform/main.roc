platform ""
	requires {
		main! : () => {}
	}
	exposes [Fb]
	packages {}
	provides { "roc_main": main_for_host! }
	hosted {
		"roc_fb_key": Fb.key!,
		"roc_fb_mouse": Fb.mouse!,
		"roc_fb_open": Fb.open!,
		"roc_fb_time": Fb.time!,
		"roc_fb_update": Fb.update!,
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

main_for_host! : () => {}
main_for_host! = main!
