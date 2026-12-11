extends SceneTree

# Keep the real profile buttons, action dispatcher, friendship rules and diary.
# World startup and unrelated modal animation are outside this focused fixture.
class FriendshipScene extends "res://scenes/MainScene.gd":
	var diary_appends := 0
	var last_result := {}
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
	func _prime_relationship_action_result_handoff(_target: Person) -> void:
		relationship_profile_popup_open = false
	func _maybe_show_action_result_popup(result: Dictionary) -> void:
		last_result = result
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
	state.era = {"name": "Modern Era"}
	for id in [101, 102, 103]:
		var person := Person.new()
		person.id = id
		person.first_name = {101: "Alex", 102: "Casey", 103: "Robin"}[id]
		person.last_name = "Friendship"
		person.age = 10 if id != 103 else 40
		person.alive = true
		person.health = 90
		person.affection = {101: 60, 102: 60, 103: 60}
		state.npcs.append(person)
	state.player = state.npcs[0]
	state.player_id = state.player.id
	state.player.fame = 70 # Existing fame rule makes acceptance deterministic.
	state.player.parents = [103]
	state.npcs[2].children = [101]
	state._rebuild_npc_index()
	state.resident_runtime_bootstrap_complete = true
	state.relationship_engine = RelationshipEngine.new(state)
	state.relationship_activities_engine = RelationshipActivitiesEngine.new(state)
	state.relationships_hub_contract_engine = RelationshipsHubContractEngine.new(state)
	state.memory_engine = MemoryEngine.new(state)
	state.life_diary_contract_engine = LifeDiaryContractEngine.new(state)
	state.bank_engine = BankEngine.new(state)
	state.scenario_runtime_contract_engine = ScenarioRuntimeContractEngine.new(state)
	state.scenario_popup_contract_engine = ScenarioPopupContractEngine.new(state)
	state.pending_situations_engine = PendingSituationsEngine.new(state)
	return state

func _profile(state: GameState, target: Person) -> Dictionary:
	return state.relationships_hub_contract_engine.emit_profile_contract(state.player, target, {
		"projection_read_only": true, "profile_switch_packet_resolution_forbidden": true
	})

func _actions(contract: Dictionary) -> Array:
	return contract.get("actions", []).map(func(row): return str(row.get("action_id", "")))

func _story(state: GameState) -> Dictionary:
	return state.scenario_state.get("life_stories", {}).get("actors", {}).get(str(state.player.id), {}).get("stories", {}).get("childhood_pact", {})

func _settle() -> void:
	await process_frame
	await process_frame
	await process_frame

func _press(scene: FriendshipScene, id: String) -> void:
	for button in scene.relationship_profile_panel.action_button_pool:
		if button.visible and not button.disabled and str(button.get_meta("action_id", "")) == id:
			button.pressed.emit()
			await _settle()
			return
	_check(false, "Missing rendered friendship button: " + id)

func _test_eligibility(scene: FriendshipScene, state: GameState, peer: Person) -> void:
	var actor := state.player
	var hub: RelationshipsHubContractEngine = state.relationships_hub_contract_engine
	_check("Befriend" in _actions(_profile(state, peer)), "Peer profile omitted Befriend")
	_check(hub.friendship_action_for_pair(actor, actor) == "", "Self friendship was offered")
	_check(hub.friendship_action_for_pair(actor, state.npcs[2]) == "", "Parent friendship was offered")
	_check(not scene._try_befriend_target(actor).get("success", false), "Self friendship committed")
	_check(not scene._try_befriend_target(state.npcs[2]).get("success", false), "Family friendship committed")
	peer.alive = false
	_check(hub.friendship_action_for_pair(actor, peer) == "", "Deceased target received friendship")
	_check(not scene._try_befriend_target(peer).get("success", false), "Stale deceased target accepted friendship")
	peer.alive = true
	peer.health = 0
	_check(not scene._try_befriend_target(peer).get("success", false), "Zero-health target accepted friendship")
	peer.health = 90
	actor.age = 7
	_check("Befriend" not in _actions(_profile(state, peer)), "Underage profile offered Befriend")
	_check(not scene._try_befriend_target(peer).get("success", false), "Stale underage action committed")
	actor.age = 8
	_check("Befriend" in _actions(_profile(state, peer)), "Profile cache hid friendship on actor's eighth birthday")
	actor.age = 10
	actor.alive = false
	_check(not scene._try_befriend_target(peer).get("success", false), "Deceased actor befriended someone")
	actor.alive = true
	actor.partner = peer
	peer.partner = actor
	_check(hub.friendship_action_for_pair(actor, peer) == "", "Partner friendship was offered")
	actor.partner = null
	peer.partner = null
	_check(actor.friends.is_empty() and peer.friends.is_empty(), "Rejected actions changed friendship state")

