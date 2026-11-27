extends Node
## Fictional Indian families; tenancy and coercion are separate from paid staff.
const Routine = preload("res://world/suryagarh/settlements/estate_person_routine.gd")
const Actor = preload("res://characters/npcs/households/household_npc_actor.gd")
var builder: Node3D
var routines: Array[Node] = []
var entrances: Dictionary = {}

func build(owner: Node3D) -> void:
	builder=owner
	var landowner:Node3D=owner.homes["LandownerHousehold"]
	var merchant:Node3D=owner.homes["MerchantHousehold"]
	_spouse(landowner,"Kamala",Vector3(-14.9,.24,3),Vector3(-7.5,0,4),Vector3(-14.9,.79,3.9),Vector3(-14.9,.94,2))
	_spouse(merchant,"Bimala",Vector3(1,.24,2),Vector3(-3.5,.24,-3.5),Vector3(1,.79,2.8),Vector3(1,1.10,1))
	_husband_home(landowner,"Landowner",Vector3(-12,.79,1.8),Vector3(-12,.94,0))
	_husband_home(merchant,"Merchant",Vector3(4.5,.79,1),Vector3(3,.94,0))
	_landowner_private_room(landowner)
	_tenant_family(landowner)
	for home in owner.homes.values():_staff_home_routes(home)
	_lamp(landowner,Vector3(-13.5,1.16,1.2))
	_lamp(merchant,Vector3(-4.8,1.16,1.2))
	# Bind the existing estate gate, keeping its surveyed location/architecture.
	var estate:=owner.get_parent().find_child("BhairavpurLandownerEstate",true,false)
	if estate != null:
		var gate:=estate.find_child("EntranceGate",true,false) as Node3D
		if gate != null:
			var travel:=owner.get_node("LandownerHouseholdCoach/HouseholdTravel")
			travel.home_door=gate
			travel.gate_for_coach=true
	for home in owner.homes.values():_coachman_home(home)
	for routine in routines: routine.set_physics_process(true)

func _actor(label: String,at: Vector3,female: bool,family: String,job: String) -> Node3D:
	var person:=Actor.new() as Node3D
	person.name=label;person.position=at
	person.set("movement_profile",&"female" if female else &"male")
	person.set("movement_enabled",false)
	person.set("patrol_distance",0.0)
	person.set_meta("family_id",family);person.set_meta("person_name",label)
	person.set_meta("social_role",job)
	person.add_to_group("estate_family_members")
	person.add_child(load("res://characters/npcs/estate_family/%s.glb"%("estate_woman" if female else "estate_man")).instantiate())
	builder.add_child(person)
	return person

func _routine(person: Node3D,points: Array[Vector3],seat_home: Vector3,seat_work: Vector3,bed: Vector3,job: String) -> Node:
	var routine:=Routine.new();routine.name=str(person.name)+"DailyRoutine"
	add_child(routine);routine.configure(person,points,seat_home,seat_work,bed,job)
	routines.append(routine)
	return routine

