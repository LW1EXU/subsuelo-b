extends Node
## Global campaign state, economy, ideology metrics, family survival,
## stamped archive history (with retroactive declassification), and save/load.

signal money_changed(new_amount: int)
signal ticker_updated(text: String)
signal notebook_updated()
signal archive_updated()
signal stats_changed()

const SAVE_PATH: String = "user://archivo_save_v02.json"

const ACTION_EXHIBIT: String = "exhibit"
const ACTION_DESTROY: String = "destroy"
const ACTION_RESERVE: String = "reserve"

const COST_RENT: int = 20
const COST_FOOD: int = 12
const COST_HEAT: int = 8
const COST_MEDS: int = 10
const COST_LUXURY: int = 12

const HEALTH_LABELS: Array[String] = ["Crítico", "Afectado", "Estable", "Bien"]

# Campaign progression
var week: int = 1
var max_weeks: int = 2

# Economy
var credits: int = 30
var base_weekly_salary: int = 40
var week_bonuses: int = 0
var week_fines: int = 0
var week_bribes: int = 0
var total_bribes: int = 0
var salary_paid_this_week: bool = false

# Ideological & moral indicators
var integrity: int = 0
var hegemony: int = 0
var consciousness: int = 0

# Family roster: each dict has {id, name, role, status, health: int (0..3)}
var family: Array[Dictionary] = []

# Knowledge & archive history
var seen_figures: Dictionary = {}
var validated_cases: Array[Dictionary] = []
var auto_clues: Array[Dictionary] = []
var player_notes: String = ""

# Live media & double-voice Semanario
var ticker_history: Array[String] = []
var week_elite_news: Array[Dictionary] = []
var week_worker_news: Array[Dictionary] = []


func _ready() -> void:
	if family.is_empty():
		reset_new_game()


func reset_new_game() -> void:
	week = 1
	max_weeks = 2

	credits = 30
	base_weekly_salary = 40
	week_bonuses = 0
	week_fines = 0
	week_bribes = 0
	total_bribes = 0
	salary_paid_this_week = false

	integrity = 0
	hegemony = 0
	consciousness = 0

	family = _create_default_family()
	seen_figures.clear()
	validated_cases.clear()
	auto_clues.clear()
	player_notes = ""

	ticker_history.clear()
	week_elite_news.clear()
	week_worker_news.clear()

	var deck: Node = get_node_or_null("/root/CaseDeck")
	if deck != null and deck.has_method("reset_campaign"):
		deck.call("reset_campaign")

	add_ticker_message("BOLETÍN PLANETARIO · Año 2094 (Año 26 de la Mancomunidad): Subsuelo B del Archivo Único en turno activo.")

	money_changed.emit(credits)
	notebook_updated.emit()
	archive_updated.emit()
	stats_changed.emit()


func _create_default_family() -> Array[Dictionary]:
	var roster: Array[Dictionary] = [
		{
			"id": "elena",
			"name": "Elena",
			"role": "Pareja",
			"status": "Estable — Turno doble en lavandería municipal",
			"health": 2
		},
		{
			"id": "tomas",
			"name": "Tomás",
			"role": "Hijo",
			"status": "Afectado — Bronquitis crónica por smog de los ductos",
			"health": 1
		},
		{
			"id": "marta",
			"name": "Doña Marta",
			"role": "Madre",
			"status": "Estable — Artrosis agravada por humedad del módulo",
			"health": 2
		}
	]
	return roster


func get_health_label(health_level: int) -> String:
	var idx: int = clampi(health_level, 0, HEALTH_LABELS.size() - 1)
	return HEALTH_LABELS[idx]


func normalize_action(raw_action: String) -> String:
	var a: String = raw_action.strip_edges().to_lower()
	match a:
		"exhibit", "exhibir", "approve", "aprobar", "verdadero", "publicar":
			return ACTION_EXHIBIT
		"destroy", "destruir", "burn", "ocultar", "falso", "purgar":
			return ACTION_DESTROY
		"reserve", "reserva", "duda", "en_duda", "en duda", "secreto", "archivo_secreto":
			return ACTION_RESERVE
		_:
			push_warning("GameState: Unknown verdict action '%s', defaulting to 'reserve'." % raw_action)
			return ACTION_RESERVE


func add_ticker_message(text: String) -> void:
	var clean: String = text.strip_edges()
	if clean.is_empty():
		return
	ticker_history.append(clean)
	ticker_updated.emit(clean)


func set_player_notes(notes: String) -> void:
	if player_notes == notes:
		return
	player_notes = notes
	notebook_updated.emit()


func record_clue(case_code: String, text: String, is_anomaly: bool) -> bool:
	var clean_code: String = case_code.strip_edges()
	var clean_text: String = text.strip_edges()
	if clean_text.is_empty():
		return false

	for existing in auto_clues:
		if String(existing.get("case_code", "")) == clean_code and String(existing.get("text", "")) == clean_text:
			return false

	auto_clues.append({
		"case_code": clean_code,
		"text": clean_text,
		"is_anomaly": is_anomaly
	})
	notebook_updated.emit()
	return true