func _test_checkpoint(state: GameState, peer: Person, has_childhood_story: bool = true) -> void:
	var serializer := GameStateSerializationRuntime.new(state)
	var payload: Dictionary = BinarySaveEngine.decode(BinarySaveEngine.encode(serializer._build_interactive_checkpoint_payload()))
	_check(payload.npcs.any(func(row): return int(row.id) == peer.id), "Compact checkpoint omitted the friendship target")
	var restored := GameState.new()
	var residency := RealityResidencyManager.new(restored)
	var actor_snapshot: Dictionary = payload.npcs.filter(func(row): return int(row.id) == state.player.id)[0]
	var shell: Dictionary = residency._materialize_checkpoint_resume_shell(restored, {
		"actor_id": state.player.id, "actor_snapshot": actor_snapshot, "year": int(payload.year)
	}, "friendship-checkpoint", {})
	_check(bool(shell.get("success", false)), "Friendship checkpoint could not restore the player")
	restored.era = {"name": payload.era_name}
	var hydration := GameStateHydrationRuntime.new(restored)
	hydration.begin_resident_checkpoint_spatial_hydration(payload, {"household": payload.npcs, "city": [], "realm": [], "world": []}, {
		"resident_restore": true, "runtime_scene_tree_access_allowed": false, "strict_one_item_per_slice": true
	})
	var steps := 0
	while hydration.is_background_hydration_active() and steps < 20000:
		hydration.run_background_hydration_slice(50)
		steps += 1
	_check(not hydration.is_background_hydration_active(), "Friendship hydration did not finish")
	restored._rebuild_npc_index()
	var restored_peer := restored.get_npc_by_id(peer.id)
	_check(restored_peer != null, "Checkpoint omitted the newly befriended person")
	if restored_peer != null:
		_check(peer.id in restored.player.friends and state.player.id in restored_peer.friends, "Checkpoint lost reciprocal friendship")
	if has_childhood_story:
		_check(int(_story(restored).get("cast_id", -1)) == peer.id, "Checkpoint replaced the childhood friend")
	else:
		_check(_story(restored).is_empty(), "Adult friendship restore invented a childhood story")
	var diary: LifeDiaryContractEngine = restored.life_diary_contract_engine
	_check(diary != null, "Hydration did not restore the diary owner")
	if diary != null:
		var text := JSON.stringify(diary.diary_entries_for_actor(restored.player.id, {"read_only": true}))
		_check(text.count("I befriended Casey Friendship.") == 1, "Checkpoint lost or duplicated the friendship diary")

func _scene_for_state(state: GameState) -> FriendshipScene:
	var scene := FriendshipScene.new()
	var container := Control.new()
	container.name = "UIContainer"
	var output := RichTextLabel.new()
	output.name = "OutputLabel"
	container.add_child(output)
	scene.add_child(container)
	root.add_child(scene)
	scene.gs = state
	scene.set_meta("global_intent_commit_scope_active", true)
	scene._ensure_relationship_profile_panel()
	return scene

