extends RefCounted
## A central circulation aisle runs beside the east rooms. The upper east
## façade stays clear for the existing window route and the cellar has its own lane.
const WEST := 1.65
const EAST := 9.65
const REAR := -10.25
const FRONT := 11.2

static func furnish(b: Node3D) -> void:
	for level in 2:
		var y: float = level * b.floor_y
		_long_wall(b, y, EAST, [])
		_long_wall(b, y, WEST, [
			{"z": -7.3, "name": "RegisterStore%d" % level, "access": "outer_bolt"},
			{"z": 1.1, "name": "DutyChamber%d" % level, "access": "inside_latch"},
			{"z": 8.3, "name": "ReportChamber%d" % level, "access": "ordinary"}])
		_cross_wall(b, y, REAR)
		_cross_wall(b, y, -3.8)
		_cross_wall(b, y, 4.7, "StaffConnectingDoor%d" % level)
		_cross_wall(b, y, FRONT)
		_register_store(b, y)
		_duty_room(b, y)
		_report_room(b, y)
	preload("res://world/suryagarh/settlements/police_refinement.gd").lamp(b, "UpperPassageOilLamp",
		Vector3(-2.2,b.floor_y+2.45,-5.75),6.0,b.floor_y+5.0)
	b.set_meta("station_east_chambers", ["register_store", "duty_chamber", "report_chamber"])

static func _long_wall(b: Node3D, y: float, x: float, openings: Array) -> void:
	var cursor := REAR
	for opening in openings:
		var z: float = opening.z
		_wall(b, Vector3(x, y, (cursor + z - .93) * .5), Vector2(.26, z - .93 - cursor))
		_header(b, Vector3(x, y, z), true)
		_door(b, Vector3(x, y, z), -PI * .5, opening.name, opening.access)
		cursor = z + .93
	_wall(b, Vector3(x, y, (cursor + FRONT) * .5), Vector2(.26, FRONT - cursor))

static func _cross_wall(b: Node3D, y: float, z: float, link: String = "") -> void:
	if link.is_empty():
		_wall(b, Vector3((WEST+EAST)*.5, y, z), Vector2(EAST-WEST, .26))
		return
	var x := 4.5
	_wall(b, Vector3((WEST+x-.93)*.5, y, z), Vector2(x-.93-WEST, .26))
	_wall(b, Vector3((EAST+x+.93)*.5, y, z), Vector2(EAST-x-.93, .26))
	_header(b, Vector3(x, y, z), false)
	_door(b, Vector3(x, y, z), 0.0, link, "staff_link")

static func _wall(b: Node3D, at: Vector3, size: Vector2) -> void:
	b.piece(b, "ChamberLimePartition", at+Vector3.UP*2.64, Vector3(size.x, 5.28, size.y), b.plaster)
	b.piece(b, "ChamberStoneSkirting", at+Vector3.UP*.14, Vector3(size.x+.04,.28,size.y+.04), b.stone, false)

static func _header(b: Node3D, at: Vector3, sideways: bool) -> void:
	b.piece(b, "ChamberMasonryHeader", at + Vector3.UP*3.76,
		Vector3(.26,3.04,1.86) if sideways else Vector3(1.86,3.04,.26), b.plaster)

static func _door(b: Node3D, at: Vector3, yaw: float, label: String, access: String) -> void:
	var door := preload("res://world/suryagarh/settlements/station_office_door.gd").new()
	door.name = label
	door.width = 1.78
	door.height = 2.25
	door.night_lock = false
	door.auto_open_at_dawn = false
	door.opened = access == "ordinary"
	door.inside_only = access == "inside_latch"
	door.station_external_bolt = access == "outer_bolt"
	door.manual_locked = door.station_external_bolt
	door.locked = door.manual_locked
	door.label_name = ("register store" if door.station_external_bolt else "duty chamber" if door.inside_only else "staff passage" if access == "staff_link" else "report chamber")
	# Park the open leaves on the room face, clear of the masonry plane.
	var offset := Basis(Vector3.UP, yaw) * Vector3(0,0,-.22)
	door.position = at + offset - Vector3.RIGHT * door.width * .5
	b.add_child(door, true)
	door.build(b.wood)
	door.rotation.y = yaw
	for side in [-1.0, 1.0]:
		b.piece(door, "ChamberJamb", Vector3(side*.925,1.12,0), Vector3(.09,2.26,.32),b.wood,false)
	b.piece(door, "ChamberDoorHead", Vector3(0,2.25,0),Vector3(1.93,.12,.32),b.wood,false)
	if door.station_external_bolt:
		b.piece(door.leaf_pivots[0], "CorridorIronBolt", Vector3(.75,1.2,.10),Vector3(.26,.035,.06),b.iron,false)