func register_seen_figure(figure_id: String) -> void:
	var clean_id: String = figure_id.strip_edges()
	if not clean_id.is_empty():
		seen_figures[clean_id] = true


func apply_verdict(case_data: Dictionary, action: String) -> Dictionary:
	var norm_action: String = normalize_action(action)
	var case_id: String = String(case_data.get("id", "case_%d" % (validated_cases.size() + 1)))
	var case_title: String = String(case_data.get("title", "Expediente sin título"))
	var case_code: String = String(case_data.get("code", case_id.to_upper()))

	var outcome_cfg: Dictionary = _resolve_outcome_config(case_data, norm_action)

	var bonus: int = int(outcome_cfg.get("bonus", 0))
	var fine: int = absi(int(outcome_cfg.get("fine", 0)))
	var bribe: int = int(outcome_cfg.get("bribe", 0))
	var extra_money: int = int(outcome_cfg.get("money_delta", 0))

	# Narrative JSON schema support: outcomes[action].money (>0 = bonus, <0 = fine)
	if outcome_cfg.has("money"):
		var outcome_money: int = int(outcome_cfg.get("money", 0))
		if outcome_money > 0 and not outcome_cfg.has("bonus"):
			bonus += outcome_money
		elif outcome_money < 0 and not outcome_cfg.has("fine"):
			fine += absi(outcome_money)

	var integrity_delta: int = int(outcome_cfg.get("integrity_delta", outcome_cfg.get("integrity", 0)))
	var hegemony_delta: int = int(outcome_cfg.get("hegemony_delta", outcome_cfg.get("hegemony", 0)))
	var consciousness_delta: int = int(outcome_cfg.get("consciousness_delta", outcome_cfg.get("consciousness", 0)))

	# Apply fallback heuristics only if no explicit outcome block existed in the JSON
	var outcomes_map: Variant = case_data.get("outcomes", null)
	var has_explicit_outcome: bool = (typeof(outcomes_map) == TYPE_DICTIONARY and (outcomes_map as Dictionary).has(norm_action))
	var was_correct_official: bool = bool(
		outcome_cfg.get("ok", outcome_cfg.get("is_official_match", outcome_cfg.get("is_correct", false)))
	)

	if not has_explicit_outcome:
		var official_verdict: String = normalize_action(String(case_data.get("official_verdict", case_data.get("recommended_action", ACTION_EXHIBIT))))
		if norm_action == ACTION_RESERVE:
			was_correct_official = (official_verdict == ACTION_RESERVE)
			integrity_delta += 1
		elif norm_action == official_verdict:
			was_correct_official = true
			bonus += int(case_data.get("bonus_amount", 5))
			hegemony_delta += 1
		else:
			was_correct_official = false
			fine += int(case_data.get("fine_amount", 5))
			consciousness_delta += 1

	# Top-level bribe support: {sender, text, amount, target_action} or {action, amount} or bribe_action/bribe_amount
	if bribe == 0 and not outcome_cfg.has("bribe"):
		var top_bribe: Variant = case_data.get("bribe", null)
		if typeof(top_bribe) == TYPE_DICTIONARY:
			var bd: Dictionary = top_bribe as Dictionary
			var b_act: String = String(bd.get("target_action", bd.get("action", "")))
			if not b_act.is_empty() and normalize_action(b_act) == norm_action:
				bribe = int(bd.get("amount", 0))
		else:
			var top_bribe_act: String = String(case_data.get("bribe_action", ""))
			if not top_bribe_act.is_empty() and normalize_action(top_bribe_act) == norm_action:
				bribe = int(case_data.get("bribe_amount", 0))

	# Economy accounting
	week_bonuses += bonus
	week_fines += fine
	week_bribes += bribe
	total_bribes += bribe

	var net_money: int = bonus - fine + bribe + extra_money
	if net_money != 0:
		credits += net_money
		money_changed.emit(credits)

	# Ideological & moral stats
	integrity += integrity_delta
	hegemony += hegemony_delta
	consciousness += consciousness_delta

	# Register all figures mentioned or introduced by this case
	var linked_figures: Array[String] = _extract_case_figures(case_data)
	for fig_id in linked_figures:
		register_seen_figure(fig_id)

	# Mark used in CaseDeck as defense-in-depth
	var deck: Node = get_node_or_null("/root/CaseDeck")
	if deck != null and deck.has_method("mark_case_used"):
		deck.call("mark_case_used", case_id)

	# Archive record for inspection & retroactive declassification
	var can_retro: bool = bool(case_data.get("can_retro_declassify", true))
	var archive_entry: Dictionary = {
		"case_id": case_id,
		"title": case_title,
		"code": case_code,
		"week": week,
		"action": norm_action,
		"initial_action": norm_action,
		"status_label": _action_label_es(norm_action),
		"linked_figures": linked_figures,
		"can_retro_declassify": can_retro,
		"retro_changed": false,
		"resolved_from_reserve": false,
		"bribe_taken": bribe > 0,
		"was_correct_official": was_correct_official,
		"case_data": case_data.duplicate(true)
	}
	validated_cases.append(archive_entry)

	# Ticker & double-voice Semanario articles
	var ticker_text: String = String(outcome_cfg.get("ticker", ""))
	if ticker_text.is_empty():
		ticker_text = _build_default_ticker(case_code, case_title, norm_action)
	add_ticker_message(ticker_text)

	var elite_article: Dictionary = _extract_news_article(
		outcome_cfg, "elite_news", "elite", case_id, case_title, norm_action, true, false
	)
	var worker_article: Dictionary = _extract_news_article(
		outcome_cfg, "worker_news", "worker", case_id, case_title, norm_action, false, false
	)
	if not elite_article.is_empty():
		week_elite_news.append(elite_article)
	if not worker_article.is_empty():
		week_worker_news.append(worker_article)

	var feedback_text: String = String(
		outcome_cfg.get("slip", outcome_cfg.get("feedback", outcome_cfg.get("slip_text", "")))
	)
	if feedback_text.is_empty():
		feedback_text = _build_default_feedback(norm_action, bonus, fine, bribe)

	var is_good: bool = false
	if outcome_cfg.has("ok"):
		is_good = bool(outcome_cfg.get("ok", false))
	else:
		is_good = (fine == 0 and (was_correct_official or bonus > 0 or norm_action == ACTION_RESERVE))

	archive_updated.emit()
	stats_changed.emit()

	return {
		"ok": true,
		"case_id": case_id,
		"code": case_code,
		"title": case_title,
		"action": norm_action,
		"bonus": bonus,
		"fine": fine,
		"bribe": bribe,
		"net_money": net_money,
		"integrity_delta": integrity_delta,
		"hegemony_delta": hegemony_delta,
		"consciousness_delta": consciousness_delta,
		"was_correct_official": was_correct_official,
		"ticker": ticker_text,
		"elite_article": elite_article,
		"worker_article": worker_article,
		"slip": feedback_text,
		"feedback": feedback_text,
		"is_good": is_good
	}


