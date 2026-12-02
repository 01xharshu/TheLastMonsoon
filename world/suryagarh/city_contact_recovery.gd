extends RefCounted
## Resolve an existing overlap through the physics server, then recheck the pose.
const Ground=preload("res://world/suryagarh/tree_trunk_collision.gd")

static func capsule_data(shape:CollisionShape3D) -> Dictionary:
 if shape==null or shape.disabled or not shape.shape is CapsuleShape3D:return {}
 var scale:=shape.global_basis.get_scale().abs()
 if absf(shape.global_basis.y.normalized().dot(Vector3.UP))<.999 or absf(scale.x-scale.y)>.001 or absf(scale.z-scale.y)>.001:return {}
 var radius:float=shape.shape.radius*scale.x
 return {"center":shape.global_position,"radius":radius,"half_segment":maxf(0,shape.shape.height*scale.y*.5-radius)}

static func capsule_distance(a:Dictionary,b:Dictionary,motion:Vector3) -> float:
 var delta:Vector3=a.center+motion-b.center
 var gap:=maxf(0,absf(delta.y)-a.half_segment-b.half_segment)
 return sqrt(delta.x*delta.x+delta.z*delta.z+gap*gap)

static func separate_capsules(actor:Node3D,body:PhysicsBody3D,elapsed:float) -> float:
 # Only already overlapping upright capsules may be temporarily excluded.
 # Every step must increase separation from each, and sweep all other solids.
 var shape:CollisionShape3D=body.get_node_or_null("BodyShape")
 var own:=capsule_data(shape)
 if own.is_empty():return 0.0
 var terrain:=Ground.terrain_cache(actor)
 var space:=actor.get_world_3d().direct_space_state
 var total:=0.0
 var remaining:=minf(elapsed,.5)
 while remaining>.0001:
  own=capsule_data(shape)
  var query:=PhysicsShapeQueryParameters3D.new()
  query.shape=shape.shape;query.transform=shape.global_transform;query.margin=.008
  query.collision_mask=1;query.exclude=terrain.rids+[body.get_rid()]
  var peers:Array[Dictionary]=[]
  var exclusions:Array[RID]=[];exclusions.assign(query.exclude)
  var away:=Vector3.ZERO
  for hit in space.intersect_shape(query,16):
   var other=hit.collider
   if not other is AnimatableBody3D:continue
   var data:=capsule_data(other.get_node_or_null("BodyShape"))
   if data.is_empty():continue
   var offset:Vector3=own.center-data.center;offset.y=0
   if offset.length_squared()<.000001:offset=Vector3.LEFT if body.get_instance_id()<other.get_instance_id() else Vector3.RIGHT
   away+=offset.normalized();peers.append(data);exclusions.append(other.get_rid())
  if peers.is_empty() or away.length_squared()<.000001:break
  var step:=minf(remaining,.0625);remaining-=step
  var target:Vector3=actor.global_position+away.normalized()*.8*step
  var ray:=PhysicsRayQueryParameters3D.create(target+Vector3.UP*.5,target-Vector3.UP*.5,Ground.TERRAIN_SUPPORT_LAYER)
  var support:=space.intersect_ray(ray)
  if support.is_empty() or support.normal.y<.6 or absf(support.position.y-actor.global_position.y)>.35:break
  target.y=support.position.y
  var motion:Vector3=target-actor.global_position
  var separating:=true
  for peer in peers:
   if capsule_distance(own,peer,motion)<=capsule_distance(own,peer,Vector3.ZERO)+.000001:separating=false;break
  if not separating:break
  query.exclude=exclusions;query.motion=motion
  if space.cast_motion(query)[0]<.99:break
  query.transform.origin+=motion;query.motion=Vector3.ZERO
  if not space.intersect_shape(query,1).is_empty():break
  actor.global_position=target;body.force_update_transform();total+=motion.length()
 return total

static func recover(actor:Node3D,body:PhysicsBody3D,extra:Array=[]) -> float:
 var terrain:=Ground.terrain_cache(actor)
 var space:=actor.get_world_3d().direct_space_state
 var exclusions:Array[RID]=[]
 exclusions.assign(terrain.rids);exclusions.append_array(extra);exclusions.append(body.get_rid())
 var occupied:=false
 for shape:CollisionShape3D in body.get_children():
  if shape.disabled:continue
  var query:=PhysicsShapeQueryParameters3D.new()
  query.shape=shape.shape;query.transform=shape.global_transform
  query.margin=.008;query.collision_mask=1;query.exclude=exclusions
  if not space.intersect_shape(query,1).is_empty():occupied=true;break
 if not occupied:return 0.0
 var parameters:=PhysicsTestMotionParameters3D.new()
 parameters.from=body.global_transform;parameters.motion=Vector3.ZERO
 parameters.margin=.015;parameters.recovery_as_collision=true
 parameters.exclude_bodies=terrain.rids+extra
 var result:=PhysicsTestMotionResult3D.new()
 if not PhysicsServer3D.body_test_motion(body.get_rid(),parameters,result):return 0.0
 var motion:=result.get_travel()
 if motion.length_squared()<.000001 or motion.length()>.75:return 0.0
 var target:=actor.global_position+motion
 var ray:=PhysicsRayQueryParameters3D.create(target+Vector3.UP*.5,target-Vector3.UP*.5,Ground.TERRAIN_SUPPORT_LAYER)
 var support:=space.intersect_ray(ray)
 if support.is_empty() or support.normal.y<.6 or absf(support.position.y-actor.global_position.y)>.35:return 0.0
 target.y=support.position.y;motion=target-actor.global_position
 for shape:CollisionShape3D in body.get_children():
  if shape.disabled:continue
  var query:=PhysicsShapeQueryParameters3D.new()
  query.shape=shape.shape;query.transform=shape.global_transform
  query.transform.origin+=motion;query.margin=.008;query.collision_mask=1
  query.exclude=exclusions
  if not space.intersect_shape(query,1).is_empty():return 0.0
 actor.global_position=target;body.force_update_transform()
 return motion.length()
