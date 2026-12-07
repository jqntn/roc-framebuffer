app [main!] { pf: platform "../platform/main.roc" }

import pf.Fb

main! = || {
	Fb.open!(320, 240)
	var $t = 0
	while Fb.update!(frame($t, Fb.mouse!())) {
		$t = $t + 1
	}
}

frame : U32, { x : I32, y : I32, down : Bool } -> List(U32)
frame = |t, mouse| List.repeat(0, 320 * 240).map_with_index(
	|_, i| {
		x = (i % 320).to_i32_wrap()
		y = (i // 320).to_i32_wrap()
		if (x - mouse.x).abs() < 8 and (y - mouse.y).abs() < 8 {
			if (mouse.down) 0xFF4040 else 0xFFFFFF
		} else {
			(x.to_u32_wrap() + t) % 256 * 0x10000 + (y.to_u32_wrap() + t * 2) % 256 * 0x100 + 128
		}
	},
)