func reclassify_case(case_id: String, new_action: String) -> Dictionary:
	var norm_new: String = normalize_action(new_action)
	var target_index: int = -1
	for i in range(validated_cases.size()):
		var item: Dictionary = validated_cases[i]
		if String(item.get("case_id", "")) == case_id or String(item.get("code", "")) == case_id:
			target_index = i
			break

	if target_index == -1:
		return {"ok": false, "error": "Expediente no encontrado en el registro del Archivo."}

	var entry: Dictionary = validated_cases[target_index]
	var old_action: String = String(entry.get("action", ACTION_RESERVE))
	var case_title: String = String(entry.get("title", "Expediente"))
	var case_code: String = String(entry.get("code", case_id))
	var case_data: Dictionary = entry.get("case_data", {})

	if old_action == norm_new:
		return {"ok": false, "error": "El expediente ya tiene asignado ese destino."}

	var is_resolving_reserve: bool = (old_action == ACTION_RESERVE)
	var already_retro: bool = bool(entry.get("retro_changed", false))
	var can_retro: bool = bool(entry.get("can_retro_declassify", true))

	if not is_resolving_reserve:
		if already_retro:
			return {"ok": false, "error": "Este expediente ya fue rectificado retroactivamente y quedó bloqueado por Auditoría."}
		if not can_retro:
			return {"ok": false, "error": "Este expediente posee sello definitivo y no admite desclasificación."}

	var bonus: int = 0
	var fine: int = 0
	var integrity_delta: int = 0
	var hegemony_delta: int = 0
	var consciousness_delta: int = 0
	var ticker_text: String = ""
	var elite_article: Dictionary = {}
	var worker_article: Dictionary = {}
	var status_label: String = _action_label_es(norm_new)
	var mode: String = "resolve_reserve" if is_resolving_reserve else "retro_declassify"

	var raw_override: Variant = case_data.get("retro_override", null)
	var has_retro_override: bool = (typeof(raw_override) == TYPE_DICTIONARY and not (raw_override as Dictionary).is_empty())
	var use_retro_override: bool = false
	if has_retro_override:
		var ov_target: String = String((raw_override as Dictionary).get("target_action", ACTION_EXHIBIT))
		use_retro_override = (normalize_action(ov_target) == norm_new)

	if is_resolving_reserve and not use_retro_override:
		# Resolving an "En Duda" case later: apply standard outcome (without bribe re-farming)
		var cfg: Dictionary = _resolve_outcome_config(case_data, norm_new)
		bonus = int(cfg.get("bonus", 0))
		fine = absi(int(cfg.get("fine", 0)))
		if cfg.has("money"):
			var cfg_money: int = int(cfg.get("money", 0))
			if cfg_money > 0 and not cfg.has("bonus"):
				bonus += cfg_money
			elif cfg_money < 0 and not cfg.has("fine"):
				fine += absi(cfg_money)
		integrity_delta = int(cfg.get("integrity_delta", cfg.get("integrity", 0)))
		hegemony_delta = int(cfg.get("hegemony_delta", cfg.get("hegemony", 0)))
		consciousness_delta = int(cfg.get("consciousness_delta", cfg.get("consciousness", 0)))

		ticker_text = String(cfg.get("ticker", ""))
		if ticker_text.is_empty():
			ticker_text = "RESERVA RESUELTA · %s (%s) pasa de En Duda a %s." % [
				case_code, case_title, _action_label_es(norm_new)
			]

		elite_article = _extract_news_article(cfg, "elite_news", "elite", case_id, case_title, norm_new, true, false)
		worker_article = _extract_news_article(cfg, "worker_news", "worker", case_id, case_title, norm_new, false, false)

		entry["action"] = norm_new
		entry["status_label"] = status_label
		entry["resolved_from_reserve"] = true
	else:
		# Retroactive declassification / retraction (or Narrative retro_override from Reserve -> Exhibit)
		var retro_map: Variant = case_data.get("retro_outcomes", null)
		var retro_cfg: Dictionary = {}
		if typeof(retro_map) == TYPE_DICTIONARY and (retro_map as Dictionary).has(norm_new):
			var raw_retro: Variant = (retro_map as Dictionary).get(norm_new)
			if typeof(raw_retro) == TYPE_DICTIONARY:
				retro_cfg = raw_retro

		if use_retro_override:
			var ov: Dictionary = raw_override as Dictionary
			status_label = String(ov.get("new_status_label", status_label))
			bonus = int(ov.get("bonus", 0))
			fine = absi(int(ov.get("fine", 0)))
			integrity_delta = int(ov.get("integrity_delta", ov.get("integrity", 1)))
			hegemony_delta = int(ov.get("hegemony_delta", ov.get("hegemony", -2)))
			consciousness_delta = int(ov.get("consciousness_delta", ov.get("consciousness", 3)))
			ticker_text = String(ov.get("ticker", ""))

			var raw_elite_ov: Variant = ov.get("elite_article", ov.get("elite_news", null))
			var raw_worker_ov: Variant = ov.get("worker_article", ov.get("worker_news", null))
			elite_article = _wrap_retro_article(
				raw_elite_ov, case_id, "Réplica oficial · %s" % case_code, true
			)
			worker_article = _wrap_retro_article(
				raw_worker_ov, case_id, status_label, false
			)
			mode = "retro_declassify"
		elif not retro_cfg.is_empty():
			bonus = int(retro_cfg.get("bonus", 0))
			fine = absi(int(retro_cfg.get("fine", 8)))
			integrity_delta = int(retro_cfg.get("integrity_delta", retro_cfg.get("integrity", 1)))
			hegemony_delta = int(retro_cfg.get("hegemony_delta", retro_cfg.get("hegemony", -2)))
			consciousness_delta = int(retro_cfg.get("consciousness_delta", retro_cfg.get("consciousness", 3)))
			ticker_text = String(retro_cfg.get("ticker", ""))
			elite_article = _extract_news_article(retro_cfg, "elite_news", "elite", case_id, case_title, norm_new, true, true)
			worker_article = _extract_news_article(retro_cfg, "worker_news", "worker", case_id, case_title, norm_new, false, true)
		else:
			if old_action == ACTION_DESTROY and norm_new == ACTION_EXHIBIT:
				fine = 10
				integrity_delta = 2
				hegemony_delta = -2
				consciousness_delta = 3
				ticker_text = "¡ÚLTIMO MOMENTO · FILTRACIÓN EN SUBSUELO B! Copia de %s (%s) dada por destruida reaparece desclasificada." % [
					case_code, case_title
				]
				elite_article = _make_news_dict(
					case_id,
					"Auditoría investiga «error administrativo» en el Archivo Único",
					"El Directorio de Zonas Claras desestimó la circulación no autorizada del expediente %s (%s) y anunció sanciones internas por indisciplina documental." % [case_code, case_title],
					"ESCÁNDALO RETROACTIVO",
					true
				)
				worker_article = _make_news_dict(
					case_id,
					"¡Apareció el expediente que juraban quemado!: %s" % case_title,
					"Volantes impresos en los Módulos Periféricos reproducen la desclasificación tardía de %s. «Alguien en el subsuelo guardó la copia antes de la incineradora», celebran las asambleas." % case_code,
					"DESCLASIFICADO",
					true
				)
			elif old_action == ACTION_EXHIBIT and norm_new == ACTION_DESTROY:
				fine = 6
				integrity_delta = 1
				hegemony_delta = -1
				consciousness_delta = 2
				ticker_text = "¡RECTIFICACIÓN DE URGENCIA! Retiran de vitrina oficial el expediente %s (%s) tras denuncia de anomalía." % [
					case_code, case_title
				]
				elite_article = _make_news_dict(
					case_id,
					"Reordenamiento museográfico: retiran temporalmente %s" % case_code,
					"Curadores del Consorcio justificaron el retiro de %s (%s) como «mantenimiento preventivo de soporte físico», evitando referirse a las irregularidades señaladas." % [case_code, case_title],
					"FE DE ERRATAS",
					true
				)
				worker_article = _make_news_dict(
					case_id,
					"Cae otra falsificación oficial: bajan de la vitrina a %s" % case_title,
					"Tras la retractación interna del expediente %s, obreros del sector comentan el bochorno del Directorio: «Nos quisieron vender humo sellado y tuvieron que bajarlo»." % case_code,
					"RETRACCIÓN",
					true
				)
			else:
				fine = 5
				integrity_delta = 1
				hegemony_delta = -1
				consciousness_delta = 1
				ticker_text = "AUDITORÍA INTERNA · Expediente %s (%s) retirado preventivamente a Reserva Secreta." % [
					case_code, case_title
				]
				elite_article = _make_news_dict(
					case_id,
					"Expediente %s pasa a revisión técnica reservada" % case_code,
					"La Dirección de Memoria dispuso la custodia cautelar de %s (%s) hasta completar nuevas pericias." % [case_code, case_title],
					"REVISIÓN",
					true
				)
				worker_article = _make_news_dict(
					case_id,
					"Congelan el expediente %s bajo sospecha" % case_code,
					"Algo no cerró con %s (%s): el Archivo Único lo mandó de golpe a Reserva Secreta." % [case_code, case_title],
					"EN DUDA",
					true
				)

		entry["action"] = norm_new
		entry["status_label"] = status_label
		if is_resolving_reserve:
			entry["resolved_from_reserve"] = true
		entry["retro_changed"] = true
		entry["can_retro_declassify"] = false

	validated_cases[target_index] = entry

	week_bonuses += bonus
	week_fines += fine
	var net_money: int = bonus - fine
	if net_money != 0:
		credits += net_money
		money_changed.emit(credits)

	integrity += integrity_delta
	hegemony += hegemony_delta
	consciousness += consciousness_delta

	if not ticker_text.is_empty():
		add_ticker_message(ticker_text)
	if not elite_article.is_empty():
		week_elite_news.append(elite_article)
	if not worker_article.is_empty():
		week_worker_news.append(worker_article)

	archive_updated.emit()
	stats_changed.emit()

	return {
		"ok": true,
		"mode": mode,
		"case_id": case_id,
		"code": case_code,
		"title": case_title,
		"old_action": old_action,
		"new_action": norm_new,
		"status_label": status_label,
		"bonus": bonus,
		"fine": fine,
		"net_money": net_money,
		"integrity_delta": integrity_delta,
		"hegemony_delta": hegemony_delta,
		"consciousness_delta": consciousness_delta,
		"ticker": ticker_text,
		"elite_article": elite_article,
		"worker_article": worker_article
	}


