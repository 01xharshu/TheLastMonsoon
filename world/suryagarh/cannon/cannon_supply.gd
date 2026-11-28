extends Interactable
var gun: Node
func _ready() -> void:
	interaction_text="Take cannon charge and ball";interaction_icon="ammo";interaction_max_distance=2.5
func interact(actor: CharacterBody3D) -> void:
	if actor!=get_tree().current_scene.get_node_or_null("Player") or actor.global_position.distance_to(global_position)>interaction_max_distance:return
	if gun.reserve<=0:actor.inventory.request_message("Cannon store empty");return
	if actor.inventory.add_item("cannon_round",1):gun.reserve-=1
