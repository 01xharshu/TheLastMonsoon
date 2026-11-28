extends RefCounted
func build(b: Node3D, wall: Node3D) -> void:
	# Broad masonry gun bay supports the weight down to courtyard grade.
	b.piece(wall,"GunBaySupport",Vector3(-49,2.35,-28),Vector3(7,4.7,12),b.brick)
	b.piece(wall,"GunBayPaving",Vector3(-49,4.7,-28),Vector3(7,.2,12),b.stone)
	b.piece(wall,"GunBayInnerRail",Vector3(-45.5,5.25,-28),Vector3(.18,.9,12),b.wood)
	for side in [-1.0,1.0]:
		# Existing west climb/landing stays open; cannon has an outward embrasure.
		for span in [[-45.0,-32.0],[-24.0,-2.0],[8.0,45.0]]:
			b.piece(wall,"OuterParapet",Vector3(side*52,5.25,(span[0]+span[1])*.5),Vector3(.45,.9,span[1]-span[0]),b.brick)
		for span in [[-45.0,-34.0],[-22.0,2.0],[8.0,45.0]]:
			b.piece(wall,"InnerGuardRail",Vector3(side*48.55,5.25,(span[0]+span[1])*.5),Vector3(.14,.9,span[1]-span[0]),b.wood)
		for z in [-42.0,-18.0,22.0,42.0]:b.piece(wall,"WalkCorbel",Vector3(side*50.1,3.8,z),Vector3(3,1.6,1),b.brick)
		if side>0:
			for i in 24:b.piece(wall,"EastWallStair",Vector3(47.2,.1+i*.1,-5+i*.38),Vector3(2,.2+i*.2,.4),b.stone)
			b.piece(wall,"EastStairLanding",Vector3(48.2,4.65,5.1),Vector3(4.4,.3,3),b.stone)
	# Join both side ramparts across the south wall.
	b.piece(wall,"SouthWallWalk",Vector3(0,4.62,46.3),Vector3(104,.36,3.5),b.stone)
	b.piece(wall,"SouthOuterParapet",Vector3(0,5.25,48),Vector3(104,.9,.3),b.brick)
	b.piece(wall,"SouthInnerParapet",Vector3(0,5.25,44.55),Vector3(95,.9,.3),b.brick)
	# Gate lintel requires a raised bridge, reached by low masonry steps.
	for side in [-1.0,1.0]:
		b.piece(wall,"NorthWallWalk",Vector3(side*29,4.62,-46.3),Vector3(46,.36,3.5),b.stone)
		b.piece(wall,"NorthOuterParapet",Vector3(side*29,5.25,-48),Vector3(46,.9,.18),b.wood)
		b.piece(wall,"NorthInnerParapet",Vector3(side*26.75,5.25,-44.55),Vector3(41.5,.9,.18),b.wood)
		for i in 6:b.piece(wall,"GateBridgeStep",Vector3(side*(6.2-i*.4),4.8+(i+1)*.1333*.5,-46.3),Vector3(.45,(i+1)*.1333,3.5),b.stone)
	b.piece(wall,"GateBridge",Vector3(0,5.5,-46.3),Vector3(8,.2,3.5),b.stone)
	for z in [-48.0,-44.55]:b.piece(wall,"GateBridgeRail",Vector3(0,6.05,z),Vector3(8,.9,.2),b.wood)