func _run() -> void:
	var state := _fixture()
	var peer: Person = state.npcs[1]
	var scene := _scene_for_state(state)
	_test_eligibility(scene, state, peer)
	# No friend IDs or story records are inserted. Ordinary admission sees none.
	state.pending_situations_engine.last_tick_ms = -100000
	state.pending_situations_engine.runtime_tick()
	_check(_story(state).is_empty(), "Story invented a friend before the player connected")
	var before: Dictionary = _profile(state, peer)
	scene.relationship_profile_panel.open_contract(before)
	scene.set_meta("relationship_profile_contract_by_target", {str(peer.id): before})
	await _press(scene, "Befriend")
	_check(peer.id in state.player.friends and state.player.id in peer.friends, "Profile action did not create reciprocal friendship")
	_check(scene.diary_appends == 1, "One friendship action appended its result more than once")
	var cached: Dictionary = scene.get_meta("relationship_profile_contract_by_target", {}).get(str(peer.id), {})
	_check("Unfriend" in _actions(cached) and "Befriend" not in _actions(cached), "Action return retained the old friendship buttons")
	scene.relationship_profile_panel.open_contract(cached)
	_check(scene.relationship_profile_panel.action_button_pool.any(func(button): return button.visible and str(button.get_meta("action_id", "")) == "Unfriend"), "Refreshed panel did not render Unfriend")
	# Normal service must publish the new story over the already cached list.
	state.pending_situations_engine.last_tick_ms = -100000
	state.pending_situations_engine.runtime_tick()
	var pending_payload: Dictionary = state.scenario_state.get("resident_pending_situations_payload_by_actor", {}).get(str(state.player.id), {})
	_check(JSON.stringify(pending_payload).contains("childhood_pact"), "New friendship story stayed absent from the resident pending list")
	_check(int(_story(state).get("cast_id", -1)) == peer.id, "New friendship did not admit its story in the same year")
	var instance := _story(state).duplicate(true)
	state.scenario_runtime_contract_engine.service_life_stories()
	_check(_story(state) == instance, "Repeated service duplicated or changed the story")
	_test_checkpoint(state, peer)
	await _press(scene, "Unfriend")
	_check(state.player.friends.is_empty() and peer.friends.is_empty(), "Unfriend was not reciprocal")
	_check(scene.diary_appends == 2, "Unfriend appended more than one diary result")
	cached = scene.get_meta("relationship_profile_contract_by_target", {}).get(str(peer.id), {})
	_check("Befriend" in _actions(cached), "Unfriend did not restore the Befriend button")
	# An active story retains its fixed person even if the friendship ends.
	state.scenario_runtime_contract_engine.service_life_stories()
	_check(int(_story(state).get("cast_id", -1)) == peer.id, "Unfriending replaced the story's recurring person")
	scene.relationship_profile_panel.open_contract(cached)
	var original := state.player
	state.player = state.npcs[2]
	state.player_id = state.player.id
	scene._on_relationship_profile_panel_action_requested("Befriend", peer.id)
	scene._on_relationship_browser_action_pressed("Befriend", peer.id, original.id)
	_check(state.player.friends.is_empty() and peer.friends.is_empty(), "Old profile action committed for a different actor")
	state.player = original
	state.player_id = original.id
	await _settle()
	# Adult friends must persist even before a story can protect its cast member.
	var adult_state := _fixture()
	adult_state.player.age = 30
	var adult_peer: Person = adult_state.npcs[1]
	adult_peer.age = 30
	var adult_scene := _scene_for_state(adult_state)
	var adult_profile := _profile(adult_state, adult_peer)
	adult_scene.relationship_profile_panel.open_contract(adult_profile)
	adult_scene.set_meta("relationship_profile_contract_by_target", {str(adult_peer.id): adult_profile})
	await _press(adult_scene, "Befriend")
	_check(adult_peer.id in adult_state.player.friends and adult_state.player.id in adult_peer.friends, "Adult friendship was not reciprocal")
	_check(adult_state.scenario_state.get("life_stories", {}).is_empty(), "Adult persistence fixture already had a story")
	_test_checkpoint(adult_state, adult_peer, false)
	adult_scene.gs = null
	adult_scene.queue_free()
	scene.gs = null
	scene.queue_free()
	await process_frame
	print("FRIENDSHIP ACTION TESTS: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
