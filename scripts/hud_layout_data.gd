class_name HudLayoutData
extends Object
## Safe-area normalized HUD layout registry, coordinate math, and presets.

const CONTROLS := {
	"move_joystick": {"label": "JOYSTICK", "min_scale": 0.75, "max_scale": 1.50, "can_hide": false, "base_size": Vector2(130.0, 130.0), "icon": "res://assets/PNG/other (128px)/item_helmet.png"},
	"btn_attack": {"label": "ATTACK", "min_scale": 0.75, "max_scale": 1.60, "can_hide": false, "base_size": Vector2(112.0, 112.0), "icon": "res://assets/PNG/Double (128px)/Items/weapon_sword.png"},
	"btn_dash": {"label": "DASH", "min_scale": 0.65, "max_scale": 1.50, "can_hide": false, "base_size": Vector2(82.0, 82.0), "icon": "res://assets/PNG/Default (64px)/arrow_head.png"},
	"btn_block": {"label": "BLOCK", "min_scale": 0.65, "max_scale": 1.50, "can_hide": false, "base_size": Vector2(86.0, 86.0), "icon": "res://assets/PNG/Double (128px)/Items/shield_curved.png"},
	"btn_swap": {"label": "SWAP", "min_scale": 0.65, "max_scale": 1.40, "can_hide": false, "base_size": Vector2(72.0, 72.0), "icon": "res://assets/PNG/Default (64px)/arrow_circle.png"},
	"btn_heal": {"label": "FLASK", "min_scale": 0.65, "max_scale": 1.40, "can_hide": false, "base_size": Vector2(150.0, 38.0), "icon": "res://assets/PNG/Double (128px)/chest.png"},
	"btn_ink_burst": {"label": "BURST", "min_scale": 0.65, "max_scale": 1.50, "can_hide": true, "base_size": Vector2(80.0, 72.0), "icon": "res://assets/PNG/Double (128px)/Items/weapon_axe_double.png"},
	"btn_pause": {"label": "PAUSE", "min_scale": 0.70, "max_scale": 1.30, "can_hide": false, "base_size": Vector2(96.0, 36.0), "icon": "res://assets/PNG/Double (128px)/tiles_decorative.png"},
	"minimap": {"label": "MINIMAP", "min_scale": 0.65, "max_scale": 1.40, "can_hide": true, "base_size": Vector2(150.0, 110.0), "icon": "res://assets/PNG/other (128px)/item_hat.png"},
}

const PRESETS := {
	"2_thumb": {
		"move_joystick": {"x": 0.14, "y": 0.76, "scale": 1.0, "opacity": 0.85, "visible": true},
		"btn_attack": {"x": 0.86, "y": 0.81, "scale": 1.0, "opacity": 0.90, "visible": true},
		"btn_dash": {"x": 0.94, "y": 0.68, "scale": 1.0, "opacity": 0.88, "visible": true},
		"btn_block": {"x": 0.78, "y": 0.68, "scale": 1.0, "opacity": 0.88, "visible": true},
		"btn_swap": {"x": 0.75, "y": 0.84, "scale": 1.0, "opacity": 0.88, "visible": true},
		"btn_heal": {"x": 0.12, "y": 0.39, "scale": 1.0, "opacity": 0.95, "visible": true},
		"btn_ink_burst": {"x": 0.94, "y": 0.54, "scale": 1.0, "opacity": 0.90, "visible": true},
		"btn_pause": {"x": 0.93, "y": 0.06, "scale": 1.0, "opacity": 0.95, "visible": true},
		"minimap": {"x": 0.91, "y": 0.22, "scale": 1.0, "opacity": 0.92, "visible": true},
	},
	"3_claw": {
		"move_joystick": {"x": 0.14, "y": 0.76, "scale": 1.05, "opacity": 0.85, "visible": true},
		"btn_attack": {"x": 0.88, "y": 0.78, "scale": 1.15, "opacity": 0.92, "visible": true},
		"btn_dash": {"x": 0.79, "y": 0.22, "scale": 1.05, "opacity": 0.90, "visible": true},
		"btn_block": {"x": 0.90, "y": 0.22, "scale": 1.05, "opacity": 0.90, "visible": true},
		"btn_swap": {"x": 0.76, "y": 0.82, "scale": 0.95, "opacity": 0.88, "visible": true},
		"btn_heal": {"x": 0.12, "y": 0.39, "scale": 1.0, "opacity": 0.95, "visible": true},
		"btn_ink_burst": {"x": 0.92, "y": 0.54, "scale": 1.05, "opacity": 0.92, "visible": true},
		"btn_pause": {"x": 0.50, "y": 0.06, "scale": 0.95, "opacity": 0.95, "visible": true},
		"minimap": {"x": 0.12, "y": 0.22, "scale": 0.90, "opacity": 0.88, "visible": true},
	},
	"left_handed": {
		"move_joystick": {"x": 0.86, "y": 0.76, "scale": 1.0, "opacity": 0.85, "visible": true},
		"btn_attack": {"x": 0.14, "y": 0.81, "scale": 1.0, "opacity": 0.90, "visible": true},
		"btn_dash": {"x": 0.06, "y": 0.68, "scale": 1.0, "opacity": 0.88, "visible": true},
		"btn_block": {"x": 0.22, "y": 0.68, "scale": 1.0, "opacity": 0.88, "visible": true},
		"btn_swap": {"x": 0.25, "y": 0.84, "scale": 1.0, "opacity": 0.88, "visible": true},
		"btn_heal": {"x": 0.88, "y": 0.39, "scale": 1.0, "opacity": 0.95, "visible": true},
		"btn_ink_burst": {"x": 0.06, "y": 0.54, "scale": 1.0, "opacity": 0.90, "visible": true},
		"btn_pause": {"x": 0.07, "y": 0.06, "scale": 1.0, "opacity": 0.95, "visible": true},
		"minimap": {"x": 0.09, "y": 0.22, "scale": 1.0, "opacity": 0.92, "visible": true},
	},
}