func pay_weekly_salary() -> int:
	if salary_paid_this_week:
		return 0
	salary_paid_this_week = true
	credits += base_weekly_salary
	money_changed.emit(credits)
	stats_changed.emit()
	return base_weekly_salary


func apply_weekly_expenses(
	pay_rent: bool,
	pay_food: bool,
	pay_heat: bool,
	pay_meds: bool,
	pay_luxury: bool
) -> Dictionary:
	var salary_credited: int = pay_weekly_salary()

	var total_cost: int = 0
	if pay_rent:
		total_cost += COST_RENT
	if pay_food:
		total_cost += COST_FOOD
	if pay_heat:
		total_cost += COST_HEAT
	if pay_meds:
		total_cost += COST_MEDS
	if pay_luxury:
		total_cost += COST_LUXURY

	credits -= total_cost
	money_changed.emit(credits)

	var family_report: Array[Dictionary] = []
	var critical_members: Array[String] = []

	for i in range(family.size()):
		var member: Dictionary = family[i]
		var member_id: String = String(member.get("id", "")).to_lower()
		var member_name: String = String(member.get("name", "Familiar"))
		var old_health: int = int(member.get("health", 2))
		var delta: int = 0
		var new_status: String = ""

		if member_id == "elena" or member_name == "Elena":
			if not pay_food:
				delta -= 1
			if not pay_rent:
				delta -= 1
			if pay_food and pay_rent and old_health < 2:
				delta += 1
			if pay_luxury:
				delta += 1
		elif member_id == "tomas" or member_name == "Tomás":
			if pay_meds:
				delta += 1
			else:
				delta -= 1
			if not pay_heat:
				delta -= 1
			if not pay_food:
				delta -= 1
			if pay_luxury and pay_meds and pay_heat:
				delta += 1
		elif member_id == "marta" or member_name == "Doña Marta":
			if not pay_heat:
				delta -= 1
			if not pay_food:
				delta -= 1
			if pay_heat and pay_food and old_health < 2:
				delta += 1
			if pay_meds or pay_luxury:
				delta += 1
		else:
			if not pay_food:
				delta -= 1
			if pay_food and pay_heat:
				delta += 1

		var new_health: int = clampi(old_health + delta, 0, 3)
		new_status = _describe_family_status(member_id, member_name, new_health, pay_rent, pay_food, pay_heat, pay_meds, pay_luxury)

		member["health"] = new_health
		member["status"] = new_status
		family[i] = member

		if new_health == 0:
			critical_members.append(member_name)

		family_report.append({
			"id": member_id,
			"name": member_name,
			"old_health": old_health,
			"new_health": new_health,
			"label": get_health_label(new_health),
			"status": new_status
		})

	if not pay_rent:
		add_ticker_message("AVISO HABITACIONAL · Mora registrada en Módulo Periférico 9B. Orden de desalojo en trámite.")

	stats_changed.emit()

	return {
		"week": week,
		"salary_credited": salary_credited,
		"total_cost": total_cost,
		"credits_after": credits,
		"in_debt": credits < 0,
		"eviction_risk": not pay_rent,
		"paid": {
			"rent": pay_rent,
			"food": pay_food,
			"heat": pay_heat,
			"meds": pay_meds,
			"luxury": pay_luxury
		},
		"family_report": family_report,
		"critical_members": critical_members
	}


