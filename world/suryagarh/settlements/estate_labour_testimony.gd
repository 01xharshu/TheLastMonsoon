extends Interactable
## Worker testimony: unpaid work is coercion, distinct from ordinary service.
var people: Array[Node3D] = []

func _ready() -> void:
	interaction_text="Speak with "+str(people[0].get_meta("person_name","the tenant"))+" about estate labour"
	interaction_max_distance=2.6
	marker_height=1.0
	position.z=.55 # Keep the normal player selection ray in front of the body capsule.

func interaction_available() -> bool:
	if not super.interaction_available():return false
	for person in people:
		if person.get_meta("daily_activity","")=="sleep":continue
		if is_instance_valid(person) and not person.get_meta("dead",false) and not person.get_meta("knocked_out",false) and person.global_position.distance_to(global_position)<3:return true
	return false

func interact(player: CharacterBody3D) -> void:
	if not interaction_available() or player.global_position.distance_to(global_position)>3:return
	var inventory:=player.get_node_or_null("InventoryComponent")
	if inventory==null:return
	var speaker:=str(people[0].get_meta("person_name","Tenant"))
	inventory.message_requested.emit(speaker+": We rent our home and field from the estate. The landlord demands days of work without wages. Missing those days risks our tenancy. We return to our own family home each evening, not the servants' quarters.")