func _spouse(home: Node3D,label: String,start: Vector3,work: Vector3,seat: Vector3,bed: Vector3) -> void:
	var person:=_actor(label,home.to_global(start),true,str(home.name),"household management")
	# Richer household palettes affect garments only; the donor physique,
	# complete skin and opaque foundations stay identical beneath each outfit.
	for mesh:MeshInstance3D in person.find_children("*","MeshInstance3D",true,false):
		if "Estate fitted opaque cotton top" in str(mesh.name):
			var original:=mesh.get_active_material(0)
			if original is ShaderMaterial:
				var cloth:=original.duplicate() as ShaderMaterial
				cloth.set_shader_parameter("cloth_color",Color(.46,.27,.08) if label=="Kamala" else Color(.10,.17,.28))
				mesh.set_surface_override_material(0,cloth)
		elif "Wrapped sari lower drape" in str(mesh.name):
			var original:=mesh.get_active_material(0)
			if original is StandardMaterial3D:
				var cloth:=original.duplicate() as StandardMaterial3D
				cloth.albedo_color=Color(.28,.06,.06) if label=="Kamala" else Color(.08,.22,.20)
				mesh.set_surface_override_material(0,cloth)
	person.set_meta("spouse_id",str(home.name)+("Landowner" if home.name=="LandownerHousehold" else "Merchant"))
	var spouse:Node3D=builder.get_node(str(person.get_meta("spouse_id")))
	spouse.set_meta("family_id",str(home.name));spouse.set_meta("spouse_id",label)
	var points:Array[Vector3]=[home.to_global(start)]
	if home.name=="MerchantHousehold":
		points.append(home.to_global(Vector3(2.1,.24,2)))
		points.append(home.to_global(Vector3(2.1,.24,3.6)))
		points.append(home.to_global(Vector3(-.5,.24,3.6)))
		points.append(home.to_global(Vector3(-.5,.24,-3.5)))
	else:
		points.append(home.to_global(Vector3(-16.3,.24,3)))
		points.append(home.to_global(Vector3(-16.3,.24,-1.2)))
		points.append(home.to_global(Vector3(-9.5,.24,-1.2)))
		points.append(home.to_global(Vector3(-9.5,.24,1)))
		points.append(home.to_global(Vector3(-6.8,0,1)))
	points.append(home.to_global(work))
	var rest_offset:=Vector3(0,.55,1.65) if home.name=="MerchantHousehold" else Vector3(.9,.55,0)
	var daily:=_routine(person,points,home.to_global(seat),home.to_global(work+rest_offset),home.to_global(bed),"household management")
	# A dedicated mat/low stool supports the domestic midday rest.
	builder.piece(home,"DomesticWorkStool",work+rest_offset-Vector3(0,.19,0),Vector3(.55,.18,.55),builder.wood)
	builder.piece(home,"HouseholdAccountsTable",work+Vector3(0,.87,.85),Vector3(1.1,.14,.7),builder.wood)
	for x in [-.45,.45]:
		for z in [.59,1.11]:builder.piece(home,"AccountsTableLeg",work+Vector3(x,.40,z),Vector3(.10,.80,.10),builder.wood)
	builder.piece(home,"HouseholdAccountsLedger",work+Vector3(.16,.97,.60),Vector3(.30,.04,.22),builder.ochre,false)
	builder.piece(home,"FamilyEveningBench",seat-Vector3(0,.20,0),Vector3(1,.2,.55),builder.wood)
	builder.piece(home,"SpouseRopeCot",bed-Vector3(0,.19,0),Vector3(1.85,.18,.78),builder.wood)
	for x in [-.8,.8]:
		for z in [-.30,.30]:builder.piece(home,"SpouseCotLeg",bed+Vector3(x,-.53,z),Vector3(.10,.68,.10),builder.wood)
	var door:=home.get_node_or_null("EntranceDoor") as Node3D
	if door!=null: daily.doors.append(door)
	if home.name=="MerchantHousehold":
		var room_door:=preload("res://objects/hinged_door.gd").new()
		room_door.name="PrivateRoomDoor";room_door.width=3.2;room_door.height=2.6
		room_door.set_meta("estate_access_label","Private room")
		room_door.position=Vector3(-1.6,.24,-.85)
		room_door.build(builder.wood);home.add_child(room_door)
		daily.doors.append(room_door);entrances[room_door]=[person]

