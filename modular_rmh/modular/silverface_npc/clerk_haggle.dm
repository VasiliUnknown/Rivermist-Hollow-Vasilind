/mob/living/simple_animal/silverface_merchant/proc/get_haggle_mod_pct(mob/user)
	if(!user)
		return 0
	var/key = REF(user)
	var/list/rec = customer_haggle[key]
	if(!islist(rec))
		return 0
	if(world.time >= rec["expires"])
		rec["mod_pct"] = 0
		if(world.time >= rec["cooldown"])
			customer_haggle -= key
		return 0
	return rec["mod_pct"] || 0

/mob/living/simple_animal/silverface_merchant/proc/get_gift_bonus(mob/user)
	if(!user)
		return 0
	var/key = REF(user)
	var/list/rec = customer_gift_bonus[key]
	if(!islist(rec))
		return 0
	if(world.time >= rec["expires"])
		customer_gift_bonus -= key
		return 0
	return rec["bonus"] || 0

/mob/living/simple_animal/silverface_merchant/proc/get_gift_seconds_left(mob/user)
	if(!user)
		return 0
	var/list/rec = customer_gift_bonus[REF(user)]
	if(!islist(rec) || world.time >= rec["expires"])
		return 0
	return max(0, round((rec["expires"] - world.time) / (1 SECONDS)))

/mob/living/simple_animal/silverface_merchant/proc/get_haggle_seconds_left(mob/user)
	if(!user)
		return 0
	var/list/rec = customer_haggle[REF(user)]
	if(!islist(rec) || !rec["mod_pct"] || world.time >= rec["expires"])
		return 0
	return max(0, round((rec["expires"] - world.time) / (1 SECONDS)))

/mob/living/simple_animal/silverface_merchant/proc/apply_haggle_price(base_price, mod_pct = 0)
	if(!isnum(base_price) || base_price <= 0)
		return 0
	if(!mod_pct)
		return base_price
	return max(1, round(base_price * (100 + mod_pct) / 100))

/// Computes racial, gender, noble trait, and mathematics skill modifiers for charisma haggling.
/// Returns list("blocked" = TRUE/FALSE, "bonus" = int).
/mob/living/simple_animal/silverface_merchant/proc/get_haggle_compatibility(mob/living/carbon/human/customer, style = "charm")
	var/bonus = 0
	var/blocked = FALSE
	var/datum/species/cust_species = customer?.dna?.species
	if(cust_species)
		for(var/refused_path in refused_species)
			if(istype(cust_species, refused_path))
				blocked = TRUE
				break
		if(!blocked)
			for(var/fav_path in favored_species)
				if(istype(cust_species, fav_path))
					bonus += 3
					break
			for(var/dis_path in disliked_species)
				if(istype(cust_species, dis_path))
					bonus -= 4
					break
			if(clerk_species_path && istype(cust_species, clerk_species_path))
				bonus += 2

	if(!blocked)
		// Opposite gender eases "charm" approach slightly; noble poise helps charm as well
		if(style == "charm")
			if(customer.gender && gender && customer.gender != gender && (customer.gender == MALE || customer.gender == FEMALE))
				bonus += 2
			if(HAS_TRAIT(customer, TRAIT_NOBLE))
				bonus += (personality && personality.dislikes_nobles) ? -2 : 2
			bonus += get_gift_bonus(customer)
		// Mathematics skill sharpens "hard_bargain" (+1 per 25 points, up to +4)
		else if(style == "hard_bargain")
			var/math_skill = GET_MOB_SKILL_VALUE_OLD(customer, /datum/attribute/skill/labor/mathematics) || 0
			bonus += min(4, floor(math_skill / 25))

	return list("blocked" = blocked, "bonus" = bonus)

/// Exact integer percentage chance (0..100) for an opposed d10 haggle check.
/mob/living/simple_animal/silverface_merchant/proc/estimate_haggle_chance(mob/living/carbon/human/customer, style = "charm")
	if(!istype(customer))
		return 0
	var/list/compat = get_haggle_compatibility(customer, style)
	if(compat["blocked"] && style != "apologize")
		return 0
	var/player_cha = GET_MOB_ATTRIBUTE_VALUE(customer, STAT_CHARISMA)
	var/style_offset = (style == "hard_bargain") ? -2 : 0
	var/p_base = player_cha + (compat["bonus"] || 0) + style_offset
	var/wins = 0
	for(var/p_roll in 1 to 10)
		for(var/c_roll in 1 to 10)
			var/target = (style == "apologize") ? (clerk_charisma + max(1, c_roll - 2)) : (clerk_charisma + c_roll)
			if(p_base + p_roll >= target)
				wins++
	return wins

