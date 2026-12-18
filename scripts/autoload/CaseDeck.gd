extends Node
## Modular JSON data loader and campaign case deck manager.
## Guarantees zero repeats across a campaign, narrative anchor ordering,
## randomized pool shuffling, and topological figure dependency checks.

const PROLOGUE_PATH: String = "res://data/prologue.json"
const MANUAL_PATH: String = "res://data/manual.json"
const FIGURES_PATH: String = "res://data/figures.json"
const CASES_DIR: String = "res://data/cases/"

var used_case_ids: Dictionary = {}

var _prologue: Array[Dictionary] = []
var _manual: Dictionary = {}
var _figures: Array[Dictionary] = []
var _figures_by_id: Dictionary = {}
var _all_cases: Array[Dictionary] = []
var _cases_by_id: Dictionary = {}
var _case_load_order: Dictionary = {}
var _week_openings: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	reload_all_data()


func reload_all_data() -> void:
	_prologue.clear()
	_manual.clear()
	_figures.clear()
	_figures_by_id.clear()
	_all_cases.clear()
	_cases_by_id.clear()
	_case_load_order.clear()
	_week_openings.clear()

	_load_prologue()
	_load_manual()
	_load_figures()
	_load_case_packs()


func reset_campaign() -> void:
	used_case_ids.clear()
	_rng.randomize()


func mark_case_used(case_id: String) -> void:
	var clean_id: String = case_id.strip_edges()
	if not clean_id.is_empty():
		used_case_ids[clean_id] = true


func is_case_used(case_id: String) -> bool:
	return used_case_ids.has(case_id)


func build_week_queue(week_num: int, max_cases: int = 5) -> Array[Dictionary]:
	if _all_cases.is_empty():
		reload_all_data()

	var queue: Array[Dictionary] = []
	if max_cases <= 0:
		return queue

	var lead_anchors: Array[Dictionary] = []
	var finale_anchors: Array[Dictionary] = []
	var pool: Array[Dictionary] = []

	for c in _all_cases:
		var cid: String = String(c.get("id", ""))
		if cid.is_empty() or used_case_ids.has(cid):
			continue
		if not _is_case_eligible_for_week(c, week_num):
			continue

		if bool(c.get("is_anchor", false)):
			var is_finale: bool = bool(c.get("is_finale", false)) or String(c.get("anchor_position", "")).to_lower() == "end"
			if is_finale:
				finale_anchors.append(c)
			else:
				lead_anchors.append(c)
		else:
			pool.append(c)

	# Preserve strict narrative order for anchors
	lead_anchors.sort_custom(_sort_anchors)
	finale_anchors.sort_custom(_sort_anchors)

	# Shuffle non-anchor pool cases (Fisher-Yates)
	_shuffle_cases(pool)

	# Build initial set of known/documented figures
	var available_figures: Dictionary = _build_initial_available_figures()

	# Reserve room for finale anchors if enough slots exist
	var target_before_finale: int = maxi(0, max_cases - finale_anchors.size())

	# Phase 1: Schedule lead anchors in narrative order, resolving prerequisites from pool if needed
	while not lead_anchors.is_empty() and queue.size() < max_cases:
		var next_anchor: Dictionary = lead_anchors[0]
		if _are_dependencies_met(next_anchor, available_figures):
			lead_anchors.remove_at(0)
			_commit_case_to_queue(next_anchor, queue, available_figures)
		else:
			# Anchor needs a figure not yet introduced: try finding a ready pool case that unlocks it
			var needed: Array[String] = _get_missing_figures(next_anchor, available_figures)
			var unlock_idx: int = _find_ready_case_index(pool, available_figures, needed)
			if unlock_idx == -1:
				unlock_idx = _find_ready_case_index(pool, available_figures, [])
			if unlock_idx != -1:
				var helper_case: Dictionary = pool[unlock_idx]
				pool.remove_at(unlock_idx)
				_commit_case_to_queue(helper_case, queue, available_figures)
			else:
				push_warning(
					"CaseDeck: Anchor case '%s' skipped due to unmet requires_figures %s." % [
						String(next_anchor.get("id", "?")), str(needed)
					]
				)
				lead_anchors.remove_at(0)

	# Phase 2: Fill mid-week slots from shuffled pool while checking topological dependencies
	while queue.size() < target_before_finale and not pool.is_empty():
		var prefer_for_finale: Array[String] = []
		if not finale_anchors.is_empty():
			var slots_left: int = target_before_finale - queue.size()
			var finale_missing: Array[String] = []
			for fa in finale_anchors:
				for mfid in _get_missing_figures(fa, available_figures):
					if not finale_missing.has(mfid):
						finale_missing.append(mfid)
			if not finale_missing.is_empty() and slots_left <= finale_missing.size():
				prefer_for_finale = finale_missing

		var next_idx: int = _find_ready_case_index(pool, available_figures, prefer_for_finale)
		if next_idx == -1:
			break
		var picked: Dictionary = pool[next_idx]
		pool.remove_at(next_idx)
		_commit_case_to_queue(picked, queue, available_figures)

	# Phase 3: Schedule finale anchors in narrative order
	while not finale_anchors.is_empty() and queue.size() < max_cases:
		var finale: Dictionary = finale_anchors[0]
		if _are_dependencies_met(finale, available_figures):
			finale_anchors.remove_at(0)
			_commit_case_to_queue(finale, queue, available_figures)
		else:
			var needed_f: Array[String] = _get_missing_figures(finale, available_figures)
			var unlock_f_idx: int = _find_ready_case_index(pool, available_figures, needed_f)
			if unlock_f_idx != -1 and queue.size() < max_cases - 1:
				var helper_f: Dictionary = pool[unlock_f_idx]
				pool.remove_at(unlock_f_idx)
				_commit_case_to_queue(helper_f, queue, available_figures)
			else:
				push_warning(
					"CaseDeck: Finale anchor '%s' skipped due to unmet requires_figures %s." % [
						String(finale.get("id", "?")), str(needed_f)
					]
				)
				finale_anchors.remove_at(0)

	# Phase 4: Top up any remaining slots if finale anchors were fewer or blocked
	while queue.size() < max_cases and not pool.is_empty():
		var fill_idx: int = _find_ready_case_index(pool, available_figures, [])
		if fill_idx == -1:
			break
		var extra: Dictionary = pool[fill_idx]
		pool.remove_at(fill_idx)
		_commit_case_to_queue(extra, queue, available_figures)

	return queue


