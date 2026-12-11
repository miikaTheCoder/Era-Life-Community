extends "smoke_early_life_pacing.gd"

# Full-catalog ordinary school and friendship route. No ages, friends, cast,
# enrollment, eligibility, affection or RNG are injected.
func _age_and_save() -> void:
	var state: GameState = current_scene.get("gs")
	var previous_entries: Array = state.life_diary_contract_engine.diary_entries_for_actor(state.player_id).duplicate(true)
	_observe_pacing("entry")
	for offset in range(years_per_run):
		if not await _advance_one_year():
			return
	await _answer_blocking_prompt()
	await create_timer(0.5).timeout
	await _play_friendship()
	if failed:
		return
	if not _check(state.scenario_state.get("life_stories", {}).get("actors", {}).get(str(state.player_id), {}).get("stories", {}).has("childhood_pact"), "Friendship route did not finish"):
		return
	await _save(previous_entries)
	if failed:
		return
	var record: Dictionary = state.scenario_state.life_stories.actors[str(state.player_id)].stories.childhood_pact
	var marker := FileAccess.open(OS.get_environment("XDG_DATA_HOME").path_join("childhood-check.json"), FileAccess.WRITE)
	marker.store_string(JSON.stringify({
		"actor": state.player_id, "friend": record.cast_id, "history": record.history,
		"school": state.player.school_name, "money": state.player.bank_balance,
		"enrollment": state.school_engine.enrollment.get(state.player_id, {}),
		"school_plans": state.scenario_state.get("school_engine_minor_stage_plan_state_v1", {}).get(str(state.player_id), {}),
		"classmates": state.school_engine.get_classmates(state.player).map(func(person): return person.id),
	}))
	marker.close()
	print("PLAYABLE CHILDHOOD: friendship, story choice and save PASS")

func _button_with_text(node: Node, wanted: String) -> Button:
	for control in node.find_children("*", "Button", true, false):
		if control.is_visible_in_tree() and not control.disabled and control.text.strip_edges().to_lower() == wanted.to_lower():
			return control
	return null

func _play_friendship() -> void:
	var state: GameState = current_scene.get("gs")
	if not _check(state.school_engine.enrollment.has(state.player_id), "Ordinary year did not enter school"):
		return
	if not _check(state.player.friends.is_empty(), "Route requires an ordinary child without an existing friend"):
		return
	if not await _click(_navigation_button("school")):
		return
	await create_timer(2).timeout
	await _capture("school-entry")
	print("CHILDHOOD SCHOOL UI: ", JSON.stringify({"panel":current_scene.get("current_panel"), "buttons":current_scene.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b):return b.text)}))
	var school = current_scene.get("school_hub_panel")
	if not _check(is_instance_valid(school) and school.is_visible_in_tree(), "School renderer is missing after Age Up"):
		return
	var social := _button_with_text(school, "Social")
	if not _check(social != null, "School Social tab missing") or not await _click(social):
		return
	await create_timer(2).timeout
	await _capture("school-classmates")
	var tried: Array = []
	var friend: Person = null
	for attempt in range(20):
		var candidate: Button = null
		var target_id := -1
		for button in school.find_children("*", "Button", true, false):
			if not button.is_visible_in_tree() or button.disabled:
				continue
			for connection in button.get_signal_connection_list("pressed"):
				var callback: Callable = connection.callable
				if str(callback.get_method()) == "_on_person_pressed":
					var args: Array = callback.get_bound_arguments()
					var person: Person = state.get_npc_by_id(int(args[0]), false)
					if person != null and person.id not in tried and abs(person.age - state.player.age) <= 5:
						candidate = button
						target_id = person.id
						break
			if candidate != null:
				break
		if not _check(candidate != null, "No untried real classmate card available") or not await _click(candidate):
			return
		tried.append(target_id)
		if not _check(await _wait_for(func(): return is_instance_valid(current_scene.get("relationship_profile_panel")) and current_scene.get("relationship_profile_panel").is_visible_in_tree(), 15), "Classmate profile did not open"):
			return
		var profile: Control = current_scene.get("relationship_profile_panel")
		await _capture("classmate-profile")
		var befriend := _button_with_text(profile, "Befriend")
		if not _check(befriend != null, "Real classmate profile has no Befriend action") or not await _click(befriend):
			return
		if not _check(await _wait_for(func(): return bool(current_scene.get("action_result_popup_open")), 15), "Friendship action has no visible result"):
			return
		await _capture("friendship-result")
		await _answer_blocking_prompt()
		await create_timer(1).timeout
		if target_id in state.player.friends:
			friend = state.get_npc_by_id(target_id, false)
			_check(state.player_id in friend.friends, "Friendship is not reciprocal")
			_check(_button_with_text(profile, "Unfriend") != null, "Returned profile did not refresh to Unfriend")
			_check(str(state.life_diary_contract_engine.diary_entries_for_actor(state.player_id)).count("I befriended %s %s." % [friend.first_name, friend.last_name]) == 1, "Friendship journal entry missing or duplicated")
			await _capture("friendship-established")
		await _click(profile.get("back_button"))
		await create_timer(1).timeout
		if friend != null:
			break
	if not _check(friend != null, "Twenty ordinary friendship invitations were refused"):
		return
	for button in school.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.text in ["×", "← RETURN TO LIFE"]:
			await _click(button)
			break
	if not _check(await _wait_for(func(): return state.scenario_state.get("life_stories", {}).get("actors", {}).get(str(state.player_id), {}).get("stories", {}).has("childhood_pact"), 30), "Friendship did not admit its story in the same year"):
		return
	var record: Dictionary = state.scenario_state.life_stories.actors[str(state.player_id)].stories.childhood_pact
	_check(int(record.cast_id) == friend.id, "Childhood story replaced the friend")
	await _click(current_scene.get("pending_situations_button"))
	await create_timer(1).timeout
	var viewer: PopupViewer = current_scene.get("popup_viewer")
	if not _check(viewer != null and viewer.is_visible_in_tree(), "Pending Situations did not open"):
		return
	var source_id: String = state.scenario_runtime_contract_engine.life_story_engine._contract_id(record)
	var view_id := ""
	for id in viewer.active_contracts:
		if str(viewer.active_contracts[id].get("source_contract_id", viewer.active_contracts[id].get("id", ""))) == source_id:
			view_id = str(id)
	if not _check(view_id != "", "Story missing from Pending Situations"):
		return
	current_scene.call("_on_popup_viewer_contract_selected", view_id)
	await create_timer(1).timeout
	await _capture("childhood-story")
	var story_choice := _button_with_text(viewer, "Walk home together")
	if not _check(story_choice != null, "Childhood story response button missing") or not await _click(story_choice):
		return
	_check(await _wait_for(func(): return str(record.status) == "waiting", 15), "Story response did not commit")
	_check(record.history.size() == 1, "Story response duplicated")
	await _answer_blocking_prompt()
	await create_timer(1).timeout
	if viewer.is_visible_in_tree():
		viewer.call("_on_close_pressed")
	await create_timer(1).timeout

