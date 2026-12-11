extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error("SCHOOL PROGRESSION: " + message)

func _fixture(age: int = 5) -> GameState:
	var state := GameState.new()
	state.year = 2000
	state.era_engine = EraEngine.new(state)
	state.era = state.era_engine.eras.Modern.duplicate(true)
	var child := Person.new()
	child.id = 1
	child.first_name = "Alex"
	child.last_name = "School"
	child.age = age
	child.gender = "Female"
	child.parents = [2]
	var parent := Person.new()
	parent.id = 2
	parent.first_name = "Robin"
	parent.last_name = "School"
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
	return state

func _run() -> void:
	var state := _fixture()
	var school = state.school_engine
	# The visible age-up path always attends, including a sparsely bootstrapped
	# runtime without the legacy yearly school listener.
	var report: Dictionary = school.attend_school_year(state.player)
	_check(bool(report.get("success", false)), "First ordinary school year failed: " + str(report))
	_check(not report.get("diary_lines", []).is_empty() and report.get("text", "") in report.get("diary_lines", []), "School did not return its already committed experiences for the yearly diary")
	_check(school.enrollment.has(1), "Guardian-owned school entry was not committed")
	if school.enrollment.has(1):
		_check(int(school.enrollment[1].years_attended) == 1, "Entry did not attend exactly one year")
		_check(state.player.school_name != "", "School fields were not published")
		_check(not school.get_classmates(state.player).is_empty(), "School entry has no real classmates")
		var plan: Dictionary = school._minor_school_stage_plan_for(state.player, "elementary")
		_check(int(plan.get("custodian_id", -1)) == 2, "School plan lost its guardian")
		_check(bool(plan.get("enrollment_committed", false)), "School plan did not retain its commit")
		var before: int = state.npcs.size()
		school._commit_minor_school_stage_entry_if_due(state.player, "repeat_service")
		_check(state.npcs.size() == before and int(school.enrollment[1].years_attended) == 1, "Maintenance duplicated classmates or attendance")
		var serializer := GameStateSerializationRuntime.new(state)
		var payload: Dictionary = BinarySaveEngine.decode(BinarySaveEngine.encode(serializer._build_interactive_checkpoint_payload()))
		var saved_enrollment: Dictionary = payload.get("school_enrollment", {})
		var saved_record: Dictionary = saved_enrollment.get(1, saved_enrollment.get("1", {}))
		_check(str(saved_record.get("school_name", "")) == state.player.school_name and int(saved_record.get("years_attended", 0)) == 1, "Binary checkpoint lost school attendance")
		var saved_plans: Dictionary = payload.get("scenario_state", {}).get(SchoolEngine.SCHOOL_MINOR_STAGE_PLAN_STATE_KEY, {})
		_check(saved_plans.get("1", {}).get("elementary", {}) == JSON.parse_string(JSON.stringify(plan)), "Binary checkpoint lost guardian school plan")
		_test_checkpoint(state, payload, plan)
		state.year += 1
		state.player.age += 1
		school.attend_school_year(state.player)
		_check(int(school.enrollment[1].years_attended) == 2, "Next year restarted enrollment")
		state.year += 5
		state.player.age = 11
		school.attend_school_year(state.player)
		_check(str(school.enrollment[1].era_school_stage) == "middle", "Ordinary attendance did not advance school stage")
		var middle_plan: Dictionary = school._minor_school_stage_plan_for(state.player, "middle")
		_check(int(middle_plan.get("custodian_id", -1)) == 2 and bool(middle_plan.get("enrollment_committed", false)), "Next stage lost the guardian's plan")
	var baby := _fixture(1)
	baby.school_engine.attend_school_year(baby.player)
	_check(baby.school_engine.enrollment.is_empty(), "Infant was enrolled")
	var parent_state := _fixture()
	var child: Person = parent_state.player
	parent_state.player = parent_state.npcs[1]
	parent_state.player_id = 2
	parent_state.school_engine.attend_school_year(child)
	_check(parent_state.school_engine.enrollment.is_empty(), "Automatic entry bypassed the controlled parent's decision")
	# A player-controlled guardian's explicit choice remains the decision authority.
	var chosen: Dictionary = parent_state.school_engine._author_minor_school_stage_plan(parent_state.player, child, "elementary", "Private Elementary School", "era_school", "parent_player", "test_guardian_choice")
	_check(bool(chosen.get("success", false)), "Guardian school choice fixture was rejected")
	parent_state.school_engine.attend_school_year(child)
	_check(str(parent_state.school_engine.enrollment.get(1, {}).get("school_name", "")) == "Private Elementary School", "Attendance replaced the existing guardian choice")
	var restricted := _fixture(8)
	restricted.year = 100
	restricted.era = restricted.era_engine.eras.Ancient.duplicate(true)
	restricted.player.social_class = "Commoner"
	restricted.player.bending_type = "none"
	restricted.player.is_royal = false
	restricted.school_engine.attend_school_year(restricted.player)
	_check(restricted.school_engine.enrollment.is_empty(), "Automatic enrollment bypassed era education rights")
	_test_dual_checkpoint()
	print("SCHOOL PROGRESSION TESTS: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func _test_checkpoint(source: GameState, payload: Dictionary, plan: Dictionary) -> void:
	var restored := _fixture()
	var actor_rows: Array = payload.npcs.filter(func(row): return int(row.id) == 1)
	if not _check_row(actor_rows):
		return
	var materialized: Dictionary = RealityResidencyManager.new(restored)._materialize_checkpoint_resume_shell(restored, {
		"actor_id": 1, "actor_snapshot": actor_rows[0], "year": payload.year,
	}, "school-progression-checkpoint", {})
	_check(bool(materialized.get("success", false)), "Could not materialize saved school actor")
	var hydration := GameStateHydrationRuntime.new(restored)
	hydration.begin_resident_checkpoint_spatial_hydration(payload, {
		"household": payload.npcs, "city": [], "realm": [], "world": [],
	}, {"resident_restore": true, "runtime_scene_tree_access_allowed": false, "strict_one_item_per_slice": true})
	for step in range(20000):
		if not hydration.is_background_hydration_active():
			break
		hydration.run_background_hydration_slice(50)
	_check(not hydration.is_background_hydration_active(), "School checkpoint hydration did not finish")
	var school = restored.school_engine
	_check(int(school.enrollment.get(1, {}).get("years_attended", 0)) == 1, "Hydration lost school attendance")
	_check(str(school.enrollment.get(1, {}).get("school_name", "")) == source.player.school_name, "Hydration changed the chosen school")
	_check(school._minor_school_stage_plan_for(restored.player, "elementary") == JSON.parse_string(JSON.stringify(plan)), "Hydration changed the guardian's school plan")
	var original_peers: Array = source.school_engine.get_classmates(source.player).map(func(person): return person.id)
	var restored_peers: Array = school.get_classmates(restored.player).map(func(person): return person.id)
	_check(not restored_peers.is_empty() and restored_peers.any(func(id): return id in original_peers), "Continue lost every classmate before the child could make a friend")
	restored.year += 1
	restored.player.age += 1
	school.attend_school_year(restored.player)
	_check(int(school.enrollment.get(1, {}).get("years_attended", 0)) == 2, "Continuing school reset or duplicated attendance")
	_check(restored_peers.all(func(id): return school.get_classmates(restored.player).any(func(person): return person.id == id)), "Continuing school replaced a saved classmate")

func _check_row(rows: Array) -> bool:
	_check(not rows.is_empty(), "Checkpoint omitted the controlled pupil")
	return not rows.is_empty()

func _test_dual_checkpoint() -> void:
	var state := _fixture(10)
	var school = state.school_engine
	var era_key: String = school._school_key("Primary School", "era_school")
	var bending_key: String = school._school_key("Water School", "bending_school")
	school.enrollment[1] = {"mode": "dual", "era_school": "Primary School", "bending_school": "Water School", "status": "active", "started_age": 8}
	school.school_rosters[era_key] = [1] + range(100, 116)
	school.school_rosters[bending_key] = [1, 100] + range(116, 132)
	school.school_teachers[era_key] = [200, 201, 202]
	school.school_teachers[bending_key] = [202, 203, 204]
	for id in range(100, 132) + range(200, 205):
		var person := Person.new()
		person.id = id
		person.age = 10 if id < 200 else 40
		person.first_name = "Schoolmate%d" % id
		state.npcs.append(person)
	state._rebuild_npc_index()
	var payload: Dictionary = BinarySaveEngine.decode(BinarySaveEngine.encode(GameStateSerializationRuntime.new(state)._build_interactive_checkpoint_payload()))
	var retained_peers: Array = payload.npcs.filter(func(row): return int(row.id) >= 100 and int(row.id) < 200)
	var retained_teachers: Array = payload.npcs.filter(func(row): return int(row.id) >= 200)
	_check(retained_peers.size() == 12, "Dual enrollment did not retain the aggregate twelve unique peers")
	_check(retained_peers.any(func(row): return int(row.id) >= 116), "First school crowded out the second school circle")
	_check(retained_teachers.size() == 4, "Dual enrollment did not retain the aggregate four unique teachers")
	var restored := _fixture(10)
	var actor_rows: Array = payload.npcs.filter(func(row): return int(row.id) == 1)
	if not _check_row(actor_rows):
		return
	RealityResidencyManager.new(restored)._materialize_checkpoint_resume_shell(restored, {"actor_id": 1, "actor_snapshot": actor_rows[0], "year": payload.year}, "dual-school-checkpoint", {})
	var hydration := GameStateHydrationRuntime.new(restored)
	hydration.begin_resident_checkpoint_spatial_hydration(payload, {"household": payload.npcs, "city": [], "realm": [], "world": []}, {"resident_restore": true, "runtime_scene_tree_access_allowed": false, "strict_one_item_per_slice": true})
	for step in range(20000):
		if not hydration.is_background_hydration_active():
			break
		hydration.run_background_hydration_slice(50)
	_check(not hydration.is_background_hydration_active(), "Dual school checkpoint hydration did not finish")
	for key in [era_key, bending_key]:
		var roster: Array = restored.school_engine.school_rosters.get(key, [])
		var teachers: Array = restored.school_engine.school_teachers.get(key, [])
		_check(roster.any(func(id): return int(id) != 1), "Continue lost the existing circle for " + key)
		_check(not teachers.is_empty(), "Continue lost the teachers for " + key)
		for id in roster + teachers:
			var actual: Person = restored.get_npc_by_id(int(id))
			var original: Person = state.get_npc_by_id(int(id))
			_check(actual != null and original != null and actual.first_name == original.first_name and actual.age == original.age, "Continue changed a dual school actor")
