// ============================================================================
// TOWN BANKER NPC (Immortal, No Needs, Random Brigitta/Dave Personality)
// ============================================================================

/mob/living/simple_animal/town_banker
	name = "Guild Banker"
	desc = "A banker of the Waterdeep Merchant's Guild. Handles town bank accounts, coin deposits and withdrawals, rune insurance, and the Treasury Elite Armory."
	unique_name = FALSE
	maxHealth = 1000
	health = 1000
	status_flags = GODMODE
	damage_coeff = list(BRUTE = 0, BURN = 0, TOX = 0, CLONE = 0, STAMINA = 0, OXY = 0)
	anchored = TRUE
	density = TRUE
	move_resist = INFINITY
	mob_biotypes = MOB_ORGANIC | MOB_HUMANOID
	speed = 0
	cmode = FALSE
	wander = FALSE
	response_help_continuous = "speaks with"
	response_help_simple = "speak with"
	/// Optional pinned personality path; if null, randomly picks Brigitta or Dave on spawn.
	var/personality_type = null
	/// Active personality datum instance.
	var/datum/banker_personality/personality
	/// Cached fallback for a personality or mood without a portrait.
	var/fallback_portrait = null
	/// Physical coins handed over the counter, keyed by REF(customer).
	var/list/customer_cash = list()
	/// Dialogue, selected tab and first catalog delivery, cleared when the customer leaves.
	var/list/customer_sessions = list()
	/// Anti-spam cooldown for banker voice lines.
	var/next_bark_time = 0
	/// Total restock crates accepted by this banker during the shift.
	var/restocks_loaded = 0

/mob/living/simple_animal/town_banker/brigitta
	name = "Brigitta"
	personality_type = /datum/banker_personality/brigitta

/mob/living/simple_animal/town_banker/dave
	name = "Dave"
	personality_type = /datum/banker_personality/dave

/mob/living/simple_animal/town_banker/Initialize(mapload)
	. = ..()
	status_flags |= GODMODE
	anchored = TRUE
	if(!personality_type)
		personality_type = pick(/datum/banker_personality/brigitta, /datum/banker_personality/dave)
	personality = new personality_type()
	name = personality.name_en
	desc = personality.desc_en
	gender = personality.gender

	INVOKE_ASYNC(src, PROC_REF(build_personality_appearance))

	RegisterSignal(src, COMSIG_ATOM_CLICKEDON, PROC_REF(on_counter_click))

/mob/living/simple_animal/town_banker/proc/build_personality_appearance()
	if(QDELETED(src) || !personality)
		return
	var/mob/living/carbon/human/dummy/dummy = new()
	dummy.gender = personality.gender
	dummy.set_species(personality.species_path, icon_update = FALSE)
	dummy.dna.features["body_build"] = dummy.dna.species.get_default_body_build(dummy.gender)
	dummy.stat = DEAD
	dummy.cmode = FALSE
	dummy.skin_tone = personality.skin_tone
	if(personality.hair_style)
		dummy.set_hair_style(personality.hair_style, FALSE)
		dummy.set_hair_color(personality.hair_color, FALSE)
	if(personality.facial_hair_style)
		var/datum/bodypart_feature/hair/facial/stubble = dummy.get_bodypart_feature_of_slot(BODYPART_FEATURE_FACIAL_HAIR)
		if(stubble)
			stubble.hair_color = personality.hair_color
			stubble.set_accessory_type(personality.facial_hair_style, personality.hair_color, dummy)
	dummy.set_eye_color(personality.eye_color, updates_body = FALSE)

	if(personality.gender == FEMALE && personality.breast_size > 0)
		var/obj/item/organ/genitals/filling_organ/breasts/boobs = dummy.getorganslot(ORGAN_SLOT_BREASTS)
		if(!boobs)
			boobs = new /obj/item/organ/genitals/filling_organ/breasts()
			boobs.Insert(dummy, TRUE, FALSE)
		boobs.organ_size = personality.breast_size
		boobs.set_accessory_type(/datum/sprite_accessory/genitals/breasts/pair)

	dummy.update_organ_colors()
	if(personality.outfit_path)
		dummy.equipOutfit(personality.outfit_path, visuals_only = TRUE)

	dummy.update_body()
	dummy.update_body_parts(TRUE)
	if(!QDELETED(src))
		icon_state = ""
		appearance_flags |= KEEP_TOGETHER
		copy_overlays(dummy, cut_old = TRUE)
		if(personality?.prop_icon)
			add_overlay(mutable_appearance(personality.prop_icon, personality.prop_state, -HANDS_LAYER))
		fallback_portrait = null
	qdel(dummy)

