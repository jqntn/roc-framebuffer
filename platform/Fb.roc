Fb := [].{
	open! : U64, U64 => List(U32)
	update! : List(U32) => { open : Bool, pixels : List(U32) }
	mouse! : () => { x : I32, y : I32, down : Bool }
	key! : U8 => Bool
	time! : () => U64
}
