extends Node2D

func _process(_delta):
	if visible: queue_redraw()

func _draw():
	var t: float=get_node("../..").clock
	var glow: Texture2D=$"../Crypt".glow
	for spec in [[212,240,Color("ff872e88")],[428,223,Color("a366ff90")],[576,231,Color("ffb33880")],[84,226,Color("ffc16045")]]:
		var center:=Vector2(spec[0],spec[1])
		var r:=52+6*sin(t*5+center.x)
		draw_texture_rect(glow,Rect2(center-Vector2.ONE*r,Vector2.ONE*r*2),false,spec[2])
		for i in 12:
			var z:=fposmod(i*13+t*19,62)
			var p:=center+Vector2(sin(i*22+t)*20,14-z)
			draw_rect(Rect2(p,Vector2.ONE*1.4),Color(spec[2],1-z/62))
	for i in 48:
		var p:=Vector2(575,237)+Vector2.from_angle(t*1.7+i*TAU/48)*(21+6*sin(i*0.78+t))
		draw_circle(p,0.9,Color("ffe59c"))