static func _register_store(b: Node3D, y: float) -> void:
	for z in [-8.5,-5.6]:
		for shelf in 4:
			var height := y + .45 + shelf * .48
			b.piece(b, "RegisterRackShelf", Vector3(8.9,height,z),Vector3(.72,.07,2.3),b.wood)
			for file in 5:
				b.piece(b, "TiedStationRegister", Vector3(8.9,height+.12,z-.85+file*.4),Vector3(.48,.15,.28),b.ochre,false)
		for end in [-1.0,1.0]:
			b.piece(b, "RegisterRackUpright", Vector3(8.9,y+1.05,z+end*1.15),Vector3(.68,2.1,.10),b.wood)
		b.piece(b, "SealedRecordChest", Vector3(6.8,y+.33,z),Vector3(1.0,.66,.63),b.wood)

static func _duty_room(b: Node3D, y: float) -> void:
	var detail := preload("res://world/suryagarh/settlements/police_refinement.gd")
	preload("res://world/suryagarh/settlements/official_desk.gd").build(b,b,Vector3(7.55,y,-.85),PI)
	detail.chair(b,Vector3(7.55,y,.27))
	detail.papers(b,Vector3(7.35,y+.93,-.85))
	b.piece(b, "DutyBench", Vector3(8.85,y+.42,2.65),Vector3(.61,.15,2.0),b.wood)
	for z in [1.96, 3.34]:
		b.piece(b, "DutyBenchLeg", Vector3(8.85,y+.17,z),Vector3(.47,.34,.12),b.wood,false)
	b.piece(b, "DutyChest", Vector3(7.9,y+.33,-3.08),Vector3(1.3,.66,.60),b.wood)
	for hook in 4:
		b.piece(b, "DutyTimberPeg", Vector3(5.7+hook*.42,y+1.66,-3.62),Vector3(.065,.07,.19),b.wood,false)
	detail.lamp(b, "DutyChamberOilLamp", Vector3(6.5,y+2.25,.85),5.0,y+5.0)
	_wall_register_board(b, y, -3.64, 5.55)

static func _report_room(b: Node3D, y: float) -> void:
	var detail := preload("res://world/suryagarh/settlements/police_refinement.gd")
	preload("res://world/suryagarh/settlements/official_desk.gd").build(b,b,Vector3(7.6,y,6.12),PI)
	detail.chair(b,Vector3(7.6,y,5.35))
	detail.papers(b,Vector3(7.36,y+.93,6.12))
	b.piece(b, "ReportVisitorsBench", Vector3(5.95,y+.42,10.6),Vector3(2.65,.14,.58),b.wood)
	detail.lamp(b, "ReportChamberOilLamp", Vector3(6.4,y+2.25,8.0),5.0,y+5.0)
	_wall_register_board(b, y, 4.87, 7.6)
	for col in 3:
		b.piece(b, "ReportRegisterBundle", Vector3(8.64,y+.84,4.98+col*.27),Vector3(.32,.11,.21),b.ochre,false)
	b.piece(b, "ReportSideShelf", Vector3(8.64,y+.74,5.27),Vector3(.51,.08,1.06),b.wood)
	for x in [4.97,6.93]:
		b.piece(b, "ReportVisitorsBenchLeg", Vector3(x,y+.17,10.6),Vector3(.11,.34,.45),b.wood,false)


static func _wall_register_board(b: Node3D, y: float, z: float, x: float) -> void:
	b.piece(b, "ChamberNoticeBoard", Vector3(x,y+1.64,z),Vector3(1.22,.72,.065),b.wood,false)
	var paper: Material = b.material(Color(.71,.63,.45))
	for sheet in 3:
		b.piece(b, "DocketSlip", Vector3(x-.37+sheet*.36,y+1.63,z+.038),
			Vector3(.23,.39,.01),paper,false)
