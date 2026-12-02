extends SceneTree
## Load check dependencies after real autoloads register their singleton names.
func _initialize()->void:call_deferred("start_check")
func start_check()->void:
 var arguments:=OS.get_cmdline_user_args()
 if arguments.is_empty() or not arguments[0].begins_with("res://tools/world/validate_population_"):
  push_error("Expected a population validation script");quit(2);return
 var script:Script=load(arguments[0])
 if script==null or not script.can_instantiate():
  push_error("Population check did not compile");quit(1);return
 set_script(script)
 call("_initialize")
