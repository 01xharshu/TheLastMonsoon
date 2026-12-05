extends RefCounted
## Habitat first; shared field, road and building reservations outrank scatter.
const Fields=preload("res://world/suryagarh/agriculture/field_layout.gd")
const Layout=preload("res://world/suryagarh/landscape_layout.gd")
const CLIMB_TREE_SITES=[Vector2(-674,80),Vector2(-485,55),Vector2(-180,390)]
var layout:=Layout.new()
func grass_allowed(p: Vector2) -> bool:
 if Fields.clearance(p)<2.5 or layout.field_mask(p.x,p.y)>0.55: return false
 return not layout.built_area(p.x,p.y) and layout.plot_clearance(p.x,p.y)>10 and layout.road_distance(p.x,p.y)>5.5 and layout.height(p.x,p.y)>2 and layout.normal(p.x,p.y).y>0.82
func tree_habitat(p: Vector2) -> String:
 if Fields.clearance(p)<8 or layout.built_area(p.x,p.y) or layout.plot_clearance(p.x,p.y)<18 or layout.road_distance(p.x,p.y)<11: return ""
 if layout.height(p.x,p.y)<3 or layout.normal(p.x,p.y).y<0.87: return ""
 var bank_distance: float=absf(p.x-layout.river_x(p.y))-layout.river_width(p.y)
 if bank_distance<35: return ""
 if Fields.clearance(p)<45: return "field margin"
 if bank_distance<130: return "river grove"
 var cluster: float=layout.noise.get_noise_2d(p.x*2.0+900,p.y*2.0-400)
 if p.x>200 and cluster>-0.08: return "woodland"
 if p.x < -430 and cluster>0.02: return "western grove"
 return ""