/mob/living/simple_animal/town_banker/Destroy()
	UnregisterSignal(src, COMSIG_ATOM_CLICKEDON)
	for(var/cust_ref in customer_cash)
		var/amt = customer_cash[cust_ref]
		if(amt > 0)
			rmh_trade_dispense_coins(amt, get_counter_turf(null))
	customer_cash.Cut()
	customer_sessions.Cut()
	QDEL_NULL(personality)
	return ..()

/mob/living/simple_animal/town_banker/get_examine_name(mob/user, use_article = TRUE)
	if(personality)
		var/lang = get_preferred_ui_language(user)
		return "<b>[personality.get_name(lang)]</b>"
	return ..()

/mob/living/simple_animal/town_banker/get_examine_desc(mob/user)
	if(personality)
		return personality.get_desc(get_preferred_ui_language(user))
	return ..()

/mob/living/simple_animal/town_banker/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/namespaced/elite_banker_portraits))

/mob/living/simple_animal/town_banker/proc/get_custom_portrait_url(mood)
	if(!personality)
		return null
	var/datum/asset/simple/namespaced/elite_banker_portraits/portraits = get_asset_datum(/datum/asset/simple/namespaced/elite_banker_portraits)
	var/filename = "[personality.id]_[mood].png"
	var/datum/asset_cache_item/portrait = portraits.assets[filename]
	if(!portrait)
		return null
	return SSassets.transport.get_asset_url(filename, portrait)

/mob/living/simple_animal/town_banker/proc/ensure_fallback_portrait()
	if(fallback_portrait)
		return fallback_portrait
	var/icon/flat = getFlatIcon(src, SOUTH, no_anim = TRUE)
	if(flat)
		fallback_portrait = "data:image/png;base64,[icon2base64(flat)]"
	return fallback_portrait

/// Records a dialogue reaction for a specific customer and optionally shows an overhead runechat bubble
/// without printing into the players' chat log.
/mob/living/simple_animal/town_banker/proc/set_reaction(mob/user, event_key, speak_in_world = FALSE)
	if(!personality)
		return
	var/idx = personality.pick_line_index(event_key)
	if(user)
		var/list/session = customer_sessions[REF(user)]
		if(!session && event_key == "greeting")
			session = list()
			customer_sessions[REF(user)] = session
		if(session)
			session["event"] = event_key
			session["index"] = idx
	if(speak_in_world)
		show_overhead_line(personality.get_line(event_key, idx, "en"), personality.get_line(event_key, idx, "ru"))

/// Returns the turf directly in front of the banker (the counter table he is facing),
/// falling back to the customer's turf if the front tile is a solid wall.
/mob/living/simple_animal/town_banker/proc/get_counter_turf(mob/fallback_customer)
	var/turf/front = get_step(src, dir)
	if(front && !front.density)
		return front
	return get_turf(fallback_customer) || get_turf(src)

/mob/living/simple_animal/town_banker/MouseDrop_T(atom/movable/O, mob/user)
	if(istype(O, /obj/structure/closet/crate/chest/steward/elite_restock))
		if(!ishuman(user) || get_dist(src, O) > 2)
			return FALSE
		consume_restock_crate(O, user)
		return TRUE
	return ..()