func _restore() -> void:
	await super._restore()
	if failed or years_per_run > 0:
		return
	var marker_path := OS.get_environment("XDG_DATA_HOME").path_join("childhood-check.json")
	if not _check(FileAccess.file_exists(marker_path), "Missing childhood save expectations"):
		return
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(marker_path))
	var state: GameState = current_scene.get("gs")
	var record: Dictionary = state.scenario_state.get("life_stories", {}).get("actors", {}).get(str(state.player_id), {}).get("stories", {}).get("childhood_pact", {})
	_check(state.player_id == int(expected.actor) and int(expected.friend) in state.player.friends, "Cold Continue changed actor or friendship")
	var friend: Person = state.get_npc_by_id(int(expected.friend), false)
	_check(friend != null and state.player_id in friend.friends, "Cold Continue lost the reciprocal friend")
	_check(JSON.stringify(record.get("history", [])) == JSON.stringify(expected.history), "Cold Continue changed story choices")
	_check(state.player.school_name == str(expected.school) and state.player.bank_balance == float(expected.money), "Cold Continue changed school or balance")
	_check(JSON.parse_string(JSON.stringify(state.school_engine.enrollment.get(state.player_id, {}))) == expected.enrollment, "Cold Continue changed school attendance")
	_check(JSON.parse_string(JSON.stringify(state.scenario_state.get("school_engine_minor_stage_plan_state_v1", {}).get(str(state.player_id), {}))) == expected.school_plans, "Cold Continue changed the guardian school plans")
	var classmates: Array = state.school_engine.get_classmates(state.player).map(func(person): return person.id)
	var saved_expectations: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://desktop-expected.json"))
	var payload: Dictionary = BinarySaveEngine.decode(FileAccess.get_file_as_bytes(str(saved_expectations.path)))
	var enrollment: Dictionary = state.school_engine.enrollment.get(state.player_id, {})
	var school_key: String = state.school_engine._school_key(state.school_engine._school_record_name(enrollment), str(enrollment.get("mode", "era_school")))
	var retained: Array = payload.get("school_rosters", {}).get(school_key, []).map(func(id): return int(id)).filter(func(id): return id != state.player_id)
	var original_classmates: Array = expected.classmates.map(func(id): return int(id))
	# Compact saves retain a bounded circle. Background population may add others.
	_check(not retained.is_empty() and retained.all(func(id): return id in classmates and id in original_classmates), "Cold Continue lost a retained classmate")
	for row in payload.get("npcs", []):
		if int(row.id) not in retained:
			continue
		var person: Person = state.get_npc_by_id(int(row.id), false)
		_check(person != null and person.first_name == str(row.first_name) and person.last_name == str(row.last_name) and person.age == int(row.age), "Cold Continue changed a retained classmate's identity")
	if not failed:
		print("PLAYABLE CHILDHOOD: cold identity, friend, school, history and money PASS")
