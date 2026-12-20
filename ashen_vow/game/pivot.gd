extends RefCounted
# A single front-facing exposure straddles the facing change, holding the
# camera-space grip and cape steady while the gameplay facing changes.
const TEX=preload("res://art/poses/turn.png")
const BODY=308.0
const FRAMES=[
	[Rect2(118,49,315,359),Vector2(276,390),Vector2(334,181),Vector2(0.0055,-0.006),Vector2(368,143),Vector2(292,238)],
	[Rect2(730,38,360,370),Vector2(881,390),Vector2(980,155),Vector2(0.0028,-0.0029),Vector2(1060,64),Vector2(897,238)],
	[Rect2(1334,45,330,363),Vector2(1486,390),Vector2(1561,176),Vector2(0.004,-0.004),Vector2(1623,116),Vector2(1501,239)],
	[Rect2(122,454,296,378),Vector2(278,813),Vector2(337,635),Vector2(0,-0.0034),Vector2(326,486),Vector2(344,642)],
	[Rect2(730,458,317,374),Vector2(888,813),Vector2(890,651),Vector2(0.007,0),Vector2(957,651),Vector2(886,652)],
	[Rect2(1335,462,314,370),Vector2(1490,813),Vector2(1555,627),Vector2(0.008,-0.013),Vector2(1566,604),Vector2(1540,655)]
]