func get_prologue() -> Array[Dictionary]:
	if _prologue.is_empty():
		_load_prologue()
	var out: Array[Dictionary] = []
	for scene in _prologue:
		out.append(scene.duplicate(true))
	return out


func get_manual() -> Dictionary:
	return _manual.duplicate(true)


func get_figures() -> Array:
	var out: Array = []
	for fig in _figures:
		out.append(fig.duplicate(true))
	return out


func get_figure_by_id(id: String) -> Dictionary:
	if _figures_by_id.has(id):
		return (_figures_by_id[id] as Dictionary).duplicate(true)
	return {}


func get_week_opening(week_num: int) -> Dictionary:
	var key_str: String = str(week_num)
	if _week_openings.has(key_str):
		return (_week_openings[key_str] as Dictionary).duplicate(true)
	if _week_openings.has(week_num):
		return (_week_openings[week_num] as Dictionary).duplicate(true)

	return {
		"week": week_num,
		"title": "SEMANA %d · SUBSUELO B DEL ARCHIVO ÚNICO" % week_num,
		"date": "Año 2094 · Año 26 de la Mancomunidad Humana",
		"memo_from": "Dirección General de Memoria y Continuidad",
		"body": "La caja de esta semana acaba de bajar por el montacargas. Coteje sellos, cronologías y firmas con el Manual de Verificación. Los errores se descuentan del jornal; las dudas van a Reserva Secreta."
	}