func _landowner_private_room(home: Node3D) -> void:
	# Close one existing ground-floor wing; retain the estate and its arcade.
	for z in [-2.0,8.0]:builder.piece(home,"PrivateWingEnd",Vector3(-13,1.89,z),Vector3(8,3.3,.18),builder.plaster)
	builder.piece(home,"PrivateWingFrontA",Vector3(-9,1.89,-1.15),Vector3(.18,3.3,1.7),builder.plaster)
	builder.piece(home,"PrivateWingFrontB",Vector3(-9,1.89,5.15),Vector3(.18,3.3,5.7),builder.plaster)
	builder.piece(home,"PrivateWingDoorHeader",Vector3(-9,3.19,1),Vector3(.18,.7,2.6),builder.plaster)
	var frame:=Node3D.new();frame.name="PrivateWingDoorFrame"
	frame.position=Vector3(-8.88,.24,1);frame.rotation.y=PI*.5;home.add_child(frame)
	var door:=preload("res://objects/hinged_door.gd").new()
	door.name="PrivateWingDoor";door.width=2.6;door.height=2.6;door.position.x=-1.3
	door.set_meta("estate_access_label","Private family room")
	door.build(builder.wood);frame.add_child(door)
	var wife:Node3D=builder.get_node("Kamala")
	var husband:Node3D=builder.get_node("LandownerHouseholdLandowner")
	entrances[door]=[wife,husband]
	for routine in routines:
		if routine.actor==wife:routine.doors.append(door)
	var travel:=builder.get_node("LandownerHouseholdCoach/HouseholdTravel")
	travel.home_passage_doors.append(door)

func _husband_home(home: Node3D,job: String,seat: Vector3,bed: Vector3) -> void:
	var person:Node3D=builder.get_node(str(home.name)+job)
	var points:Array[Vector3]=[person.global_position]
	var daily:=_routine(person,points,home.to_global(seat),home.to_global(seat),home.to_global(bed),"household management")
	daily.home_only=true;daily.externally_driven=true
	person.set_meta("domestic_routine",daily)
	builder.piece(home,"HusbandEveningBench",seat-Vector3(0,.2,0),Vector3(1,.2,.55),builder.wood)
	builder.piece(home,"HusbandCot",bed-Vector3(0,.19,0),Vector3(1.85,.18,.78),builder.wood)
	for x in [-.8,.8]:
		for z in [-.3,.3]:builder.piece(home,"HusbandCotLeg",bed+Vector3(x,-.53,z),Vector3(.1,.68,.1),builder.wood)

func _staff_home_routes(home: Node3D) -> void:
	var kitchen:Vector3=home.get_meta("kitchen_position")
	var quarter:Node3D=home.get_node("ServantQuarters")
	_lamp(quarter,Vector3(2.8,1.16,-2.65))
	var people:Array[Node3D]=[]
	var door:=preload("res://objects/hinged_door.gd").new()
	door.name="StaffEntrance";door.width=1.4;door.height=2.6
	door.set_meta("estate_access_label","Staff quarters")
	door.position=Vector3(-.7,.12,3.12);door.build(builder.wood);quarter.add_child(door)
	for job in ["Cook","WaterBearer"]:
		var person:Node3D=builder.get_node(str(home.name)+job)
		# The donor preview applies its patrol offset during _ready; use the
		# authored workstation rather than inheriting that displaced spawn.
		var work:=home.to_global(kitchen+(Vector3(1,.12,-1.9) if job=="Cook" else Vector3(3,0,4)))
		var x:float=-2 if job=="Cook" else 1
		var start:=home.to_global(kitchen+Vector3(x,.12,9.2))
		person.global_position=start
		person.set_meta("family_id",str(home.name)+"Staff")
		person.set_meta("social_role",job);person.set_meta("labour_terms","paid household service")
		var points:Array[Vector3]=[start,home.to_global(kitchen+Vector3(0,.12,9.6)),home.to_global(kitchen+Vector3(0,0,12.5)),home.to_global(kitchen+Vector3(-5,0,12.5)),home.to_global(kitchen+Vector3(-5,0,4))]
		if job=="Cook":
			points.append(home.to_global(kitchen+Vector3(2.8,.12,2)))
			points.append(home.to_global(kitchen+Vector3(2.8,.12,-1.9)))
		points.append(work)
		var rest_offset:=Vector3(-.9,.55,0) if job=="Cook" else Vector3(0,.55,.9)
		var daily:=_routine(person,points,home.to_global(kitchen+Vector3(x,.64,10.3)),work+rest_offset,home.to_global(kitchen+Vector3(x,.64,8)),job)
		daily.doors.append(door);people.append(person)
		daily.departure_delay = 12.0 if job=="WaterBearer" else 0.0
		builder.piece(home,"StaffEveningStool",kitchen+Vector3(x,.45,10.3),Vector3(.55,.18,.55),builder.wood)
		builder.piece(home,"StaffWorkRestStool",home.to_local(work)+rest_offset-Vector3(0,.19,0),Vector3(.55,.18,.55),builder.wood)
	entrances[door]=people

