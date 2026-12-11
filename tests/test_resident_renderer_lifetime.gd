extends SceneTree

# Exercise the real resident deck, School panel and queued contract service.
# Only world startup and automatic service scheduling are outside this fixture.
class RendererScene extends "res://scenes/MainScene.gd":
	func _ready() -> void:
		pass
	func _process(_delta: float) -> void:
		pass
	func _input(_event) -> void:
		pass
	func _unhandled_input(_event: InputEvent) -> void:
		pass
	func _notification(_what: int) -> void:
		pass
	func _arm_resident_main_tab_renderer_deck_prewarm_service(_source: String = "") -> void:
		pass

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _contract(actor_id: int, revision: String, title: String) -> Dictionary:
	return {
		"actor_id": actor_id, "title": title, "surface_revision": revision,
		"active_section_id": "overview", "projection_complete": true,
		"truth_state": "authoritative", "rows": [{"title": title, "body": "Classmates are nearby."}]
	}

func _run() -> void:
	var state := GameState.new()
	state.year = 2000
	state.era = {"name": "Modern Era"}
	state.player = Person.new()
	state.player.id = 101
	state.player.age = 10
	state.player_id = 101
	var scene := RendererScene.new()
	var container := Control.new()
	container.name = "UIContainer"
	var output := RichTextLabel.new()
	output.name = "OutputLabel"
	container.add_child(output)
	scene.add_child(container)
	root.add_child(scene)
	scene.gs = state
	_check(scene._checkpoint_resume_world_seed_ui_lens_key({"era_name": "Modern Era", "year": 1999}) == scene._resident_renderer_lens_key(), "Checkpoint chassis used a different renderer lifetime from the live deck")
	var first := _contract(101, "101:2000:1", "Primary School")
	scene._queue_resident_main_tab_renderer_deck_prewarm(101, {"school": first}, "renderer_test_initial")
	scene._service_resident_main_tab_renderer_deck_prewarm()
	var panel: SchoolHubPanel = scene.school_hub_panel
	_check(panel != null and panel.has_renderable_contract(101), "Initial School renderer did not activate")
	if panel == null:
		quit(1)
		return
	panel.show_surface()
	scene.current_panel = "school"
	scene._apply_main_tab_press_frame_nav_state("school", "renderer_test_school_navigation")
	var input_filter := panel.mouse_filter
	var input_mode := panel.process_mode
	var renderer_id := panel.get_instance_id()
	var original_request_lens := scene._world_seed_ui_lens_key()
	state.year += 1
	state.player.age += 1
	var retained := scene._resident_main_tab_renderer_deck_for_actor(101)
	_check(not retained.is_empty(), "Year advancement discarded the actor's renderer deck")
	await process_frame
	_check(is_instance_valid(panel), "Year advancement freed the live School renderer")
	if not is_instance_valid(panel):
		quit(1)
		return
	_check(panel.visible, "Checking the next year's deck hid the live School panel")
	_check(scene._world_seed_ui_lens_key() != original_request_lens, "Year advancement no longer invalidates old contract requests")
	var updated := _contract(101, "101:2001:2", "Middle School")
	scene._queue_resident_main_tab_renderer_deck_prewarm(101, {"school": updated}, "renderer_test_year_changed")
	_check(scene.resident_main_tab_renderer_prewarm_queue.size() == 1, "A hot renderer skipped a changed contract")
	scene._service_resident_main_tab_renderer_deck_prewarm()
	_check(is_instance_valid(panel) and scene.school_hub_panel.get_instance_id() == renderer_id, "Contract refresh replaced the actor's existing renderer")
	_check(panel.active_contract.get("title") == "Middle School" and panel.title_label.text == "Middle School", "Changed school contract was not visibly rendered")
	_check(panel.visible and panel.mouse_filter == input_filter and panel.process_mode == input_mode, "Refreshing the installed School renderer hid or disabled its input")
	_check(scene.current_panel == "school", "Refreshing School reset active navigation")
	_check(scene.get_meta("main_tab_full_surface_owns_frame", false) and scene.get_meta("main_tab_press_frame_nav_state_reason", "") == "renderer_test_school_navigation", "Refreshing School overwrote its navigation presentation")
	var relationships := _contract(101, "101:2001:relationships", "Relationships")
	scene._queue_resident_main_tab_renderer_deck_prewarm(101, {"relationships": relationships}, "renderer_test_other_surface")
	scene._service_resident_main_tab_renderer_deck_prewarm()
	_check(panel.visible and panel.mouse_filter == input_filter and scene.current_panel == "school", "Refreshing another surface interrupted the open School screen")
	_check(scene.get_meta("main_tab_press_frame_nav_state_reason", "") == "renderer_test_school_navigation", "Refreshing another surface reset navigation presentation")
	scene._queue_resident_main_tab_renderer_deck_prewarm(101, {"school": updated}, "renderer_test_unchanged")
	_check(scene.resident_main_tab_renderer_prewarm_queue.is_empty(), "An unchanged hot contract queued redundant rendering")
	var stale := _contract(101, "101:2001:3", "Stale School")
	scene._queue_resident_main_tab_renderer_deck_prewarm(101, {"school": stale}, "renderer_test_stale")
	state.year += 1
	scene._service_resident_main_tab_renderer_deck_prewarm()
	_check(panel.title_label.text == "Middle School", "An old-year queued request overwrote current school content")
	_check(is_instance_valid(panel), "Rejecting a stale contract freed the renderer")
	# A different world must still discard the actor-scoped renderer.
	scene.set_meta("world_seed_ui_lens_epoch", 1)
	_check(scene._resident_main_tab_renderer_deck_for_actor(101).is_empty(), "World replacement retained a stale renderer deck")
	await process_frame
	_check(not is_instance_valid(panel), "World replacement did not release its renderer")
	scene.school_hub_panel = null
	scene.gs = null
	scene.queue_free()
	await process_frame
	print("RESIDENT RENDERER LIFETIME TESTS: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