/mob/living/simple_animal/town_banker/proc/consume_restock_crate(obj/structure/closet/crate/chest/steward/elite_restock/crate, mob/user)
	if(QDELETED(crate) || crate.consumed)
		return FALSE
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	var/list/summary = catalog.restock_standard_offers()
	if(!summary["units"])
		if(user)
			to_chat(user, span_warning("[src] waves you off - standard Armory shelves are already at full capacity."))
		return FALSE
	crate.consumed = TRUE
	restocks_loaded++

	qdel(crate)
	playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
	playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)

	var/entries = summary["entries"]
	var/units = summary["units"]
	visible_message(span_boldnotice("[src] signs off on the delivery and stows the restock crate away! Standard Armory stock replenished (+[units] items across [entries] entries)."))
	set_reaction(user, "restock", speak_in_world = TRUE)
	SStreasury.log_to_steward("Treasury Armory restocked at [name] by [user ? user.real_name : "delivery"] (+[units] standard items).")
	scom_announce("The Treasury Armory has been restocked with fresh imperial wares!")
	SStgui.update_uis(src)
	return TRUE

/mob/living/simple_animal/town_banker/grabbedby(mob/living/carbon/user, suppress_message = FALSE, item_override)
	if(!suppress_message && user)
		to_chat(user, span_warning("[src] deftly brushes your hand aside behind the counter."))
	return FALSE

/mob/living/simple_animal/town_banker/death(gibbed)
	if(status_flags & GODMODE)
		health = maxHealth
		return FALSE
	return ..()

/// Displays floating overhead runechat only (never writes into the chat window).
/mob/living/simple_animal/town_banker/proc/show_overhead_line(line_en, line_ru = null)
	if((!line_en && !line_ru) || world.time < next_bark_time)
		return
	next_bark_time = world.time + 2 SECONDS
	var/lang_type = /datum/language/common
	for(var/mob/viewer in viewers(7, src))
		if(!viewer.client)
			continue
		var/pref_lang = get_preferred_ui_language(viewer)
		var/msg = (pref_lang == "ru" && line_ru) ? line_ru : (line_en || line_ru)
		if(!msg)
			continue
		viewer.create_chat_message(src, lang_type, msg, list(speech_span))

/mob/living/simple_animal/town_banker/proc/bark(msg)
	show_overhead_line(msg, msg)

/mob/living/simple_animal/town_banker/proc/get_customer_cash(mob/user)
	if(!user)
		return 0
	var/amt = customer_cash[REF(user)]
	return isnum(amt) ? max(0, floor(amt)) : 0

/mob/living/simple_animal/town_banker/proc/return_customer_cash(mob/user, silent = FALSE)
	if(!user)
		return 0
	var/amt = elite_shop_refund(customer_cash, user, get_counter_turf(user))
	if(amt && !silent)
		to_chat(user, span_notice("[src] slides [amt] amna in coins onto the counter."))
	return amt

/mob/living/simple_animal/town_banker/proc/accept_coin_item(mob/living/carbon/human/customer, obj/item/coin/coin)
	if(!istype(customer) || !istype(coin) || istype(coin, /obj/item/coin/inqcoin))
		return FALSE
	if(customer.real_name in GLOB.outlawed_players)
		set_reaction(customer, "outlaw", speak_in_world = TRUE)
		return TRUE
	if(HAS_TRAIT(customer, TRAIT_MATTHIOS_CURSE) && prob(33))
		to_chat(customer, span_warning("The idea repulses me!"))
		customer.cursed_freak_out()
		return TRUE

	if(!customer.is_holding(coin) || ui_status(customer, GLOB.physical_state) != UI_INTERACTIVE)
		return TRUE
	if(!ui_interact(customer) || QDELETED(src) || QDELETED(customer) || ui_status(customer, GLOB.physical_state) != UI_INTERACTIVE)
		return TRUE
	var/money = elite_shop_credit_coin(customer_cash, customer, coin)
	if(!money)
		return TRUE
	playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
	set_reaction(customer, "coin_given", speak_in_world = FALSE)
	to_chat(customer, span_info("I hand [money] amna to [src]. Cash on counter: [get_customer_cash(customer)] amna."))
	SStgui.update_uis(src)
	return TRUE