func advance_week() -> void:
	week += 1
	week_bonuses = 0
	week_fines = 0
	week_bribes = 0
	salary_paid_this_week = false
	week_elite_news.clear()
	week_worker_news.clear()
	stats_changed.emit()


func get_ending_summary() -> Dictionary:
	var title: String = "El Engranaje Gris"
	var body: String = "Sobreviviste las dos semanas en el Subsuelo B entre sellos húmedos y deudas medidas al centavo."

	if total_bribes >= 20 and hegemony >= consciousness:
		title = "Cómplice de las Zonas Claras"
		body = "Tus sobres por debajo de la mesa mantuvieron la mesa caliente, pero la memoria oficial quedó tallada a medida de los viejos dueños del mundo."
	elif consciousness >= hegemony + 3 and integrity >= 2:
		title = "Archivista Subterráneo"
		body = "Entre filtraciones, reservas estratégicas y verdades incómodas, los Módulos Periféricos empezaron a leer entre líneas la historia que intentaron enterrar."
	elif credits < 0:
		title = "Deudor del Consorcio"
		body = "El sueldo fijo no alcanzó y el sistema te empuja hacia la deuda perpetua. La semana que viene la presión será todavía mayor."
	elif integrity >= 3:
		title = "Oficio Sin Coimas"
		body = "Rechazaste los sobornos y sostuviste el criterio del Manual aun cuando el bolsillo apretaba. Nadie te aplaude, pero podés mirar a Elena a los ojos."

	return {
		"title": title,
		"body": body,
		"week": week,
		"credits": credits,
		"integrity": integrity,
		"hegemony": hegemony,
		"consciousness": consciousness,
		"total_bribes": total_bribes,
		"validated_count": validated_cases.size()
	}