func _coachman_home(home: Node3D) -> void:
	var kitchen:Vector3=home.get_meta("kitchen_position")
	var person:Node3D=builder.get_node(str(home.name)+"Coachman")
	person.set_meta("labour_terms","paid household coach service")
	var points:Array[Vector3]=[home.to_global(kitchen+Vector3(-.5,.12,7.5)),home.to_global(kitchen+Vector3(-.5,.12,9.6)),home.to_global(kitchen+Vector3(0,.12,9.6)),home.to_global(kitchen+Vector3(0,0,12.5))]
	if home.name=="LandownerHousehold":
		points.append(home.to_global(kitchen+Vector3(-5,0,12.5)))
		points.append(home.to_global(kitchen+Vector3(-5,0,4)))
	elif home.name=="MerchantHousehold":
		points.append(home.to_global(kitchen+Vector3(-5,0,12.5)))
		points.append(home.to_global(kitchen+Vector3(-5,0,32)))
	var daily:=_routine(person,points,home.to_global(kitchen+Vector3(.5,.64,7.1)),Vector3.ZERO,home.to_global(kitchen+Vector3(0,.64,6.2)),"Coachman")
	daily.set_meta("fixed_points",points.size())
	var quarter:Node3D=home.get_node("ServantQuarters")
	var door:Node3D=quarter.get_node("StaffEntrance")
	daily.doors.append(door);entrances[door].append(person)
	var travel:=builder.get_node(str(home.name)+"Coach/HouseholdTravel")
	if travel.gate_for_coach:daily.doors.append(travel.home_door)
	var life:=preload("res://world/suryagarh/settlements/estate_coachman_life.gd").new()
	life.name="CoachmanDailyLife";travel.add_child(life);life.configure(travel,daily);travel.driver_life=life
	builder.piece(home,"CoachmanCot",kitchen+Vector3(0,.35,6.2),Vector3(1.8,.20,.75),builder.wood)
	builder.piece(home,"CoachmanRestStool",kitchen+Vector3(.5,.45,7.1),Vector3(.55,.18,.55),builder.wood)

