extends RefCounted
## Fair world-local admission for expensive population materialization.
## Weak requests cannot retain departed owners; no static world references.
const REQUESTS := &"population_materialization_requests"
const FRAME := &"population_materialization_frame"

static func claim(world:Node, owner:Node, frame:int=-1) -> bool:
 if not is_instance_valid(world) or not is_instance_valid(owner) or not world.is_ancestor_of(owner):return false
 if frame<0:frame=Engine.get_process_frames()
 var requests:Array=[]
 var found:=false
 for request:Dictionary in world.get_meta(REQUESTS,[]):
  var peer:Node=request.owner.get_ref()
  if not is_instance_valid(peer) or not world.is_ancestor_of(peer):continue
  # A cancelled/disabled owner can reserve at most the next frame.
  if frame-int(request.frame)>1 or int(request.frame)>frame:continue
  if peer==owner:
   request.frame=frame;found=true
  requests.append(request)
 if not found:requests.append({"owner":weakref(owner),"frame":frame})
 world.set_meta(REQUESTS,requests)
 if int(world.get_meta(FRAME,-1))==frame:return false
 if requests[0].owner.get_ref()!=owner:return false
 requests.pop_front()
 world.set_meta(REQUESTS,requests)
 world.set_meta(FRAME,frame)
 return true

static func cancel(world:Node, owner:Node) -> void:
 if not is_instance_valid(world):return
 var requests:Array=[]
 for request:Dictionary in world.get_meta(REQUESTS,[]):
  var peer:Node=request.owner.get_ref()
  if is_instance_valid(peer) and peer!=owner and world.is_ancestor_of(peer):requests.append(request)
 world.set_meta(REQUESTS,requests)
