extends RefCounted
## Public account/storage areas, private quarters and off-gate work staging.
func furnish(village, estate: Node3D) -> void:
	var b = village.settlement
	estate.set_meta("livelihood","landholding estate")
	estate.set_meta("livestock_basis","existing household coach horses and service coach shelter")
	# Keep all six bins clear of the resident bed at local (13, 6).
	var moved := 0
	for node in estate.get_children():
		if node.name.begins_with("GrainBin") and node.position.z > 2.0:
			node.position = Vector3(11.3 + moved * 2.7, node.position.y, 11.3)
			moved += 1
	var kit := Node3D.new()
	kit.name = "EstateLivelihoodKit"
	estate.add_child(kit)
	# Screens separate sleeping/family space from public grain-store circulation.
	b.piece(kit,"PrivateFrontScreenA",Vector3(9.65,1.54,3.2),Vector3(.7,2.6,.14),b.plaster)
	b.piece(kit,"PrivateFrontScreenB",Vector3(14.15,1.54,3.2),Vector3(5.5,2.6,.14),b.plaster)
	b.piece(kit,"PrivateRearScreen",Vector3(13,1.54,9.2),Vector3(7.6,2.6,.14),b.plaster)
	b.piece(kit,"PrivateArcadeScreen",Vector3(9.25,1.54,6.5),Vector3(.14,2.6,3.8),b.plaster)
	# Rent documents have dry raised storage beside the existing account desk.
	b.piece(kit,"RentRecordDeck",Vector3(-13,.6,-11),Vector3(1.8,.1,.8),b.wood)
	for x in [-13.7,-12.3]:
		for z in [-11.25,-10.75]: b.piece(kit,"RecordDeckLeg",Vector3(x,.395,z),Vector3(.1,.31,.1),b.wood)
	for i in 3:
		b.piece(kit,"WrappedRecords",Vector3(-13+i*.4-.4,.70,-11),Vector3(.34,.10,.35),village.fabric[2],false)
	# Feed reserve under the front-east wing, separate from family quarters.
	b.piece(kit,"FodderDeck",Vector3(15,.42,-11.8),Vector3(2,.12,1.2),b.wood)
	for x in [14.2,15.8]:
		for z in [-12.2,-11.4]: b.piece(kit,"FodderDeckLeg",Vector3(x,.30,z),Vector3(.12,.12,.12),b.wood)
	for i in 3:
		village.house_detail._cylinder(kit,"DryFodderReserve",Vector3(14.4+i*.6,.68,-11.8),.24,.40,village.house_detail.roof_straw,false)
	# Cart/work staging off the existing central gate and coach route.
	b.piece(kit,"WorkStagingGround",Vector3(-6,.018,-19),Vector3(4,.036,3.5),village.earth,false)
	for x in [-7.3,-4.7]:
		b.piece(kit,"ProduceSortingBearer",Vector3(x,.12,-19),Vector3(.15,.24,1),b.wood)
	b.piece(kit,"ProduceSortingDeck",Vector3(-6,.28,-19),Vector3(3,.08,1),b.wood)
	kit.set_meta("construction_basis","functional original zoning; exact regional joinery unresolved")