/// Runs an opposed Charisma check against the clerk's bargaining skill.
/// Styles: "charm" (safe: -10%/-15% vs +10%), "hard_bargain" (risky: -20% vs +25%), "apologize" (clear penalty -> 0%).
/mob/living/simple_animal/silverface_merchant/proc/attempt_charisma_haggle(mob/living/carbon/human/customer, style = "charm", forced_player_roll = null, forced_clerk_roll = null)
	if(!istype(customer))
		return list("ok" = FALSE, "error" = "invalid")
	if(trade_in_progress() || !attend_counter(customer))
		return list("ok" = FALSE, "error" = "busy")
	var/key = REF(customer)
	var/list/rec = customer_haggle[key]
	if(islist(rec) && world.time < rec["cooldown"])
		set_reaction(customer, "haggle_cooldown", speak_in_world = TRUE)
		return list("ok" = FALSE, "error" = "cooldown", "mod_pct" = get_haggle_mod_pct(customer))

	var/list/compat = get_haggle_compatibility(customer, style)
	if(compat["blocked"] && style != "apologize")
		set_reaction(customer, "haggle_refused", speak_in_world = TRUE)
		customer_haggle[key] = list(
			"mod_pct" = get_haggle_mod_pct(customer),
			"expires" = world.time + SILVERFACE_HAGGLE_DURATION,
			"cooldown" = world.time + SILVERFACE_HAGGLE_COOLDOWN,
		)
		return list("ok" = FALSE, "error" = "refused", "mod_pct" = get_haggle_mod_pct(customer))

	var/cur_mod = get_haggle_mod_pct(customer)
	var/player_cha = GET_MOB_ATTRIBUTE_VALUE(customer, STAT_CHARISMA)
	var/p_roll = isnum(forced_player_roll) ? forced_player_roll : rand(1, 10)
	var/c_roll = isnum(forced_clerk_roll) ? forced_clerk_roll : rand(1, 10)
	var/player_total = player_cha + p_roll + (compat["bonus"] || 0)
	var/clerk_total = clerk_charisma + c_roll

	var/new_mod = cur_mod
	var/outcome = "fail"

	if(style == "apologize")
		if(player_total >= (clerk_charisma + max(1, c_roll - 2)))
			new_mod = 0
			outcome = "apology_win"
			set_reaction(customer, "haggle_apology_win", speak_in_world = TRUE)
		else
			outcome = "apology_fail"
			set_reaction(customer, "haggle_apology_fail", speak_in_world = TRUE)
	else if(style == "hard_bargain")
		player_total -= 2
		if(player_total >= clerk_total)
			new_mod = -20
			outcome = "crit"
			set_reaction(customer, "haggle_crit", speak_in_world = TRUE)
		else
			new_mod = min(25, max(15, cur_mod + 15))
			outcome = "fail"
			set_reaction(customer, "haggle_fail", speak_in_world = TRUE)
	else
		// "charm"
		customer_gift_bonus -= key
		var/diff = player_total - clerk_total
		if(diff >= 6)
			new_mod = -15
			outcome = "crit"
			set_reaction(customer, "haggle_crit", speak_in_world = TRUE)
		else if(diff >= 0)
			new_mod = -10
			outcome = "win"
			set_reaction(customer, "haggle_win", speak_in_world = TRUE)
		else
			new_mod = min(25, max(10, cur_mod + 10))
			outcome = "fail"
			set_reaction(customer, "haggle_fail", speak_in_world = TRUE)

	customer_haggle[key] = list(
		"mod_pct" = new_mod,
		"expires" = world.time + SILVERFACE_HAGGLE_DURATION,
		"cooldown" = world.time + SILVERFACE_HAGGLE_COOLDOWN,
	)
	SStgui.update_uis(src)
	return list(
		"ok" = TRUE,
		"outcome" = outcome,
		"mod_pct" = new_mod,
		"player_total" = player_total,
		"clerk_total" = clerk_total,
	)

/mob/living/simple_animal/silverface_merchant/proc/check_radial_menu(mob/customer)
	if(!ishuman(customer) || IS_DEAD_OR_INCAP(customer) || z != customer.z)
		return FALSE
	var/max_range = is_proprietor(customer) ? 4 : 2
	return get_dist(src, customer) <= max_range

