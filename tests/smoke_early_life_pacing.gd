extends "smoke_desktop_modes.gd"

# Observe ordinary Narrative birth and real Age Up input with the full catalog.
# No eligibility, cast, age, money, or story state is injected by this fixture.
func _age_and_save() -> void:
	_observe_pacing("entry")
	await super._age_and_save()

func _advance_one_year() -> bool:
	var advanced: bool = await super._advance_one_year()
	_observe_pacing("year")
	return advanced

func _observe_pacing(stage: String) -> void:
	var state: GameState = current_scene.get("gs")
	var buttons: Array = []
	for control in current_scene.find_children("*", "Button", true, false):
		if control.is_visible_in_tree() and not control.disabled:
			buttons.append({"name": control.name, "text": control.text})
	var pending: Array = []
	if state.scenario_runtime_contract_engine != null:
		for contract in state.scenario_runtime_contract_engine.active_popup_contracts.values():
			pending.append({"id":contract.get("id", ""), "title":contract.get("title", ""), "request":contract.get("request", ""), "responses":contract.get("response_options", []).size()})
	var diary: Array = state.life_diary_contract_engine.diary_entries_for_actor(state.player_id)
	print("EARLY LIFE PACING: ", JSON.stringify({
		"stage": stage, "age": state.player.age, "year": state.year,
		"actor_id": state.player_id, "parents": state.player.parents,
		"friends": state.player.friends, "job": state.player.job,
		"school_status": state.player.school_status,
		"stories": state.scenario_state.get("life_stories", {}),
		"contracts": pending, "buttons": buttons,
		"last_diary": diary.back() if not diary.is_empty() else [],
		"choices_made": choices_made,
	}))