static func get_safe_area_rect(vp_size: Vector2) -> Rect2:
	var v := vp_size if (vp_size.x > 0.0 and vp_size.y > 0.0) else Vector2(1152.0, 648.0)
	var win_size := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win_size.x > 0 and win_size.y > 0 and safe.size.x > 0 and safe.size.y > 0:
		var sx := v.x / float(win_size.x)
		var sy := v.y / float(win_size.y)
		var x0 := clampf(float(safe.position.x) * sx, 0.0, v.x * 0.25)
		var y0 := clampf(float(safe.position.y) * sy, 0.0, v.y * 0.25)
		var w := clampf(float(safe.size.x) * sx, v.x * 0.5, v.x - x0)
		var h := clampf(float(safe.size.y) * sy, v.y * 0.5, v.y - y0)
		return Rect2(x0, y0, w, h)
	return Rect2(Vector2.ZERO, v)


static func norm_to_screen(pos_norm: Vector2, safe_rect: Rect2) -> Vector2:
	return Vector2(
		safe_rect.position.x + clampf(pos_norm.x, 0.0, 1.0) * safe_rect.size.x,
		safe_rect.position.y + clampf(pos_norm.y, 0.0, 1.0) * safe_rect.size.y
	)


static func screen_to_norm(screen_pos: Vector2, safe_rect: Rect2) -> Vector2:
	return Vector2(
		clampf((screen_pos.x - safe_rect.position.x) / maxf(safe_rect.size.x, 1.0), 0.0, 1.0),
		clampf((screen_pos.y - safe_rect.position.y) / maxf(safe_rect.size.y, 1.0), 0.0, 1.0)
	)


static func clamp_to_safe_area(pos_norm: Vector2, item_size: Vector2, scale_val: float, safe_rect: Rect2) -> Vector2:
	var half := (item_size * clampf(scale_val, 0.5, 2.0)) * 0.5
	var mx := clampf(half.x / maxf(safe_rect.size.x, 1.0), 0.02, 0.45)
	var my := clampf(half.y / maxf(safe_rect.size.y, 1.0), 0.02, 0.45)
	return Vector2(clampf(pos_norm.x, mx, 1.0 - mx), clampf(pos_norm.y, my, 1.0 - my))


static func get_preset(preset_id: String = "2_thumb") -> Dictionary:
	var src: Dictionary = PRESETS.get(preset_id, PRESETS["2_thumb"])
	var out: Dictionary = {}
	for cid in CONTROLS.keys():
		out[cid] = (src.get(cid, PRESETS["2_thumb"][cid]) as Dictionary).duplicate()
	return out


static func sanitize_layout(raw: Dictionary) -> Dictionary:
	var defaults := get_preset("2_thumb")
	var out: Dictionary = {}
	for cid in CONTROLS.keys():
		var meta: Dictionary = CONTROLS[cid]
		var def_e: Dictionary = defaults[cid]
		var entry: Dictionary = (raw.get(cid, {}) as Dictionary) if raw.get(cid) is Dictionary else {}
		var sc := clampf(float(entry.get("scale", def_e["scale"])), float(meta["min_scale"]), float(meta["max_scale"]))
		var op := clampf(float(entry.get("opacity", def_e["opacity"])), 0.25, 1.0)
		var x := clampf(float(entry.get("x", def_e["x"])), 0.03, 0.97)
		var y := clampf(float(entry.get("y", def_e["y"])), 0.03, 0.97)
		var vis := true if not bool(meta["can_hide"]) else bool(entry.get("visible", def_e["visible"]))
		out[cid] = {"x": x, "y": y, "scale": sc, "opacity": op, "visible": vis}
	return out
