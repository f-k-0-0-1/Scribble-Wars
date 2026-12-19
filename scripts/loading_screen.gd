
extends Control

const UI_THEME := preload("res://scripts/ui_theme.gd")
const CREST_TEX: Texture2D = preload("res://assets/PNG/Double (128px)/Items/weapon_longsword.png")

const LOADING_TIPS := [
	"TIP: Hold Bow Attack to fire a piercing Power Shot!",
	"TIP: Dash then Attack with Sword or Spear to Lunge!",
	"TIP: Press Reload on the golden Pistol tick for Overcharge!",
	"TIP: Shove foes into Spikes or Ink Barrels for bonus Shards!",
	"TIP: Spend Shards in the Armory Shop to upgrade Weapons & Stats!",
]

@onready var status_label: Label = get_node_or_null("StatusLabel")
@onready var progress_bar: ProgressBar = get_node_or_null("ProgressBar")

var loading_path: String = ""
var loading_started: bool = false
var activation_started: bool = false
var _crest_icon: TextureRect = null


func _ready() -> void:
	loading_path = SceneManager.target_level_path
	_apply_loading_ui_polish()

	if loading_path.is_empty():
		_show_error("No destination scene was specified.")
		return

	if progress_bar:
		progress_bar.min_value = 0.0
		progress_bar.max_value = 100.0
		progress_bar.value = 0.0

	if status_label:
		status_label.text = "Entering the dungeon..."

	var error := ResourceLoader.load_threaded_request(loading_path)

	if error != OK:
		_show_error("Could not start loading: " + loading_path)
		return

	loading_started = true


func _apply_loading_ui_polish() -> void:
	for child in get_children():
		if child is ColorRect:
			(child as ColorRect).color = Color(0.07, 0.09, 0.13, 1.0)
			break

	var card := PanelContainer.new()
	card.name = "LoadingCard"
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -290.0
	card.offset_right = 290.0
	card.offset_top = -135.0
	card.offset_bottom = 135.0
	card.add_theme_stylebox_override("panel", UI_THEME.make_panel_style(UI_THEME.COL_SLATE_CARD, UI_THEME.COL_GOLD, 3, 16, 12))
	add_child(card)
	# Put card behind existing StatusLabel / ProgressBar nodes
	move_child(card, mini(1, get_child_count() - 1))

	_crest_icon = TextureRect.new()
	_crest_icon.texture = CREST_TEX
	_crest_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crest_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crest_icon.anchor_left = 0.5
	_crest_icon.anchor_right = 0.5
	_crest_icon.anchor_top = 0.5
	_crest_icon.anchor_bottom = 0.5
	_crest_icon.offset_left = -28.0
	_crest_icon.offset_right = 28.0
	_crest_icon.offset_top = -108.0
	_crest_icon.offset_bottom = -52.0
	_crest_icon.pivot_offset = Vector2(28.0, 28.0)
	add_child(_crest_icon)

	if is_instance_valid(status_label):
		status_label.anchor_left = 0.5
		status_label.anchor_right = 0.5
		status_label.anchor_top = 0.5
		status_label.anchor_bottom = 0.5
		status_label.offset_left = -250.0
		status_label.offset_right = 250.0
		status_label.offset_top = -40.0
		status_label.offset_bottom = -8.0
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI_THEME.style_label(status_label, 16, UI_THEME.COL_GOLD, UI_THEME.COL_INK_DARK, 3)

	if is_instance_valid(progress_bar):
		progress_bar.anchor_left = 0.5
		progress_bar.anchor_right = 0.5
		progress_bar.anchor_top = 0.5
		progress_bar.anchor_bottom = 0.5
		progress_bar.offset_left = -230.0
		progress_bar.offset_right = 230.0
		progress_bar.offset_top = 6.0
		progress_bar.offset_bottom = 30.0
		progress_bar.show_percentage = false
		UI_THEME.style_progress_bar(progress_bar, UI_THEME.COL_CYAN, Color(0.06, 0.08, 0.12, 1.0), 8)

	var tip_lbl := Label.new()
	tip_lbl.name = "TipLabel"
	tip_lbl.anchor_left = 0.5
	tip_lbl.anchor_right = 0.5
	tip_lbl.anchor_top = 0.5
	tip_lbl.anchor_bottom = 0.5
	tip_lbl.offset_left = -260.0
	tip_lbl.offset_right = 260.0
	tip_lbl.offset_top = 52.0
	tip_lbl.offset_bottom = 112.0
	tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.text = LOADING_TIPS[int(Time.get_ticks_msec()) % LOADING_TIPS.size()]
	UI_THEME.style_label(tip_lbl, 11, UI_THEME.COL_PARCHMENT)
	add_child(tip_lbl)


func _process(delta: float) -> void:
	if is_instance_valid(_crest_icon):
		_crest_icon.rotation += delta * 2.4
	if not loading_started or activation_started:
		return

	var progress: Array = []

	var status := ResourceLoader.load_threaded_get_status(
		loading_path,
		progress
	)

	if not progress.is_empty():
		var percent := float(progress[0]) * 100.0

		if progress_bar:
			progress_bar.value = percent

		if status_label:
			status_label.text = "Loading... %d%%" % int(percent)

	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			pass

		ResourceLoader.THREAD_LOAD_LOADED:
			_activate_destination()

		ResourceLoader.THREAD_LOAD_FAILED:
			_show_error("Failed to load: " + loading_path)

		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_show_error("Invalid scene resource: " + loading_path)


func _activate_destination() -> void:
	if activation_started:
		return

	activation_started = true
	loading_started = false

	var packed_scene := ResourceLoader.load_threaded_get(
		loading_path
	) as PackedScene

	if packed_scene == null:
		activation_started = false
		_show_error("The loaded resource is not a PackedScene.")
		return

	var error := SceneManager.finish_transition(packed_scene)

	if error != OK:
		activation_started = false
		_show_error("Could not activate the destination scene.")


func _show_error(message: String) -> void:
	loading_started = false

	if status_label:
		status_label.text = "Error: " + message

	push_error(message)
	SceneManager.cancel_transition()