func save_game() -> bool:
	var deck_used: Dictionary = {}
	var deck: Node = get_node_or_null("/root/CaseDeck")
	if deck != null and "used_case_ids" in deck:
		deck_used = (deck.get("used_case_ids") as Dictionary).duplicate(true)

	var payload: Dictionary = {
		"version": "0.2.0-alpha",
		"week": week,
		"max_weeks": max_weeks,
		"credits": credits,
		"base_weekly_salary": base_weekly_salary,
		"week_bonuses": week_bonuses,
		"week_fines": week_fines,
		"week_bribes": week_bribes,
		"total_bribes": total_bribes,
		"salary_paid_this_week": salary_paid_this_week,
		"integrity": integrity,
		"hegemony": hegemony,
		"consciousness": consciousness,
		"family": family,
		"seen_figures": seen_figures,
		"validated_cases": validated_cases,
		"auto_clues": auto_clues,
		"player_notes": player_notes,
		"ticker_history": ticker_history,
		"week_elite_news": week_elite_news,
		"week_worker_news": week_worker_news,
		"used_case_ids": deck_used
	}

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("GameState: Could not open '%s' for writing (err %d)." % [SAVE_PATH, FileAccess.get_open_error()])
		return false

	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("GameState: Could not open '%s' for reading (err %d)." % [SAVE_PATH, FileAccess.get_open_error()])
		return false

	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GameState: Save file '%s' is corrupted or not a JSON object." % SAVE_PATH)
		return false

	var data: Dictionary = parsed as Dictionary

	week = int(data.get("week", 1))
	max_weeks = maxi(2, int(data.get("max_weeks", 2)))
	credits = int(data.get("credits", 30))
	base_weekly_salary = int(data.get("base_weekly_salary", 40))
	week_bonuses = int(data.get("week_bonuses", 0))
	week_fines = int(data.get("week_fines", 0))
	week_bribes = int(data.get("week_bribes", 0))
	total_bribes = int(data.get("total_bribes", 0))
	salary_paid_this_week = bool(data.get("salary_paid_this_week", false))

	integrity = int(data.get("integrity", 0))
	hegemony = int(data.get("hegemony", 0))
	consciousness = int(data.get("consciousness", 0))

	family = _to_dict_array(data.get("family", []))
	if family.is_empty():
		family = _create_default_family()

	seen_figures = {}
	var raw_seen: Variant = data.get("seen_figures", {})
	if typeof(raw_seen) == TYPE_DICTIONARY:
		for k in (raw_seen as Dictionary).keys():
			seen_figures[String(k)] = bool((raw_seen as Dictionary)[k])

	validated_cases = _to_dict_array(data.get("validated_cases", []))
	auto_clues = _to_dict_array(data.get("auto_clues", []))
	player_notes = String(data.get("player_notes", ""))
	ticker_history = _to_string_array(data.get("ticker_history", []))
	week_elite_news = _to_dict_array(data.get("week_elite_news", []))
	week_worker_news = _to_dict_array(data.get("week_worker_news", []))

	var deck: Node = get_node_or_null("/root/CaseDeck")
	if deck != null and "used_case_ids" in deck:
		var restored_used: Dictionary = {}
		for vc in validated_cases:
			var cid: String = String(vc.get("case_id", ""))
			if not cid.is_empty():
				restored_used[cid] = true
		deck.set("used_case_ids", restored_used)

	money_changed.emit(credits)
	notebook_updated.emit()
	archive_updated.emit()
	stats_changed.emit()
	if not ticker_history.is_empty():
		ticker_updated.emit(ticker_history[ticker_history.size() - 1])

	return true


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


