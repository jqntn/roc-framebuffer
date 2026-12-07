app [main!] { pf: platform "../platform/main.roc" }

import pf.Fb

width = 1280
height = 720

main! = || {
	Fb.open!(width, height)
	while Fb.update!(frame((Fb.time!() * 60 // 1000).to_u32_wrap(), Fb.mouse!())) {}
}

frame : U32, { x : I32, y : I32, down : Bool } -> List(U32)
frame = |t, mouse| List.repeat(0, width * height).map_with_index(
	|_, i| {
		x = (i % width).to_i32_wrap()
		y = (i // width).to_i32_wrap()
		if (x - mouse.x).abs() < 8 and (y - mouse.y).abs() < 8 {
			if (mouse.down) 0xFF4040 else 0xFFFFFF
		} else {
			(x.to_u32_wrap() + t) % 256 * 0x10000 + (y.to_u32_wrap() + t * 2) % 256 * 0x100 + 128
		}
	},
)
