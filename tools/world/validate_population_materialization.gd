extends SceneTree
## Admission, low-FPS fairness and queue preservation; no placeholder humans.
const Budget=preload("res://systems/population_spawn_budget.gd")
class QueueProbe extends "res://world/suryagarh/city_route_population.gd":
 var admitted:Array[int]=[]
 func _ready()->void:
  prepared=true;set_process(false);set_physics_process(false)
 func spawn_record(record:Dictionary)->void:admitted.append(int(record.index))

var failed:=false
var checks:=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failed=true;push_error(label)
func _initialize()->void:run.call_deferred()
func run()->void:
 var world:=Node3D.new();root.add_child(world)
 var a:=Node.new();var b:=Node.new();world.add_child(a);world.add_child(b)
 var count_a:=0;var count_b:=0
 for frame in 20:
  var first:=Budget.claim(world,a,frame);var second:=Budget.claim(world,b,frame)
  check(int(first)+int(second)==1,"Shared frame admitted zero/multiple ready owners")
  count_a+=int(first);count_b+=int(second)
 check(count_a==10 and count_b==10,"Low-FPS first owner starved the second")
 Budget.cancel(world,a);Budget.cancel(world,b)
 check(Budget.claim(world,a,30),"Cancelled queue did not release")
 check(not Budget.claim(world,b,30),"Second owner bypassed same-frame cap")
 b.free()
 check(Budget.claim(world,a,31),"Freed requester blocked a live owner")
 var stale:=Node.new();world.add_child(stale)
 check(not Budget.claim(world,stale,31),"Unexpected second grant")
 check(not Budget.claim(world,a,32),"Next-frame reservation lost fairness")
 check(Budget.claim(world,a,33),"Silent requester did not expire")
 var other_world:=Node3D.new();root.add_child(other_world)
 var other:=Node.new();other_world.add_child(other)
 check(Budget.claim(other_world,other,33),"One world's budget blocked another")
 check(not Budget.claim(world,other,34),"Foreign-world owner entered queue")
 world.free();other_world.free()
 # Exercise the actual two-manager tick/admission path at 10 FPS. Stub only
 # heavyweight materialization, retaining real pending selection and readiness.
 world=Node3D.new();root.add_child(world)
 var city:=QueueProbe.new();var expansion:=QueueProbe.new()
 world.add_child(city);world.add_child(expansion)
 for manager in [city,expansion]:
  manager.eager_population=true
  for index in 4:manager.pending.append({"kind":"police","route":"test","index":index,"count":4})
 for frame in 8:
  await process_frame
  var before:int=city.admitted.size()+expansion.admitted.size()
  city._tick_population(.1);expansion._tick_population(.1)
  check(city.admitted.size()+expansion.admitted.size()==before+1,"Live tick exceeded shared frame cap")
  check(absi(city.admitted.size()-expansion.admitted.size())<=1,"Live tick starved expansion at low FPS")
 check(city.admitted==[0,1,2,3] and expansion.admitted==[0,1,2,3],"Admission changed identities or queue order")
 check(city.pending.is_empty() and expansion.pending.is_empty(),"Deferred records disappeared or failed to progress")
 check(city.ready_population and expansion.ready_population,"Readiness did not complete")
 world.free()
 print("POPULATION MATERIALIZATION ","FAIL" if failed else "PASS"," checks=",checks," | shared cap, low-FPS fairness, pending order/count, cancellation, expiry, world teardown")
 await root.get_node("SaveManager").quit_game(1 if failed else 0)