func _tenant_family(home: Node3D) -> void:
	var at:=Vector3(-24,0,22)
	builder._shelter(home,at,"TenantFamilyHome",Vector2(7,6))
	var cottage:Node3D=home.get_node("TenantFamilyHome")
	_lamp(cottage,Vector3(0,1.16,-2))
	cottage.set_meta("family_id","HariTara");cottage.set_meta("tenure","estate tenant family")
	for side in [-1.0,1.0]:
		builder.piece(cottage,"FrontWall",Vector3(side*2.1,1.6,3),Vector3(2.8,3.2,.22),builder.plaster)
		builder.piece(cottage,"RopeCot",Vector3(side*1.8,.40,-1),Vector3(1.85,.18,.78),builder.wood)
		builder.piece(cottage,"CotBedding",Vector3(side*1.8,.52,-1),Vector3(1.8,.06,.74),builder.ochre,false)
		for x in [-.8,.8]:
			for z in [-.30,.30]:builder.piece(cottage,"CotLeg",Vector3(side*1.8+x,.20,-1+z),Vector3(.10,.40,.10),builder.wood)
		builder.piece(cottage,"FamilyBench",Vector3(side*.65,.46,1),Vector3(.7,.18,.55),builder.wood)
	builder.piece(cottage,"DoorHeader",Vector3(0,2.9,3),Vector3(1.4,.6,.22),builder.plaster)
	var door:=preload("res://objects/hinged_door.gd").new()
	door.name="TenantEntrance";door.width=1.4;door.height=2.6;door.position=Vector3(-.7,.12,3.12)
	door.set_meta("estate_access_label","Hari and Tara's home")
	door.build(builder.wood);cottage.add_child(door)
	var people:Array[Node3D]=[]
	for index in 2:
		var side:float=-1 if index==0 else 1
		var person:=_actor("Hari" if index==0 else "Tara",cottage.to_global(Vector3(side*1.8,.12,0)),index==1,"HariTara","tenant cultivator")
		person.set_meta("spouse_id","Tara" if index==0 else "Hari")
		person.set_meta("employer_id","LandownerHousehold")
		person.set_meta("labour_terms","compulsory unpaid estate work")
		var points:Array[Vector3]=[person.global_position,cottage.to_global(Vector3(side*2.7,.12,1.9)),cottage.to_global(Vector3(0,.12,1.9)),cottage.to_global(Vector3(0,.0,5)),home.to_global(Vector3(0,0,27)),Vector3(-282.5,home.global_position.y,371),Vector3(-282.5,home.global_position.y,354+index*2)]
		var daily:=_routine(person,points,cottage.to_global(Vector3(side*.65,.62,1)),points[-1]+Vector3(-.9,.45,0),cottage.to_global(Vector3(side*1.8,.74,-1)),"tenant")
		daily.doors.append(door);people.append(person)
		daily.departure_delay = float(index)*12.0
		builder.piece(home,"TenantFieldRestBench",home.to_local(points[-1])+Vector3(-.9,.26,0),Vector3(.7,.18,.55),builder.wood)
	entrances[door]=people
	for person in people:
		var testimony:=preload("res://world/suryagarh/settlements/estate_labour_testimony.gd").new()
		testimony.name="TenantTestimony";testimony.people=[person]
		person.add_child(testimony)
	builder.merge_visuals(cottage)

func _physics_process(_delta: float) -> void:
	for door:Node3D in entrances:
		var crossing:=false
		for routine in routines:
			if not routine.actor in entrances[door]:continue
			if routine.walking and routine.actor.global_position.distance_to(door.global_position)<4.5:crossing=true
		for person:Node3D in entrances[door]:
			if person.is_in_group("household_resident") and person.get_meta("household_action","") in ["leave_home","enter_home"] and person.global_position.distance_to(door.global_position)<4.5:crossing=true
		door.locked=not crossing;door.set_open(crossing)
		var label:=str(door.get_meta("estate_access_label","Family home"))
		door.interaction_text="Close "+label if crossing else label+" · latched inside"

func _lamp(home: Node3D,at: Vector3) -> void:
	var lamp:=preload("res://objects/oil_lamp.tscn").instantiate()
	lamp.name="FamilyOilLamp";lamp.starts_lit=false;lamp.position=at;home.add_child(lamp)
	lamp.add_to_group("estate_home_lamps")
	builder.piece(home,"LampShelf",at-Vector3(0,.08,0),Vector3(.45,.12,.40),builder.wood,false)
	var nightlife:=builder.get_parent().find_child("VillageNightLife",true,false)
	if nightlife!=null:
		var flame:MeshInstance3D=nightlife._flame(lamp,Vector3(0,.15,.18),Vector3(.035,.09,.035))
		flame.name="OilFlame"
		nightlife.lamps.append(lamp)
		lamp.is_lit=nightlife.night;lamp._apply_lamp_state()