func get_cross_references(figure_id: String) -> Array[Dictionary]:
	var refs: Array[Dictionary] = []
	var target: String = figure_id.strip_edges()
	if target.is_empty():
		return refs

	var gs: Node = get_node_or_null("/root/GameState")
	if gs == null or not ("validated_cases" in gs):
		return refs

	var history: Array = gs.get("validated_cases") as Array
	for item_raw in history:
		if typeof(item_raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = item_raw as Dictionary
		var matched: bool = false

		var linked: Variant = entry.get("linked_figures", [])
		if typeof(linked) == TYPE_ARRAY:
			for fid in (linked as Array):
				if String(fid) == target:
					matched = true
					break

		if not matched:
			var cdata: Variant = entry.get("case_data", {})
			if typeof(cdata) == TYPE_DICTIONARY:
				for fig in _get_case_all_figures(cdata as Dictionary):
					if fig == target:
						matched = true
						break

		if matched:
			refs.append(entry.duplicate(true))

	return refs


func get_case_by_id(case_id: String) -> Dictionary:
	if _cases_by_id.has(case_id):
		return (_cases_by_id[case_id] as Dictionary).duplicate(true)
	return {}


func get_total_loaded_cases() -> int:
	return _all_cases.size()


func get_remaining_case_count() -> int:
	var count: int = 0
	for c in _all_cases:
		var cid: String = String(c.get("id", ""))
		if not cid.is_empty() and not used_case_ids.has(cid):
			count += 1
	return count


# --- Data Loading ---

func _load_json_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_warning("CaseDeck: JSON file not found: %s" % path)
		return null

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("CaseDeck: Failed to open '%s' (err %d)." % [path, FileAccess.get_open_error()])
		return null

	var text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		push_error("CaseDeck: Invalid JSON syntax in '%s'." % path)
	return parsed


func _load_prologue() -> void:
	var parsed: Variant = _load_json_file(PROLOGUE_PATH)
	var raw_list: Array = []
	if typeof(parsed) == TYPE_ARRAY:
		raw_list = parsed as Array
	elif typeof(parsed) == TYPE_DICTIONARY:
		var d: Dictionary = parsed as Dictionary
		if d.has("scenes") and typeof(d["scenes"]) == TYPE_ARRAY:
			raw_list = d["scenes"] as Array
	for item in raw_list:
		if typeof(item) == TYPE_DICTIONARY:
			_prologue.append((item as Dictionary).duplicate(true))


func _load_manual() -> void:
	var parsed: Variant = _load_json_file(MANUAL_PATH)
	if typeof(parsed) == TYPE_DICTIONARY:
		_manual = parsed as Dictionary
		_extract_week_openings_from_dict(_manual)


func _load_figures() -> void:
	var parsed: Variant = _load_json_file(FIGURES_PATH)
	var list_raw: Array = []

	if typeof(parsed) == TYPE_ARRAY:
		list_raw = parsed as Array
	elif typeof(parsed) == TYPE_DICTIONARY:
		var d: Dictionary = parsed as Dictionary
		if d.has("figures") and typeof(d["figures"]) == TYPE_ARRAY:
			list_raw = d["figures"] as Array

	for item in list_raw:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var fig: Dictionary = item as Dictionary
		var fid: String = String(fig.get("id", "")).strip_edges()
		if fid.is_empty():
			continue
		_figures.append(fig)
		_figures_by_id[fid] = fig


func _load_case_packs() -> void:
	var dir: DirAccess = DirAccess.open(CASES_DIR)
	if dir == null:
		push_warning("CaseDeck: Cases directory '%s' does not exist yet." % CASES_DIR)
		return

	var json_files: Array[String] = []
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.to_lower().ends_with(".json"):
			json_files.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()

	json_files.sort()

	for fname in json_files:
		var full_path: String = CASES_DIR.path_join(fname)
		var parsed: Variant = _load_json_file(full_path)
		if parsed == null:
			continue

		if typeof(parsed) == TYPE_ARRAY:
			for entry in (parsed as Array):
				if typeof(entry) == TYPE_DICTIONARY:
					_register_case(entry as Dictionary, fname)
		elif typeof(parsed) == TYPE_DICTIONARY:
			var pack: Dictionary = parsed as Dictionary
			_extract_week_openings_from_dict(pack)

			if pack.has("cases") and typeof(pack["cases"]) == TYPE_ARRAY:
				var pack_week: int = int(pack.get("week", 0))
				for entry in (pack["cases"] as Array):
					if typeof(entry) == TYPE_DICTIONARY:
						var cdict: Dictionary = (entry as Dictionary).duplicate(true)
						if pack_week > 0 and not cdict.has("week") and not cdict.has("week_min") and not cdict.has("min_week"):
							cdict["week"] = pack_week
						_register_case(cdict, fname)
			elif pack.has("id"):
				_register_case(pack, fname)


func _register_case(case_dict: Dictionary, source_file: String) -> void:
	var cid: String = String(case_dict.get("id", "")).strip_edges()
	if cid.is_empty():
		push_warning("CaseDeck: Case without 'id' ignored in '%s'." % source_file)
		return
	if _cases_by_id.has(cid):
		push_warning("CaseDeck: Duplicate case id '%s' in '%s' ignored." % [cid, source_file])
		return
	_cases_by_id[cid] = case_dict
	_case_load_order[cid] = _all_cases.size()
	_all_cases.append(case_dict)


func _extract_week_openings_from_dict(container: Dictionary) -> void:
	var openings_raw: Variant = container.get("week_openings", null)
	if typeof(openings_raw) == TYPE_DICTIONARY:
		for k in (openings_raw as Dictionary).keys():
			var val: Variant = (openings_raw as Dictionary)[k]
			if typeof(val) == TYPE_DICTIONARY:
				_week_openings[String(k)] = (val as Dictionary).duplicate(true)
	elif typeof(openings_raw) == TYPE_ARRAY:
		for item in (openings_raw as Array):
			if typeof(item) == TYPE_DICTIONARY:
				var od: Dictionary = item as Dictionary
				var wkey: String = str(int(od.get("week", 1)))
				_week_openings[wkey] = od.duplicate(true)

	var single_opening: Variant = container.get("week_opening", null)
	if typeof(single_opening) == TYPE_DICTIONARY:
		var od_single: Dictionary = (single_opening as Dictionary).duplicate(true)
		var w_num: int = int(od_single.get("week", container.get("week", 1)))
		if not od_single.has("week"):
			od_single["week"] = w_num
		_week_openings[str(w_num)] = od_single

	var gazette_opening: Variant = container.get("gazette_opening", null)
	if typeof(gazette_opening) == TYPE_DICTIONARY:
		var od_gaz: Dictionary = (gazette_opening as Dictionary).duplicate(true)
		var g_week: int = int(od_gaz.get("week", container.get("week", 1)))
		if not od_gaz.has("week"):
			od_gaz["week"] = g_week
		_week_openings[str(g_week)] = od_gaz


# --- Scheduling & Topological Dependency Helpers ---

func _is_case_eligible_for_week(case_dict: Dictionary, week_num: int) -> bool:
	if case_dict.has("week"):
		var w: int = int(case_dict.get("week", 0))
		if w > 0 and w != week_num:
			return false

	var min_w: int = int(case_dict.get("week_min", case_dict.get("min_week", 1)))
	var max_w: int = int(case_dict.get("week_max", case_dict.get("max_week", 999)))
	return week_num >= min_w and week_num <= max_w


func _sort_anchors(a: Dictionary, b: Dictionary) -> bool:
	var order_a: int = int(a.get("anchor_order", a.get("order", 999)))
	var order_b: int = int(b.get("anchor_order", b.get("order", 999)))
	if order_a != order_b:
		return order_a < order_b
	var id_a: String = String(a.get("id", ""))
	var id_b: String = String(b.get("id", ""))
	var idx_a: int = int(_case_load_order.get(id_a, 99999))
	var idx_b: int = int(_case_load_order.get(id_b, 99999))
	if idx_a != idx_b:
		return idx_a < idx_b
	return id_a < id_b


func _shuffle_cases(arr: Array[Dictionary]) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: Dictionary = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _build_initial_available_figures() -> Dictionary:
	var available: Dictionary = {}

	# Figures already seen in GameState
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and "seen_figures" in gs:
		var seen: Dictionary = gs.get("seen_figures") as Dictionary
		for fid in seen.keys():
			if bool(seen[fid]):
				available[String(fid)] = true

	# Figures pre-documented in figures.json
	for fig in _figures:
		var fid: String = String(fig.get("id", ""))
		if fid.is_empty():
			continue
		var pre_doc: bool = (
			bool(fig.get("in_manual_start", false))
			or bool(fig.get("known_from_start", false))
			or bool(fig.get("in_manual", false))
			or bool(fig.get("documented_in_manual", false))
		)
		if pre_doc:
			available[fid] = true

	# Figures explicitly listed as documented in manual.json
	for key_name in ["documented_figures", "known_figures"]:
		var raw_list: Variant = _manual.get(key_name, [])
		if typeof(raw_list) == TYPE_ARRAY:
			for item in (raw_list as Array):
				var fid: String = String(item).strip_edges()
				if not fid.is_empty():
					available[fid] = true

	return available


func _get_case_required_figures(case_dict: Dictionary) -> Array[String]:
	var reqs: Array[String] = []
	var raw: Variant = case_dict.get("requires_figures", [])
	if typeof(raw) == TYPE_ARRAY:
		for item in (raw as Array):
			var fid: String = String(item).strip_edges()
			if not fid.is_empty() and not reqs.has(fid):
				reqs.append(fid)
	return reqs


func _get_case_introduced_figures(case_dict: Dictionary) -> Array[String]:
	var reqs: Array[String] = _get_case_required_figures(case_dict)
	var intro: Array[String] = []

	for field_name in ["introduces_figures", "linked_figures", "figures"]:
		var raw: Variant = case_dict.get(field_name, [])
		if typeof(raw) == TYPE_ARRAY:
			for item in (raw as Array):
				var fid: String = String(item).strip_edges()
				if fid.is_empty() or intro.has(fid):
					continue
				# Explicit introduces_figures always count; linked_figures count unless required
				if field_name == "introduces_figures" or not reqs.has(fid):
					intro.append(fid)

	var single_fig: String = String(case_dict.get("figure_id", "")).strip_edges()
	if not single_fig.is_empty() and not intro.has(single_fig) and not reqs.has(single_fig):
		intro.append(single_fig)

	return intro


func _get_case_all_figures(case_dict: Dictionary) -> Array[String]:
	var all_figs: Array[String] = []
	for field_name in ["introduces_figures", "linked_figures", "figures", "requires_figures"]:
		var raw: Variant = case_dict.get(field_name, [])
		if typeof(raw) == TYPE_ARRAY:
			for item in (raw as Array):
				var fid: String = String(item).strip_edges()
				if not fid.is_empty() and not all_figs.has(fid):
					all_figs.append(fid)
	var single_fig: String = String(case_dict.get("figure_id", "")).strip_edges()
	if not single_fig.is_empty() and not all_figs.has(single_fig):
		all_figs.append(single_fig)
	return all_figs


func _are_dependencies_met(case_dict: Dictionary, available_figures: Dictionary) -> bool:
	for req_id in _get_case_required_figures(case_dict):
		if not available_figures.has(req_id):
			return false
	return true


func _get_missing_figures(case_dict: Dictionary, available_figures: Dictionary) -> Array[String]:
	var missing: Array[String] = []
	for req_id in _get_case_required_figures(case_dict):
		if not available_figures.has(req_id):
			missing.append(req_id)
	return missing


func _find_ready_case_index(
	candidates: Array[Dictionary],
	available_figures: Dictionary,
	prefer_introducing: Array[String]
) -> int:
	if not prefer_introducing.is_empty():
		for i in range(candidates.size()):
			var c: Dictionary = candidates[i]
			if not _are_dependencies_met(c, available_figures):
				continue
			var intros: Array[String] = _get_case_introduced_figures(c)
			for wanted in prefer_introducing:
				if intros.has(wanted):
					return i

	for i in range(candidates.size()):
		if _are_dependencies_met(candidates[i], available_figures):
			return i

	return -1


func _commit_case_to_queue(
	case_dict: Dictionary,
	queue: Array[Dictionary],
	available_figures: Dictionary
) -> void:
	for fig_id in _get_case_introduced_figures(case_dict):
		available_figures[fig_id] = true
	queue.append(case_dict.duplicate(true))
