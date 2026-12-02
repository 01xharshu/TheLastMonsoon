extends Interactable
## Each rack holds a single collectible offering.
var item_id := "talwar"
var display_name := "talwar"
var taken := false
var pickup_layer: int
var weapon_id: String:
	get:return item_id
func _ready() -> void:
	pickup_layer = collision_layer
	add_to_group("family_weapon_racks")
	interaction_text = ("Inspect " if item_id!="smoke_bomb" else "Collect ") + display_name
	interaction_icon = "weapon"
	hold_duration = .6 if item_id=="smoke_bomb" else 0.0
	marker_height = 0
	interaction_max_distance = 2.6
func interact(actor: CharacterBody3D) -> void:
	if not interaction_available(): return
	if item_id!="smoke_bomb":preload("res://interaction/weapon_inspection.gd").open_for(self,actor)
	else:collect(actor,false)

func collect(actor: CharacterBody3D, equip:=true) -> void:
	if not interaction_available() or actor.global_position.distance_to(global_position)>interaction_max_distance: return
	if actor.get_meta("climbing",false) or (actor.has_meta("mounted_vehicle") and actor.get_meta("mounted_vehicle")!=null): return
	var kit: Node = actor.get_node_or_null("ChachaKit")
	if kit == null: return
	set_taken(true)
	if item_id == "smoke_bomb":
		actor.inventory.add_item(item_id,3)
		actor.inventory.message_requested.emit("Collected three smoke pouches · B to throw")
		return
	if not actor.inventory.has_item(item_id): actor.inventory.add_item(item_id,1)
	if equip:kit.equip(item_id)
	actor.inventory.message_requested.emit(("Equipped " if equip else "Kept ") + display_name)

func set_taken(value: bool) -> void:
	taken = value
	visible = not value
	collision_layer = 0 if value else pickup_layer