/// Allows interacting with the banker across a 1-tile bank counter (distance == 2).
/mob/living/simple_animal/town_banker/proc/on_counter_click(atom/source, mob/user, list/modifiers)
	SIGNAL_HANDLER
	if(!ishuman(user))
		return NONE
	var/mob/living/carbon/human/customer = user
	if(customer.cmode || customer.next_move > world.time || customer.is_swinging())
		return NONE
	if(modifiers[SHIFT_CLICKED] || modifiers[CTRL_CLICKED] || modifiers[ALT_CLICKED] || modifiers[RIGHT_CLICK] || modifiers[MIDDLE_CLICK])
		return NONE
	if(get_dist(src, customer) != 2 || ui_status(customer, GLOB.physical_state) != UI_INTERACTIVE)
		return NONE

	var/obj/item/held = customer.get_active_held_item()
	if(istype(held, /obj/item/coin) && !istype(held, /obj/item/coin/inqcoin))
		INVOKE_ASYNC(src, PROC_REF(accept_coin_item), customer, held)
		return COMSIG_MOB_CANCEL_CLICKON
	if(!held)
		INVOKE_ASYNC(src, PROC_REF(open_banker_service), customer)
		return COMSIG_MOB_CANCEL_CLICKON
	return NONE

/mob/living/simple_animal/town_banker/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/coin) && !istype(tool, /obj/item/coin/inqcoin))
		if(ishuman(user) && accept_coin_item(user, tool))
			return ITEM_INTERACT_SUCCESS
	return ..()

/mob/living/simple_animal/town_banker/attack_hand(mob/living/carbon/human/M)
	if(!ishuman(M))
		return ..()
	if(M.cmode || M.used_intent?.type == INTENT_HARM)
		set_reaction(M, "outlaw", speak_in_world = TRUE)
		return TRUE
	if(M.used_intent?.type == INTENT_GRAB)
		to_chat(M, span_warning("[src] steps back out of reach behind the counter."))
		return TRUE
	open_banker_service(M)
	return TRUE

/mob/living/simple_animal/town_banker/proc/open_banker_service(mob/living/carbon/human/customer)
	if(!istype(customer))
		return FALSE
	if(customer.real_name in GLOB.outlawed_players)
		set_reaction(customer, "outlaw", speak_in_world = TRUE)
		return FALSE
	if(HAS_TRAIT(customer, TRAIT_MATTHIOS_CURSE) && prob(33))
		to_chat(customer, span_warning("The idea repulses me!"))
		customer.cursed_freak_out()
		return FALSE
	set_reaction(customer, "greeting", speak_in_world = FALSE)
	ui_interact(customer)
	return TRUE

/mob/living/simple_animal/town_banker/ui_status(mob/user, datum/ui_state/state)
	if(!ishuman(user) || user.stat || z != user.z || get_dist(src, user) > 2)
		return UI_CLOSE
	if((user.real_name in GLOB.outlawed_players) || !(src in view(2, user)))
		return UI_CLOSE
	// Permit the extra tile across the counter, while retaining normal client and mobility checks.
	return user.shared_ui_interaction(src)

/mob/living/simple_animal/town_banker/ui_state(mob/user)
	return GLOB.physical_state

/mob/living/simple_animal/town_banker/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		var/lang = get_preferred_ui_language(user)
		var/win_title = (lang == "ru") ? "Банк Гильдии Глубоководья" : "Waterdeep Guild Bank"
		ui = new(user, src, "TownBanker", win_title, 900, 760)
		if(!customer_sessions[REF(user)])
			customer_sessions[REF(user)] = list()
		if(!ui.open())
			if(!QDELETED(src) && user)
				customer_sessions -= REF(user)
			return FALSE
	return TRUE

