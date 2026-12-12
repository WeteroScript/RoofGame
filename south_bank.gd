extends RefCounted

# A continuous extension of the road from the river bridge.
func build(city: RefCounted) -> void:
	var w: Node3D = city.world
	city.avenue(Vector2(61,293),Vector2(61,408))
	city.avenue(Vector2(-134,352),Vector2(290,352))
	for x in [-134,290]:
		city.avenue(Vector2(x,304),Vector2(x,408))
	city.crossing(Vector2(61,352))
	city.add_sign("←  САДОВЫЙ     •     ВЕРФИ  →",Vector3(61,3,308),0.015,PI)
	# To a player approaching from the north, west is on the right.
	city.district("ВЕРФИ",Vector3(-37,0,323),Vector2(164,44))
	city.district("САДОВЫЙ",Vector3(174,0,324),Vector2(184,40))
	for x in range(-120,290,24):
		w._tree(Vector3(x,0,362),5.4)
		w._bench(Vector3(x+3,0,362),0)
	for x in [-98,-52,-6]:
		var at := Vector3(x,0,317)
		w._box(at+Vector3.UP*5,Vector3(34,10,20),"#94614e",true)
		for bay in 4:
			var dx := (bay-1.5)*8.5
			w._box(at+Vector3(dx,10.6,0),Vector3(8.7,0.24,21),"#53616a",false)
			w._box(at+Vector3(dx,10.25,10),Vector3(8.1,0.50,0.12),"#7198aa")
			w._box(at+Vector3(dx,3,10.1),Vector3(6,6,0.22),"#36434a",true)
			for rib in 6:
				w._box(at+Vector3(dx,0.45+rib,10.24),Vector3(5.96,0.065,0.07),"#86989b")
			w._box(at+Vector3(dx,8,10.1),Vector3(6.7,2.4,0.2),"#547580")
		city.add_sign("АНГАР  %02d" % (1+roundi((x+98)/46.0)),at+Vector3(0,6.45,10.22),0.013)
		# Gantry cranes and cargo stacks frame a walkable freight yard.
		for dx in [-11,11]:
			var foot := Vector3(x+dx,0,388)
			w._box(foot+Vector3.UP*9,Vector3(1.1,18,1.1),"#d0a269",true)
			w._box(foot+Vector3.UP*0.5,Vector3(1.7,1,6),"#36434a",true)
			w._rod(foot+Vector3.UP*12,foot+Vector3(-dx*0.51,18,0),0.28,"#d0a269")
		w._box(Vector3(x,18.3,388),Vector3(29,1.3,1.7),"#d0a269",true)
		w._box(Vector3(x+7,16.3,388),Vector3(3.2,2.7,2.5),"#547580",true)
		for row in 3:
			for col in 2:
				var p := Vector3(x-4+col*8,1.35,375+row*5)
				var paint: String = ["#a87654","#34576a","#42775f"][(row+col)%3]
				w._box(p,Vector3(7,2.7,3),paint,true)
				for rib in 8:
					w._box(p+Vector3(rib*0.85-3,0,-1.52),Vector3(0.10,2.60,0.06),"#53616a")
	city.walkway(Vector3(-32,0,401),Vector2(191,5))
	# Market pavilions, gardens and playable dwellings.
	for x in [110,164,218,269]:
		w._lawn(Vector2(x,389),Vector2(39,44))
		city.walkway(Vector3(x,0,376),Vector2(4,32))
		for side in [-1,1]:
			w._tree(Vector3(x+side*12,0,374),6.5)
			w._bench(Vector3(x+side*7,0,379),PI)
		if x in [110,218]:
			w._add_house(9 if x==110 else 12,Vector3(x,0,393),PI,"Garden%d" % x)
		else:
			w._playground(Vector3(x,0,398),Vector2(22,18))
		for side in [-1,1]:
			var at := Vector3(x+side*8,0,324)
			w._box(at+Vector3(0,0.55,0),Vector3(9,1.1,2.4),"#90684c",true)
			for dx in [-4,4]:
				w._box(at+Vector3(dx,1.65,0),Vector3(0.14,3.3,0.14),"#36434a",true)
			for rib in 10:
				w._box(at+Vector3(rib-4.5,3.3,0),Vector3(1,0.14,5),"#dedbd1" if rib%2==0 else "#42775f",true)
			for crate in 5:
				w._box(at+Vector3(crate*1.35-2.7,1.27,0),Vector3(1.2,0.34,1.4),"#d0a269" if crate%2 else "#a87654")
	city.walkway(Vector3(185,0,336),Vector2(199,5))
