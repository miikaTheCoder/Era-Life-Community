extends SceneTree

# Real school entry, contract production, global intent routing and panel tabs.
# World startup and renderer service scheduling are outside this fixture.
class SchoolScene extends "res://scenes/MainScene.gd":
	var diary_appends := 0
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
	func _queue_relationship_profile_switch_destination_upgrade_intent(_target_id: int, _reason: String = "relationship_profile_observed") -> void:
		pass
	func _render_life_diary_panel() -> void:
		pass
	func _scroll_life_diary_to_bottom() -> void:
		pass
	func _update_player_stats_overlay() -> void:
		pass
	func _refresh_relationship_browser_list() -> void:
		pass
	func _append_text_to_diary(text: String, start_new_block: bool = false) -> void:
		diary_appends += 1
		super._append_text_to_diary(text, start_new_block)

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _fixture() -> GameState:
	var state := GameState.new()
	state.year = 2000
	state.era_engine = EraEngine.new(state)
	state.era = state.era_engine.eras.Modern.duplicate(true)
	var child := Person.new()
	child.id = 1
	child.first_name = "Alex"
	child.age = 10
	child.parents = [2]
	var parent := Person.new()
	parent.id = 2
	parent.first_name = "Robin"
	parent.age = 35
	parent.children = [1]
	state.player = child
	state.player_id = child.id
	state.npcs = [child, parent]
	state.next_id = 3
	state._rebuild_npc_index()
	state.life_diary_contract_engine = LifeDiaryContractEngine.new(state)
	state.memory_engine = MemoryEngine.new(state)
	state.narrative_engine = NarrativeEngine.new(state)
	state.event_bus = EventBus.new(state)
	state.capability_graph_engine = CapabilityGraphEngine.new(state)
	state.class_engine = ClassEngine.new(state)
	state.realm_engine = RealmEngine.new(state)
	state.social_graph_engine = SocialGraphEngine.new(state)
	state.names_db = NamesDB.new(state)
	state.npc_factory = NPCFactory.new(state)
	state.school_engine = SchoolEngine.new(state)
	state.relationship_engine = RelationshipEngine.new(state)
	state.relationship_activities_engine = RelationshipActivitiesEngine.new(state)
	state.school_hub_contract_engine = SchoolHubContractEngine.new(state)
	state.global_intent_contract_engine = GlobalIntentContractEngine.new(state)
	return state

func _settle() -> void:
	for frame in range(12):
		await process_frame