/mob/living/simple_animal/town_banker/ui_close(mob/user)
	. = ..()
	if(ishuman(user))
		return_customer_cash(user)
		customer_sessions -= REF(user)

/mob/living/simple_animal/town_banker/proc/build_insurance_data(mob/living/carbon/human/customer)
	var/list/ins = list()
	var/datum/rune_insurance_record/record = customer.mind?.rune_insurance
	ins["rate"] = GLOB.rune_insurance_rate
	ins["rate_min"] = RUNE_INSURANCE_MIN_RATE
	ins["rate_max"] = RUNE_INSURANCE_MAX_RATE
	ins["min_premium"] = RUNE_INSURANCE_MIN_PREMIUM
	ins["min_premium_arms"] = RUNE_INSURANCE_MIN_PREMIUM_ARMS
	ins["can_set_rate"] = is_banker_job(customer.mind?.assigned_role) ? TRUE : FALSE

	var/list/items = list()
	var/insure_all_cost = 0
	for(var/obj/item/item as anything in rune_insurance_candidates(customer))
		var/datum/component/rune_insured/policy = item.GetComponent(/datum/component/rune_insured)
		var/refusal = rune_insurance_refusal(item)
		var/status = "insurable"
		if(policy && record && policy.record == record)
			status = "insured"
		else if(refusal)
			status = "refused"
		else if(policy)
			status = "insured_other"
		var/premium = rune_insurance_premium(item)
		if(status == "insurable" || status == "insured_other")
			insure_all_cost += premium
		items += list(list(
			"ref" = REF(item),
			"name" = item.name,
			"value" = item.get_real_price(),
			"premium" = premium,
			"status" = status,
			"note" = refusal,
		))
	ins["items"] = items
	ins["insure_all_cost"] = insure_all_cost

	var/list/policies = list()
	var/vault_count = 0
	if(record)
		for(var/datum/component/rune_insured/policy as anything in record.policies)
			var/obj/item/insured_item = policy.parent
			var/place = "elsewhere"
			if(policy.vaulted)
				vault_count++
				place = "vault"
			else
				var/atom/holder = policy.parent
				while(holder && !isturf(holder))
					if(holder == customer)
						place = "carried"
						break
					holder = holder.loc
			policies += list(list(
				"name" = insured_item.name,
				"value" = policy.insured_value,
				"place" = place,
			))
	ins["policies"] = policies
	ins["vault_count"] = vault_count
	ins["vault_value"] = record ? record.get_vault_value() : 0
	ins["claims_filed"] = record ? record.claims_filed : 0

	var/open_tier = record?.claim_tier
	if(open_tier)
		ins["claim"] = list(
			"tier" = open_tier,
			"ready" = record.is_claim_ready() ? TRUE : FALSE,
			"seconds_left" = max(CEILING((record.claim_ready_at - world.time) / (1 SECONDS), 1), 0),
		)
	else
		ins["claim"] = null

	var/static/list/tier_names = list("Standard", "Express", "Instant")
	var/list/tiers = list()
	for(var/tier in RUNE_INSURANCE_TIER_STANDARD to RUNE_INSURANCE_TIER_INSTANT)
		tiers += list(list(
			"tier" = tier,
			"name" = tier_names[tier],
			"wait_seconds" = rune_insurance_tier_wait(tier) / (1 SECONDS),
			"fee" = record ? record.get_claim_fee(tier) : 0,
			"available" = (vault_count && (!open_tier || tier > open_tier)) ? TRUE : FALSE,
		))
	ins["tiers"] = tiers
	return ins

/mob/living/simple_animal/town_banker/ui_static_data(mob/user)
	var/list/session = customer_sessions[REF(user)]
	if(!session?["catalog_loaded"])
		return list()
	return list(
		"elite_shop_static" = elite_shop_build_static_data(),
	)