# --- Internal Helpers ---

func _resolve_outcome_config(case_data: Dictionary, norm_action: String) -> Dictionary:
	var outcomes_raw: Variant = case_data.get("outcomes", null)
	if typeof(outcomes_raw) == TYPE_DICTIONARY:
		var outcomes_dict: Dictionary = outcomes_raw as Dictionary
		if outcomes_dict.has(norm_action) and typeof(outcomes_dict[norm_action]) == TYPE_DICTIONARY:
			return outcomes_dict[norm_action] as Dictionary
	return {}


func _extract_case_figures(case_data: Dictionary) -> Array[String]:
	var found: Dictionary = {}
	var result: Array[String] = []

	for field_name in ["introduces_figures", "linked_figures", "figures", "requires_figures"]:
		var arr_raw: Variant = case_data.get(field_name, [])
		if typeof(arr_raw) == TYPE_ARRAY:
			for item in (arr_raw as Array):
				var fid: String = String(item).strip_edges()
				if not fid.is_empty() and not found.has(fid):
					found[fid] = true
					result.append(fid)

	var single_fig: String = String(case_data.get("figure_id", "")).strip_edges()
	if not single_fig.is_empty() and not found.has(single_fig):
		result.append(single_fig)

	return result


func _extract_news_article(
	cfg: Dictionary,
	direct_key: String,
	semanario_key: String,
	case_id: String,
	case_title: String,
	norm_action: String,
	is_elite: bool,
	is_retro: bool
) -> Dictionary:
	var raw: Variant = cfg.get(direct_key, null)
	if raw == null:
		raw = cfg.get("semanario_%s" % semanario_key, null)
	if raw == null:
		var sem: Variant = cfg.get("semanario", null)
		if typeof(sem) == TYPE_DICTIONARY:
			raw = (sem as Dictionary).get(semanario_key, null)

	if typeof(raw) == TYPE_DICTIONARY:
		var d: Dictionary = raw as Dictionary
		var art_title: String = String(d.get("title", d.get("headline", case_title)))
		return _make_news_dict(
			case_id,
			art_title,
			String(d.get("body", d.get("text", ""))),
			String(d.get("tag", "ZONAS CLARAS" if is_elite else "MÓDULOS PERIFÉRICOS")),
			is_retro
		)
	elif typeof(raw) == TYPE_STRING and not String(raw).strip_edges().is_empty():
		return _make_news_dict(
			case_id,
			case_title,
			String(raw).strip_edges(),
			"ZONAS CLARAS" if is_elite else "MÓDULOS PERIFÉRICOS",
			is_retro
		)

	# Sensible fallback article so the double-voice Semanario is never blank
	if is_elite:
		return _make_news_dict(
			case_id,
			"Archivo Único certifica resolución sobre %s" % case_title,
			"El expediente fue clasificado bajo destino «%s» conforme a los protocolos de estabilidad de la Mancomunidad." % _action_label_es(norm_action),
			"ZONAS CLARAS",
			is_retro
		)
	else:
		return _make_news_dict(
			case_id,
			"Rumores de pasillo sobre %s" % case_title,
			"En los comedores periféricos circula que el Subsuelo B selló el legajo como «%s». Nadie sabe cuánto de la historia oficial sobrevivió intacto." % _action_label_es(norm_action),
			"MÓDULOS PERIFÉRICOS",
			is_retro
		)