func _run() -> void:
	var state := _fixture()
	var scene := SchoolScene.new()
	var container := Control.new()
	container.name = "UIContainer"
	var output := RichTextLabel.new()
	output.name = "OutputLabel"
	container.add_child(output)
	scene.add_child(container)
	root.add_child(scene)
	scene.gs = state
	scene.current_panel = "life"
	scene.set_meta("global_intent_commit_scope_active", true)
	scene._ensure_relationship_profile_panel()
	var before: Dictionary = state.school_hub_contract_engine.emit_hub_contract(state.player)
	_check(not bool(before.get("enrolled", true)), "Pre-enrollment fixture already attended school")
	scene._queue_resident_main_tab_renderer_deck_prewarm(1, {"school": before}, "school_refresh_test_initial")
	scene._service_resident_main_tab_renderer_deck_prewarm()
	var panel := scene.school_hub_panel
	_check(panel != null and not panel.tab_button_by_section.has("social"), "Pre-enrollment panel unexpectedly offered Social")
	if panel == null:
		quit(1)
		return
	var renderer_id := panel.get_instance_id()
	state.year += 1
	state.player.age += 1
	state.scenario_state["age_up_tail_runtime_pending"] = true
	# Visible age has committed, but school attendance is still pending.
	scene.call_deferred("_refresh_school_hub_after_year_tail", state, 1, state.year)
	await _settle()
	_check(panel.active_contract == before, "School refreshed before the annual tail completed")
	var attendance: Dictionary = state.school_engine.attend_school_year(state.player)
	_check(bool(attendance.get("success", false)), "Ordinary school entry failed")
	var npc_count: int = state.npcs.size()
	var attended: int = int(state.school_engine.enrollment.get(1, {}).get("years_attended", 0))
	state.scenario_state["age_up_tail_runtime_pending"] = false
	await _settle()
	_check(is_instance_valid(panel) and scene.school_hub_panel.get_instance_id() == renderer_id, "School refresh replaced or freed the live renderer")
	_check(bool(panel.active_contract.get("enrolled", false)), "School refresh retained the pre-enrollment contract")
	_check(panel.tab_button_by_section.has("social"), "Enrolled School panel did not render the Social tab")
	_check(not panel.visible and scene.current_panel == "life", "Background school refresh took over the current screen")
	_check(state.npcs.size() == npc_count and int(state.school_engine.enrollment.get(1, {}).get("years_attended", 0)) == attended, "Projection refresh mutated school population or attendance")
	var deck: Dictionary = scene._resident_main_tab_renderer_deck_for_actor(1)
	_check(bool(deck.get("contracts", {}).get("school", {}).get("enrolled", false)), "Resident renderer deck retained pre-enrollment school")
	var saved_projection: Dictionary = state._checkpoint_resume_main_tab_surface_contracts_for_actor(1).get("school", {})
	_check(bool(saved_projection.get("enrolled", false)) and saved_projection.get("section_contracts", {}).has("social"), "Continue projection retained pre-enrollment school")
	scene.current_panel = "school"
	panel.show_surface()
	if panel.tab_button_by_section.has("social"):
		(panel.tab_button_by_section.social as Button).pressed.emit()
		await _settle()
		_check(panel.active_section_id == "social" and panel.visible, "Social tab did not open or stay visible")
		var social: Dictionary = panel.section_contracts.get("social", {})
		var classmate_rows: Array = social.get("section_rows", []).filter(func(row): return row.get("title", "") == "Classmates")
		_check(not classmate_rows.is_empty() and not classmate_rows[0].get("cards", []).is_empty(), "Social route omitted the generated classmates")
		if not classmate_rows.is_empty() and not classmate_rows[0].get("cards", []).is_empty():
			var card: Dictionary = classmate_rows[0].cards[0]
			var peer: Person = state.get_npc_by_id(int(card.target_id))
			_check(scene.get_meta("relationship_profile_contract_by_target", {}).is_empty(), "School prepared every classmate profile before selection")
			var student_button: Button = null
			for button in panel.find_children("*", "Button", true, false):
				if button.is_visible_in_tree() and button.text == "View Student":
					student_button = button
					break
			_check(student_button != null, "Social classmate card had no real View Student button")
			if student_button != null:
				student_button.pressed.emit()
				await _settle()
				_check(scene.relationship_profile_popup_open and scene.relationship_profile_panel.active_target_id == peer.id, "Classmate card did not open its real full profile")
				_check(scene.get_meta("relationship_profile_contract_by_target", {}).size() == 1, "Selecting one student prepared unrelated profiles")
				state.player.fame = 70
				var befriend: Button = null
				for button in scene.relationship_profile_panel.action_button_pool:
					if button.visible and str(button.get_meta("action_id", "")) == "Befriend":
						befriend = button
						break
				_check(befriend != null, "Fresh classmate profile omitted Befriend")
				if befriend != null:
					scene._ensure_action_result_popup()
					befriend.pressed.emit()
					await _settle()
					_check(peer.id in state.player.friends and state.player.id in peer.friends, "School profile Befriend did not create reciprocal friendship")
					_check(scene.diary_appends == 1, "School friendship did not append exactly one result")
					_check(scene.action_result_popup_open and scene.action_result_relationship_profile_return_pending, "Friendship did not hand off to its real result modal")
					scene._hide_action_result_popup()
					await _settle()
					_check(scene.relationship_profile_popup_open and not scene.action_result_relationship_profile_return_pending, "Result close did not restore the relationship profile")
					_check(scene.relationship_profile_panel.action_button_pool.any(func(button): return button.visible and str(button.get_meta("action_id", "")) == "Unfriend"), "Result close restored stale Befriend")
					_check(scene.relationship_profile_return_context == "school_hub", "School profile lost its return route")
					scene.relationship_profile_panel.back_button.pressed.emit()
					await _settle()
					_check(scene.current_panel == "school" and panel.visible, "Profile Back did not return to School")
					panel._on_person_pressed(peer.id, card)
					await _settle()
					_check(scene.relationship_profile_panel.action_button_pool.any(func(button): return button.visible and str(button.get_meta("action_id", "")) == "Unfriend"), "Reopening the same school card restored stale Befriend")
	var prior: Dictionary = panel.active_contract
	scene._request_school_hub_panel_contract_by_actor_id(999, "overview", false, "stale_actor_refresh", true)
	_check(panel.active_contract == prior, "A stale actor refresh replaced the current school")
	scene.gs = null
	scene.queue_free()
	await process_frame
	print("SCHOOL HUB REFRESH TESTS: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