/// Opens a faction-trader style radial menu (Trade / Haggle / Settings for authorized roles).
/mob/living/simple_animal/silverface_merchant/proc/open_radial_menu(mob/living/carbon/human/customer)
	if(!istype(customer) || !check_radial_menu(customer))
		return FALSE
	if(customer.real_name in GLOB.outlawed_players)
		set_reaction(customer, "outlaw", speak_in_world = TRUE)
		return FALSE
	var/proprietor = is_proprietor(customer)
	var/on_duty = duty_state == SILVERFACE_DUTY_COUNTER && !trade_in_progress()
	if(on_duty && !proprietor && !attend_counter(customer))
		return FALSE
	if(!proprietor && trade_in_progress())
		set_reaction(customer, "order_busy", speak_in_world = TRUE)
		return FALSE
	if(!on_duty && !proprietor)
		set_reaction(customer, (duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : "off_duty", speak_in_world = TRUE)
		return FALSE

	face_atom(customer)
	var/lang = get_preferred_ui_language(customer)
	var/opt_trade = (lang == "ru") ? "Торговля" : "Trade"
	var/opt_sell = (lang == "ru") ? "Выкуп" : "Sell"
	var/opt_haggle = (lang == "ru") ? "Торг (Харизма)" : "Haggle (Charisma)"
	var/opt_manage = (lang == "ru") ? "Настройки" : "Settings"

	var/list/options = list()
	if(on_duty)
		options[opt_trade] = radial_icons_cache["trade"]
		options[opt_sell] = radial_icons_cache["sell"]
		options[opt_haggle] = radial_icons_cache["haggle"]
	if(proprietor)
		options[opt_manage] = radial_icons_cache["manage"]
	if(!length(options))
		return FALSE

	var/choice = show_radial_menu(customer, src, options, custom_check = CALLBACK(src, PROC_REF(check_radial_menu), customer), require_near = FALSE, radial_slice_icon = "radial_thaum")
	if(!choice || !check_radial_menu(customer))
		return FALSE

	if(choice != opt_manage && (trade_in_progress() || !attend_counter(customer)))
		return FALSE
	if(choice == opt_trade)
		customer_open_tab[REF(customer)] = "counter"
		return open_clerk_service(customer)
	if(choice == opt_sell)
		INVOKE_ASYNC(src, PROC_REF(start_buyback_order), customer)
		return TRUE
	if(choice == opt_manage)
		customer_open_tab[REF(customer)] = "manage"
		return open_clerk_service(customer)
	if(choice == opt_haggle)
		return open_haggle_radial(customer)
	return FALSE

/mob/living/simple_animal/silverface_merchant/proc/open_haggle_radial(mob/living/carbon/human/customer)
	if(!istype(customer) || !check_radial_menu(customer))
		return FALSE
	var/lang = get_preferred_ui_language(customer)
	var/cur_mod = get_haggle_mod_pct(customer)

	var/charm_pct = estimate_haggle_chance(customer, "charm")
	var/hard_pct = estimate_haggle_chance(customer, "hard_bargain")
	var/apology_pct = estimate_haggle_chance(customer, "apologize")

	var/opt_charm = (lang == "ru") ? "Лесть (~[charm_pct]%)" : "Charm (~[charm_pct]%)"
	var/opt_hard = (lang == "ru") ? "Жёсткий торг (~[hard_pct]%)" : "Hard Bargain (~[hard_pct]%)"
	var/opt_apology = (lang == "ru") ? "Извиниться (~[apology_pct]%)" : "Apologize (~[apology_pct]%)"

	var/list/options = list()
	options[opt_charm] = radial_icons_cache["charm"]
	options[opt_hard] = radial_icons_cache["hard_bargain"]
	if(cur_mod > 0 && (!personality || personality.can_apologize))
		options[opt_apology] = radial_icons_cache["apologize"]

	var/choice = show_radial_menu(customer, src, options, custom_check = CALLBACK(src, PROC_REF(check_radial_menu), customer), require_near = FALSE, radial_slice_icon = "radial_thaum")
	if(!choice || !check_radial_menu(customer))
		return FALSE

	if(choice == opt_charm)
		attempt_charisma_haggle(customer, "charm")
		return TRUE
	if(choice == opt_hard)
		attempt_charisma_haggle(customer, "hard_bargain")
		return TRUE
	if(choice == opt_apology)
		attempt_charisma_haggle(customer, "apologize")
		return TRUE
	return FALSE