func _wrap_retro_article(raw: Variant, case_id: String, fallback_title: String, is_elite: bool) -> Dictionary:
	var default_tag: String = "ESCÁNDALO RETROACTIVO" if is_elite else "DESCLASIFICADO"
	if typeof(raw) == TYPE_DICTIONARY:
		var d: Dictionary = raw as Dictionary
		var t: String = String(d.get("title", d.get("headline", fallback_title)))
		var b: String = String(d.get("body", d.get("text", "")))
		return _make_news_dict(case_id, t, b, String(d.get("tag", default_tag)), true)
	elif typeof(raw) == TYPE_STRING:
		var body_str: String = String(raw).strip_edges()
		if not body_str.is_empty():
			return _make_news_dict(case_id, fallback_title, body_str, default_tag, true)
	return {}


func _make_news_dict(case_id: String, title_text: String, body_text: String, tag_text: String, is_retro: bool) -> Dictionary:
	return {
		"case_id": case_id,
		"title": title_text,
		"headline": title_text,
		"body": body_text,
		"tag": tag_text,
		"is_retro": is_retro
	}


func _build_default_ticker(case_code: String, case_title: String, norm_action: String) -> String:
	match norm_action:
		ACTION_EXHIBIT:
			return "ARCHIVO ÚNICO · Expediente %s (%s) aprobado para exhibición planetaria." % [case_code, case_title]
		ACTION_DESTROY:
			return "ARCHIVO ÚNICO · Expediente %s (%s) remitido a cámara de destrucción." % [case_code, case_title]
		_:
			return "ARCHIVO ÚNICO · Expediente %s (%s) derivado a Reserva Secreta (En Duda)." % [case_code, case_title]


func _build_default_feedback(norm_action: String, bonus: int, fine: int, bribe: int) -> String:
	var parts: Array[String] = ["Sello registrado: %s." % _action_label_es(norm_action)]
	if bonus > 0:
		parts.append("+%d cr (bonificación)" % bonus)
	if bribe > 0:
		parts.append("+%d cr (sobre reservado)" % bribe)
	if fine > 0:
		parts.append("-%d cr (sanción administrativa)" % fine)
	return " ".join(parts)


func _action_label_es(norm_action: String) -> String:
	match norm_action:
		ACTION_EXHIBIT:
			return "EXHIBIR"
		ACTION_DESTROY:
			return "DESTRUIR"
		_:
			return "RESERVA SECRETA"


func _describe_family_status(
	member_id: String,
	member_name: String,
	health: int,
	pay_rent: bool,
	pay_food: bool,
	pay_heat: bool,
	pay_meds: bool,
	pay_luxury: bool
) -> String:
	var lbl: String = get_health_label(health)
	if member_id == "tomas" or member_name == "Tomás":
		if health <= 0:
			return "%s — Crisis respiratoria severa; urge broncodilatador" % lbl
		elif not pay_meds:
			return "%s — Tos nocturna fuerte por falta de inhalador" % lbl
		elif not pay_heat:
			return "%s — Respira mejor con medicina, pero el frío del módulo lo castiga" % lbl
		elif health >= 3:
			return "%s — Duerme tranquilo; la bronquitis cedió esta semana" % lbl
		else:
			return "%s — Inhalador al día; resiste el smog de los ductos" % lbl
	elif member_id == "marta" or member_name == "Doña Marta":
		if health <= 0:
			return "%s — Postrada por el frío y falta de alimento" % lbl
		elif not pay_heat:
			return "%s — Dolores articulares intensos sin calefacción" % lbl
		elif not pay_food:
			return "%s — Débil por ración insuficiente" % lbl
		elif health >= 3:
			return "%s — De buen ánimo; tomó té caliente con Elena" % lbl
		else:
			return "%s — Abrigada y estable en el módulo" % lbl
	else:
		if health <= 0:
			return "%s — Agotamiento extremo tras los turnos dobles" % lbl
		elif not pay_rent:
			return "%s — Angustiada por la intimación de desalojo" % lbl
		elif not pay_food:
			return "%s — Saltea comidas para que alcance para Tomás" % lbl
		elif pay_luxury and health >= 3:
			return "%s — Aliviada; compartieron un café real al volver del turno" % lbl
		else:
			return "%s — Sostiene el hogar entre turnos en lavandería" % lbl


func _to_dict_array(raw: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if typeof(raw) == TYPE_ARRAY:
		for item in (raw as Array):
			if typeof(item) == TYPE_DICTIONARY:
				result.append((item as Dictionary).duplicate(true))
	return result


func _to_string_array(raw: Variant) -> Array[String]:
	var result: Array[String] = []
	if typeof(raw) == TYPE_ARRAY:
		for item in (raw as Array):
			result.append(String(item))
	return result