/mob/living/simple_animal/town_banker/ui_data(mob/user)
	if(!ishuman(user))
		return list()
	var/mob/living/carbon/human/customer = user
	var/lang = get_preferred_ui_language(customer)
	var/balance = elite_shop_get_balance(customer)
	var/counter_cash = get_customer_cash(customer)

	var/list/session = customer_sessions[REF(customer)]
	var/tab = session?["tab"] || "account"
	var/event_key = session?["event"] || "greeting"
	var/line_idx = session?["index"] || 1
	var/mood = personality ? personality.get_event_mood(event_key) : "idle"
	var/spoken_line = personality ? personality.get_line(event_key, line_idx, lang) : ""

	var/custom_portrait = get_custom_portrait_url(mood)
	var/fallback = custom_portrait ? null : ensure_fallback_portrait()

	return list(
		"lang" = lang,
		"customer_name" = customer.real_name,
		"is_noble" = HAS_TRAIT(customer, TRAIT_NOBLE) ? TRUE : FALSE,
		"has_account" = !isnull(balance) ? TRUE : FALSE,
		"balance" = balance,
		"cash_on_counter" = counter_cash,
		"tax_rate_pct" = round(SStreasury.tax_value * 100),
		"banker" = list(
			"id" = personality ? personality.id : "generic",
			"name" = personality ? personality.get_name(lang) : name,
			"title" = personality ? personality.get_title(lang) : "",
			"mood" = mood,
			"line" = spoken_line,
			"portrait_url" = custom_portrait,
			"fallback_sprite" = fallback,
		),
		"active_tab" = tab,
		"insurance" = tab == "insurance" ? build_insurance_data(customer) : null,
		"elite_shop" = tab == "armory" ? elite_shop_build_ui_data(customer, counter_cash) : null,
	)

/mob/living/simple_animal/town_banker/proc/try_insure_item(obj/item/item, mob/living/carbon/human/customer, datum/rune_insurance_record/record)
	var/refusal = rune_insurance_refusal(item)
	if(refusal)
		to_chat(customer, span_warning(refusal))
		return FALSE
	var/datum/component/rune_insured/policy = item.GetComponent(/datum/component/rune_insured)
	if(policy?.record == record)
		to_chat(customer, span_warning("[item] is already insured in my name."))
		return FALSE
	var/balance = rune_insurance_balance(customer)
	if(isnull(balance))
		to_chat(customer, span_warning("I have no bank account to pay the premium from."))
		return FALSE
	if(balance < rune_insurance_premium(item))
		to_chat(customer, span_warning("My account cannot cover the premium for [item]."))
		return FALSE
	if(!record.insure(item, customer))
		to_chat(customer, span_warning("The Guild refuses to insure [item]."))
		return FALSE
	return TRUE

/// Count all eligible items before trying to charge for any of them.
/mob/living/simple_animal/town_banker/proc/insure_belongings(mob/living/carbon/human/customer)
	var/datum/rune_insurance_record/record = get_rune_insurance_record(customer.mind)
	var/list/eligible = list()
	for(var/obj/item/item as anything in rune_insurance_candidates(customer))
		var/datum/component/rune_insured/policy = item.GetComponent(/datum/component/rune_insured)
		if(policy?.record == record || rune_insurance_refusal(item))
			continue
		eligible += item
	var/insured_count = 0
	for(var/obj/item/item as anything in eligible)
		if(!try_insure_item(item, customer, record))
			break
		insured_count++
	return list("eligible" = length(eligible), "insured" = insured_count)

