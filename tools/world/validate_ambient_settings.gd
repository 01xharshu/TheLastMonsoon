extends SceneTree
var failures: Array[String]=[]
class RainProbe extends Node:
 var drops: CPUParticles3D
func _initialize() -> void:call_deferred('run')
func check(ok: bool,label: String) -> void:
 print(('PASS ' if ok else 'FAIL ')+label)
 if not ok:failures.append(label)
func run() -> void:
 var saved: Dictionary=root.get_node('SaveManager').options.duplicate(true)
 var manager: Node=root.get_node('SaveManager')
 var old_path: String=manager.settings_path
 var out: String=''
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with('--output='):out=arg.trim_prefix('--output=')
 if out=='':push_error('Caller must supply a temporary --output directory');quit(1);return
 manager.settings_path=out+'/settings.cfg'
 var menu: Control=load('res://ui/main_menu.gd').new();root.add_child(menu);current_scene=menu
 menu.show_settings();await process_frame
 var panel: Control=menu.column.find_child('SettingsPanel',true,false)
 check(panel!=null,'shared settings panel loads')
 if panel==null:quit(1);return
 check(panel.category=='' and panel.find_children('*','HSlider',true,false).is_empty(),'settings home is a short category list')
 for category in panel.CATEGORIES+['Movement','Actions']:
  panel.show_category(category);await process_frame
  check(panel.get_combined_minimum_size().y<=500,'submenu fits pause panel: '+category+' ('+str(panel.get_combined_minimum_size().y)+' px)')
  check(root.gui_get_focus_owner()!=null,'submenu receives keyboard/controller focus: '+category)
 panel.show_category('Audio');await process_frame
 var slider: HSlider=panel.find_child('ambient_slider',true,false)
 check(slider!=null,'Audio includes independent ambient slider')
 slider.value=.23
 check(absf(manager.options.ambient-.23)<.001,'ambient slider applies live')
 manager.options.ambient=.9;manager.load_options()
 check(absf(manager.options.ambient-.23)<.001,'ambient value persists across settings reload')
 slider.drag_started.emit()
 slider.value=.41
 slider.value=.52
 var config:=ConfigFile.new()
 config.load(manager.settings_path)
 check(is_equal_approx(float(manager.options.ambient),.52) and is_equal_approx(float(config.get_value('settings','ambient',0)),.23),'slider drag applies live without rewriting settings')
 slider.drag_ended.emit(true)
 config.load(manager.settings_path)
 check(is_equal_approx(float(config.get_value('settings','ambient',0)),.52),'slider drag commits its final value')
 panel.show_category('Camera')
 var distance: HSlider=panel.find_child('camera_distance_slider',true,false)
 distance.value=2.0
 manager.options.camera_distance=4.0
 manager.load_options()
 check(is_equal_approx(float(manager.options.camera_distance),2.0),'selected camera distance survives reload')
 panel.show_category('Display')
 var preview: Node=panel.find_child('NightPreview',true,false)
 var brightness: HSlider=panel.find_child('night_brightness_slider',true,false)
 brightness.value=.31
 check(is_equal_approx(float(preview.last_value),.31) and preview.viewport.render_target_update_mode==SubViewport.UPDATE_ONCE,'brightness updates an on-demand preview')
 panel.show_category('Graphics')
 var quality: OptionButton=panel.find_children('*','OptionButton',true,false)[0]
 quality.select(0)
 quality.item_selected.emit(0)
 check(manager.options.graphics_quality==0 and is_equal_approx(root.scaling_3d_scale,manager.render_scale_for_size(root.size,0)),'title graphics selection updates the live render budget')
 panel.show_category('Geometry and vegetation')
 var anisotropy: OptionButton
 var tessellation: OptionButton
 for selector in panel.find_children('*','OptionButton',true,false):
  if selector.get_meta('setting')=='anisotropy':anisotropy=selector
  if selector.get_meta('setting')=='tessellation':tessellation=selector
 check(anisotropy!=null and anisotropy.item_count==6,'anisotropic filtering offers preset through 16×')
 if anisotropy!=null:
  anisotropy.select(5)
  anisotropy.item_selected.emit(5)
 check(root.anisotropic_filtering_level==Viewport.ANISOTROPY_16X,'16× filtering applies to the viewport')
 check(tessellation!=null and tessellation.disabled,'unimplemented tessellation is explicitly unavailable')
 manager.set_graphics_override('geometry',4)
 var lod: float=ProjectSettings.get_setting('rendering/mesh_lod/lod_change/threshold_pixels',1.0)
 check(is_equal_approx(root.mesh_lod_threshold*root.scaling_3d_scale,lod*.5),'geometry detail applies without changing resolution')
 manager.options.graphics_overrides={}
 manager.load_options()
 check(manager.options.graphics_overrides.get('anisotropy')==4 and manager.options.graphics_overrides.get('geometry')==4,'advanced overrides persist independently of the preset')
 panel.handle_back()
 check(panel.category=='Graphics','advanced Back returns to Graphics')
 var world:=Node3D.new()
 root.add_child(world)
 var player:=Node3D.new();player.name='Player';world.add_child(player)
 var sun:=DirectionalLight3D.new();sun.name='Sun';world.add_child(sun)
 var environment:=WorldEnvironment.new();environment.name='WorldEnvironment'
 environment.environment=Environment.new()
 world.add_child(environment)
 var rain:=RainProbe.new();rain.name='WindRain'
 rain.drops=CPUParticles3D.new();rain.add_child(rain.drops);world.add_child(rain)
 var landscape:=Node3D.new();landscape.name='Landscape';world.add_child(landscape)
 var tiles:=Node3D.new();tiles.name='NatureTiles';landscape.add_child(tiles)
 var detail:=MultiMeshInstance3D.new();detail.name='GrassDetail_0';detail.visibility_range_end=45.0
 detail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;tiles.add_child(detail)
 var trees:=MultiMeshInstance3D.new();trees.name='BroadleafTrees';trees.visibility_range_end=1400.0;trees.lod_bias=8.0
 tiles.add_child(trees)
 current_scene=world
 manager.set_graphics_override('far_shadow',3)
 manager.set_graphics_override('particle',1)
 check(is_equal_approx(sun.directional_shadow_max_distance,210.0) and rain.drops.amount==160,'shadow range and rain density change on live scene owners')
 check(not world.has_meta('vegetation_graphics_batches'),'unrelated settings do not traverse vegetation')
 manager.set_graphics_override('grass',9)
 manager.set_graphics_override('grass_shadow',1)
 manager.set_graphics_override('tree',0)
 check(is_equal_approx(detail.visibility_range_end,67.5) and detail.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON,'grass draw distance and shadow choices apply independently')
 check(is_equal_approx(trees.visibility_range_end,770.0) and is_equal_approx(trees.lod_bias,2.0),'tree quality adjusts draw distance and LOD bias')
 if RenderingServer.get_current_rendering_method()=='forward_plus':
  manager.set_graphics_override('ao',3)
  manager.set_graphics_override('gi',4)
  manager.set_graphics_override('reflection',2)
  manager.set_graphics_override('volume_light',4)
  var env:=environment.environment
  check(env.ssao_enabled and env.ssil_enabled and env.ssr_enabled and env.ssr_max_steps==40,'ambient occlusion, indirect lighting and reflection tiers reach Forward+')
  check(env.volumetric_fog_enabled and is_equal_approx(env.volumetric_fog_length,112.0),'volumetric lighting applies its scene range')
 manager.set_option('graphics_overrides',{})
 check(is_equal_approx(sun.directional_shadow_max_distance,40.0) and rain.drops.amount==280 and not environment.environment.volumetric_fog_enabled,'clearing overrides restores preset settings')
 check(is_equal_approx(detail.visibility_range_end,45.0) and detail.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and is_equal_approx(trees.lod_bias,8.0),'clearing overrides restores authored vegetation')
 current_scene=menu
 world.queue_free()
 manager.set_option('ambient',0)
 check(AudioServer.is_bus_mute(AudioServer.get_bus_index('Ambient')),'zero ambient mutes ambient bus')
 check(not AudioServer.is_bus_mute(AudioServer.get_bus_index('Master')),'ambient mute leaves gameplay/master available')
 var audio: Node=root.get_node('WorldAudio');audio.play_at('sparrow',Vector3.ZERO)
 check(audio.voices[0].bus=='Ambient','bird voice uses ambient bus')
 audio.voices[0].stop();audio.play_at('impact',Vector3.ZERO)
 check(audio.voices[0].bus=='Master','reused voice restores gameplay bus')
 var env: Node=audio.get_node('EnvironmentAudio')
 check(env.river_voice.bus=='Ambient' and env.shore_voice.bus=='Ambient' and env.loops[0].bus=='Ambient','all environment loops use ambient bus')
 var wind: Node=root.get_node('WindSystem')
 var stream: AudioStreamWAV=wind.ambience.stream
 check(wind.ambience.bus=='Ambient','wind uses ambient bus')
 for key in ['fire','river']:
  check(env.clips[key].format==AudioStreamWAV.FORMAT_16_BITS and env.clips[key].loop_mode==AudioStreamWAV.LOOP_FORWARD,'recorded '+key+' receives loop-seam smoothing')
 check(stream.format==AudioStreamWAV.FORMAT_16_BITS and stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,'wind imports PCM and crossfades a real loop')
 check(stream.get_length()>20,'long wind texture avoids short repeating buzz')
 for i in 10:panel.show_category('Controller');panel.show_category('Audio')
 check(panel.device_callbacks.is_empty(),'submenu changes retire device callbacks')
 check(panel.handle_back() and panel.category=='','Back returns to category list')
 check(not panel.handle_back(),'category list Back exits settings')
 panel.show_category('Movement');panel.begin_binding('move_forward');panel.handle_back()
 check(panel.category=='Movement' and panel.waiting_action=='','Back cancels key capture first')
 panel.handle_back();check(panel.category=='Keyboard controls','key binding page returns to controls submenu')
 if DisplayServer.get_name()!='headless':
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED);DisplayServer.window_set_size(Vector2i(1920,1080))
  for category in ['','Audio','Controller','Display','Graphics','Lighting','Geometry and vegetation']:
   panel.show_category(category)
   for i in 8:await process_frame
   await RenderingServer.frame_post_draw
   var capture:=root.get_texture().get_image()
   capture.save_png(out+'/settings_'+('home' if category=='' else category)+'.png')
 manager.options=saved;manager.settings_path=old_path;manager.apply_options()
 preload('res://tools/test_audio_cleanup.gd').stop(root);await preload('res://tools/test_audio_cleanup.gd').settle(self)
 print('AMBIENT / SETTINGS: '+('PASS' if failures.is_empty() else 'FAIL'))
 quit(0 if failures.is_empty() else 1)
