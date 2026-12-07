Fb := [].{
	open! : U64, U64 => {}
	update! : List(U32) => Bool
	mouse! : () => { x : I32, y : I32, down : Bool }
	key! : U8 => Bool
	time! : () => U64
}