/mob/living/simple_animal/town_banker/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/carbon/human/customer = ui.user
	if(customer != usr || !istype(customer) || ui_status(customer, state) != UI_INTERACTIVE)
		return FALSE

	switch(action)
		if("select_tab")
			var/tab = params["tab"]
			var/list/session = customer_sessions[REF(customer)]
			if(!session || !(tab in list("account", "insurance", "armory")))
				return FALSE
			session["tab"] = tab
			// Only the switching client needs an update. Send previews once per window.
			if(tab == "armory" && !session["catalog_loaded"])
				session["catalog_loaded"] = TRUE
				ui.send_full_update()
			else
				ui.send_update()
			return FALSE

		// --- Tab 1: Bank Account ---
		if("open_account")
			if(!isnull(elite_shop_get_balance(customer)))
				return TRUE
			SStreasury.create_bank_account(customer)
			if(customer.mind)
				var/datum/job/target_job = SSjob.GetJob(customer.mind.assigned_role)
				if(target_job && target_job.noble_income)
					SStreasury.noble_incomes[customer] = target_job.noble_income
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			set_reaction(customer, "open_account", speak_in_world = TRUE)
			return TRUE

		if("return_cash")
			return_customer_cash(customer)
			return TRUE

		if("deposit_cash")
			var/available = get_customer_cash(customer)
			if(available <= 0)
				set_reaction(customer, "no_cash", speak_in_world = FALSE)
				return TRUE
			if(isnull(elite_shop_get_balance(customer)))
				to_chat(customer, span_warning("Open a bank account first."))
				return TRUE
			var/amount = params["amount"]
			var/list/deposit_results = elite_shop_deposit(customer_cash, customer, amount)
			if(!deposit_results)
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				to_chat(customer, span_warning("Deposit declined. Check the amount and your cash on the counter."))
				return TRUE
			record_round_statistic(STATS_MAMMONS_DEPOSITED, deposit_results[1] - deposit_results[2])
			if(deposit_results[2] != 0)
				record_featured_stat(FEATURED_STATS_TAX_PAYERS, customer, deposit_results[2])
				record_round_statistic(STATS_TAXES_COLLECTED, deposit_results[2])
				to_chat(customer, span_notice("Deposited [amount] amna into your account ([deposit_results[2]] amna taxed)."))
			else
				to_chat(customer, span_notice("Deposited [amount] amna into your account (tax-exempt)."))
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			set_reaction(customer, "deposit", speak_in_world = TRUE)
			return TRUE

		if("withdraw_cash")
			var/total_cost = elite_shop_withdraw(customer, params["amount"], params["denomination"], get_counter_turf(customer))
			if(!total_cost)
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				to_chat(customer, span_warning("Withdrawal failed. Your account has not been charged."))
				return TRUE
			record_round_statistic(STATS_MAMMONS_WITHDRAWN, total_cost)
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			set_reaction(customer, "withdraw", speak_in_world = TRUE)
			to_chat(customer, span_notice("[src] sets [total_cost] amna in coins onto the counter."))
			return TRUE

		// --- Tab 2: Rune Insurance ---
		if("insure")
			if(!customer.mind)
				return FALSE
			var/obj/item/item = locate(params["ref"]) in rune_insurance_candidates(customer)
			if(!item)
				return FALSE
			if(!try_insure_item(item, customer, get_rune_insurance_record(customer.mind)))
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				return FALSE
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			set_reaction(customer, "insure", speak_in_world = FALSE)
			return TRUE

		if("insure_all")
			if(!customer.mind)
				return FALSE
			var/list/summary = insure_belongings(customer)
			var/eligible_count = summary["eligible"]
			var/insured_count = summary["insured"]
			if(!insured_count)
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				return FALSE
			if(insured_count < eligible_count)
				to_chat(customer, span_warning("The Guild insured [insured_count] of [eligible_count] eligible belongings."))
			else
				to_chat(customer, span_notice("The Guild insures [insured_count] of my belongings."))
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			set_reaction(customer, "insure", speak_in_world = TRUE)
			return TRUE

		if("claim")
			if(!customer.mind)
				return FALSE
			var/tier = elite_shop_parse_num(params["tier"])
			if(tier != RUNE_INSURANCE_TIER_STANDARD && tier != RUNE_INSURANCE_TIER_EXPRESS && tier != RUNE_INSURANCE_TIER_INSTANT)
				return FALSE
			var/datum/rune_insurance_record/record = customer.mind.rune_insurance
			if(!record)
				return FALSE
			var/fee = record.get_claim_fee(tier)
			if(!record.request_claim(tier, customer))
				var/balance = rune_insurance_balance(customer)
				if(fee && (isnull(balance) || balance < fee))
					to_chat(customer, span_warning("My account cannot cover the claim fee."))
				else
					to_chat(customer, span_warning("The Guild does not accept the claim."))
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				return FALSE
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			return TRUE

		if("collect")
			var/datum/rune_insurance_record/record = customer.mind?.rune_insurance
			var/collected = record?.collect_claim(customer)
			if(!collected)
				to_chat(customer, span_warning("There is nothing ready for me to collect."))
				return FALSE
			to_chat(customer, span_notice("The Guild returns [collected] of my belongings."))
			return TRUE

		if("set_rate")
			if(!is_banker_job(customer.mind?.assigned_role))
				return FALSE
			var/rate = elite_shop_parse_num(params["rate"])
			if(!isnum(rate))
				return FALSE
			var/new_rate = set_rune_insurance_rate(rate)
			bark("The insurance premium is now [new_rate]% of an item's value.")
			return TRUE

		// --- Tab 3: Treasury Elite Armory (Physical Cash -> Treasury) ---
		if("elite_shop_buy")
			var/list/result = elite_shop_purchase_cash(customer, params["id"], params["price"], customer_cash, get_counter_turf(customer))
			if(!result["ok"])
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				switch(result["error"])
					if("stale_offer")
						to_chat(customer, span_warning("This offer has changed. Review the new listing before buying."))
					if("delivery_failed")
						to_chat(customer, span_warning("The item could not be delivered. Your coins remain on the counter."))
					if("outlaw")
						set_reaction(customer, "outlaw", speak_in_world = TRUE)
					if("insufficient_cash")
						set_reaction(customer, "no_cash", speak_in_world = TRUE)
					if("out_of_stock")
						set_reaction(customer, "out_of_stock", speak_in_world = TRUE)
					else
						set_reaction(customer, "no_cash", speak_in_world = FALSE)
				return TRUE
			var/bought_name = result["name"]
			var/bought_cost = result["cost"]
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			set_reaction(customer, bought_cost >= 1000 ? "buy_big" : "buy", speak_in_world = TRUE)
			visible_message(span_notice("[src] places [bought_name] onto the counter for [customer]."))
			to_chat(customer, span_notice("Purchased [bought_name] for [bought_cost] amna in cash. All coin has been credited to the City Treasury."))
			return TRUE

		if("add_custom_offer")
			if(!can_manage_elite_custom_stock(customer))
				to_chat(customer, span_warning("Only the Merchant, Banker, Burgmeister, or a Councilor may add custom Armory wares."))
				return FALSE
			var/obj/item/held = locate(params["ref"]) in customer.held_items
			if(!held)
				to_chat(customer, span_warning("Hold the item in your hand to stock it."))
				return FALSE
			var/price = elite_shop_parse_num(params["cost"])
			var/custom_desc = params["desc"]
			var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
			var/list/res = catalog.add_custom_item_offer(held, price, customer, custom_desc)
			if(!res["ok"])
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				to_chat(customer, span_warning(res["error"]))
				return FALSE
			var/datum/elite_shop_offer/added = res["offer"]
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			set_reaction(customer, "custom_added", speak_in_world = TRUE)
			to_chat(customer, span_notice("Added [added.name] to Custom Armory stock for [added.cost] amna."))
			return TRUE

		if("remove_custom_offer")
			if(!can_manage_elite_custom_stock(customer))
				return FALSE
			var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
			var/list/res = catalog.remove_custom_offer(params["id"], get_counter_turf(customer), customer)
			if(!res["ok"])
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				to_chat(customer, span_warning(res["error"]))
				return FALSE
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			visible_message(span_notice("[src] withdraws [res["name"]] from sale and sets it on the counter."))
			return TRUE

	return FALSE
