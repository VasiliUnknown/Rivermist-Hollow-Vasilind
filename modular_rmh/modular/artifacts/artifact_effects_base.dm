/datum/artifact_effect
	var/abstract = TRUE
	var/name = "Неизвестный эффект"
	var/summary = "Изменяет свойства предмета"
	var/desc = "Скрытое свойство."
	var/name_en
	var/summary_en
	var/desc_en
	var/pool_flag = ARTIFACT_POOL_UTILITY
	var/allowed_categories = ARTIFACT_CAT_ALL
	var/effect_color = "#FFFFFF"
	var/mask_hint = ARTIFACT_MASK_NONE
	var/activation_hint = ARTIFACT_ACT_NONE
	var/events = NONE
	/// Aimed activations get a targeted action in the HUD.
	var/aimed = FALSE
	var/visualize_aimed_target = TRUE
	var/reacts_to_environment = FALSE
	var/automatic_spell_visual = TRUE
	var/spell_visual_condition
	/// Collected only during a cast that needs a second visual on each recipient.
	var/list/use_visual_recipients
	/// Space-separated names from the parameter catalog, readable on a type path.
	var/numeric_fields
	var/list/numbers
	var/charges = 0
	var/datum/component/artifact/holder
	var/list/datum/artifact_condition/conditions
	var/list/datum/weakref/temporary_visuals

/datum/artifact_effect/New(datum/component/artifact/artifact)
	holder = artifact
	numbers = holder.settings["effect_numbers"]?["[type]"]
	charges = number("charges")

/datum/artifact_effect/Destroy()
	clear_conditions()
	clear_temporary_visuals()
	holder = null
	numbers = null
	use_visual_recipients = null
	return ..()

/datum/artifact_effect/proc/localized_name(mob/reader)
	return artifact_localize(reader, name, name_en || name)

/datum/artifact_effect/proc/localized_description(mob/reader)
	return artifact_localize(reader, desc, desc_en || desc)

/datum/artifact_effect/proc/localized_summary(mob/reader)
	return artifact_localize(reader, summary, summary_en || summary)

/datum/artifact_effect/proc/on_equip(mob/living/user, obj/item/source)
	return

/datum/artifact_effect/proc/on_unequip(mob/living/user, obj/item/source)
	clear_conditions()
	clear_temporary_visuals()

/datum/artifact_effect/proc/clear_temporary_visuals()
	for(var/datum/weakref/visual_ref as anything in temporary_visuals)
		var/datum/visual = visual_ref.resolve()
		if(visual)
			qdel(visual)
	temporary_visuals = null

/datum/artifact_effect/proc/show_haze(turf/tile, lifetime, tint)
	if(!tile || QDELETED(src))
		return
	var/obj/effect/temp_visual/artifact_haze/haze = new(tile, lifetime, tint)
	track_temporary_visual(haze)

/datum/artifact_effect/proc/track_temporary_visual(datum/visual)
	if(QDELETED(visual))
		return
	for(var/datum/weakref/visual_ref as anything in temporary_visuals)
		if(!visual_ref.resolve())
			LAZYREMOVE(temporary_visuals, visual_ref)
	LAZYADD(temporary_visuals, WEAKREF(visual))

/datum/artifact_effect/proc/clear_conditions()
	var/list/old_conditions = conditions
	conditions = null
	QDEL_LIST(old_conditions)

/datum/artifact_effect/proc/on_trigger(event, mob/living/user, atom/target, obj/item/source, value)
	return FALSE

/datum/artifact_effect/proc/trigger_use(mob/living/user, atom/target, obj/item/source, value)
	var/datum/component/artifact/artifact = holder
	var/wear_revision = artifact.wear_revision
	var/datum/artifact_spell_profile/profile
	if(automatic_spell_visual && artifact.settings["spell_visibility"] != ARTIFACT_SPELL_ALWAYS_HIDDEN)
		profile = artifact_spell_visual_profile(type)
	var/turf/origin = profile ? get_turf(user) : null
	var/turf/selected_tile = profile ? get_turf(target) : null
	if(profile?.shape == "blessing")
		use_visual_recipients = list()

	var/activated = on_trigger(ARTIFACT_USE, user, target, source, value)
	if(QDELETED(src))
		return activated
	var/list/recipients = use_visual_recipients
	use_visual_recipients = null
	if(!activated || QDELETED(artifact) || wear_revision != artifact.wear_revision)
		return activated
	if(aimed && visualize_aimed_target)
		note_activation_recipient(target)
	if(profile)
		var/mob/living/recipient = isliving(target) && !QDELETED(target) ? target : null
		render_spell_visual(profile, origin, recipient || selected_tile, radius = number("radius"), partner = recipient, recipients = recipients)
	return TRUE

/datum/artifact_effect/proc/has_pending_activation()
	return FALSE

/datum/artifact_effect/proc/can_trigger(event, mob/living/user, atom/target, value)
	if(!(events & event) || (numbers?["charges"] && !charges))
		return FALSE
	if(event == ARTIFACT_USE && user != target)
		if(!aimed || !target || get_dist(user, target) > activation_range())
			return FALSE
	if(event == ARTIFACT_HURT && !target && !reacts_to_environment)
		return FALSE
	return TRUE

/datum/artifact_effect/proc/activation_range()
	return ARTIFACT_USE_RANGE

/// Values are rolled on creation and stay with the artifact through drops and transfers.
/datum/artifact_effect/proc/number(field)
	return numbers?[field]

/datum/artifact_effect/proc/duration(field = "duration")
	return number(field) SECONDS

/datum/artifact_effect/proc/percent()
	return number("percent") / 100

/datum/artifact_effect/proc/note_activation_recipient(atom/recipient)
	if(QDELETED(recipient))
		return
	if(use_visual_recipients)
		use_visual_recipients |= recipient
	if(pool_flag == ARTIFACT_POOL_ERP)
		if(holder?.private_activation_recipients)
			holder.private_activation_recipients |= recipient
	else if(holder?.activation_recipients)
		holder.activation_recipients |= recipient

/datum/artifact_effect/proc/add_condition(mob/living/target, kind, duration, strength, max_stacks = 1, tick_interval)
	if(!artifact_living_target(target))
		return FALSE
	for(var/datum/artifact_condition/condition as anything in conditions)
		if(condition.kind == kind && condition.target_ref.resolve() == target && (kind != "mood" || condition.strength == strength))
			condition.stacks = min(max_stacks, condition.stacks + 1)
			condition.refresh(duration)
			note_activation_recipient(target)
			return TRUE
	var/datum/artifact_condition/condition = new(src, target, kind, duration, strength, tick_interval)
	LAZYADD(conditions, condition)
	note_activation_recipient(target)
	return TRUE

/datum/artifact_debuff
	parent_type = /datum/artifact_effect
	name = "Неизвестное искажение"
	desc = "Побочное свойство."
	effect_color = "#FF6655"
	pool_flag = NONE

/datum/artifact_debuff/can_trigger(event, mob/living/user, atom/target, value)
	if(!..(event, user, event == ARTIFACT_USE ? user : target, value))
		return FALSE
	if(pool_flag == ARTIFACT_POOL_ERP && !artifact_erp_allowed(user, event == ARTIFACT_TOUCH ? target : user))
		return FALSE
	return TRUE

/// Bounded, source-owned changes. An expiry timer or losing the source removes the change.
/datum/artifact_condition
	var/datum/artifact_effect/effect
	var/datum/weakref/target_ref
	var/kind
	var/strength
	var/stacks = 1
	var/tick_interval
	var/end_time
	var/expiry_timer
	var/tick_timer
	var/list/datum/weakref/spell_visuals
	var/datum/weakref/throw_ref
	var/datum/weakref/aura_light_ref
	var/last_mimic_health

/datum/artifact_condition/New(datum/artifact_effect/source, mob/living/target, new_kind, duration, new_strength, interval)
	effect = source
	target_ref = WEAKREF(target)
	kind = new_kind
	strength = new_strength
	tick_interval = interval
	RegisterSignal(target, list(COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH), PROC_REF(on_target_lost))
	switch(kind)
		if("speed", "court_guilt")
			target.add_movespeed_modifier(REF(src), multiplicative_slowdown = strength)
			if(kind == "court_guilt")
				RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(on_court_step))
		if("stealth")
			target.add_filter(REF(src), 3, list("type" = "color", "color" = list(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, strength, 0, 0, 0, 0)))
		if("armor", "vulnerability", "shield", "dodge", "arcane_ward")
			ADD_TRAIT(target, TRAIT_ARTIFACT_DAMAGE_RECEIVER, REF(src))
			RegisterSignal(target, COMSIG_ARTIFACT_ADJUST_DAMAGE, PROC_REF(on_incoming_damage))
		if("guidance")
			ADD_TRAIT(target, TRAIT_ARTIFACT_GUIDED, REF(src))
			RegisterSignal(target, COMSIG_ARTIFACT_OUTGOING_DAMAGE, PROC_REF(on_outgoing_damage))
		if("counterspell")
			RegisterSignal(target, COMSIG_MOB_ABILITY_STARTED, PROC_REF(on_spell_start))
		if("weaken", "duel")
			ADD_TRAIT(target, TRAIT_ARTIFACT_WEAKENED, REF(src))
			RegisterSignal(target, COMSIG_ARTIFACT_OUTGOING_DAMAGE, PROC_REF(on_outgoing_damage))
		if("pacify")
			ADD_TRAIT(target, TRAIT_PACIFISM, REF(src))
			if(target.ai_controller)
				target.ai_controller.CancelActions()
		if("duck")
			var/image/duck = image('modular_rmh/modular/artifacts/artifact_duck.dmi', target, "duck")
			duck.override = TRUE
			target.add_alt_appearance(/datum/atom_hud/alternate_appearance/basic/everyone, REF(src), duck)
		if("blood_mark")
			target.add_filter(REF(src), 2, outline_filter(1, "#BD2E42B0"))
		if("prism")
			target.add_filter(REF(src), 3, color_matrix_filter(strength))
		if("push_impact")
			RegisterSignal(target, COMSIG_MOVABLE_POST_THROW, PROC_REF(on_push_throw))
			RegisterSignal(target, COMSIG_MOVABLE_IMPACT, PROC_REF(on_push_impact))
		if("mimic")
			var/image/disguise = image(strength, target)
			disguise.override = TRUE
			target.add_alt_appearance(/datum/atom_hud/alternate_appearance/basic/everyone, REF(src), disguise)
			last_mimic_health = target.health
			RegisterSignal(target, COMSIG_LIVING_HEALTH_UPDATE, PROC_REF(on_mimic_hit))
		if("aura_trace")
			target.add_filter(REF(src), 3, outline_filter(1, strength))
			var/obj/effect/artifact_aura_light/glow = new(target, strength)
			aura_light_ref = WEAKREF(glow)
		if("mood")
			target.add_stress(strength)
			var/datum/stress_event/artifact_mood/mood = target.has_stress_type(strength)
			if(mood)
				mood.sources |= REF(src)
	if(kind == "armor" || kind == "shield" || kind == "dodge" || kind == "regeneration" || (kind == "speed" && strength < 0))
		RegisterSignal(target, COMSIG_ARTIFACT_COLLECT_BOONS, PROC_REF(on_collect_boons))
	if((kind in list("poison", "weaken", "duel", "vulnerability", "counterspell", "court_guilt")) || (kind == "speed" && strength > 0))
		RegisterSignal(target, COMSIG_ARTIFACT_CLEANSE, PROC_REF(on_cleansed))
	refresh(duration)
	if(tick_interval)
		tick_timer = addtimer(CALLBACK(src, PROC_REF(tick)), tick_interval, TIMER_STOPPABLE)

/datum/artifact_condition/Destroy()
	deltimer(expiry_timer)
	deltimer(tick_timer)
	clear_artifact_spell_visuals(spell_visuals)
	spell_visuals = null
	var/obj/effect/glow = aura_light_ref?.resolve()
	if(glow)
		qdel(glow)
	var/mob/living/target = target_ref?.resolve()
	if(target)
		switch(kind)
			if("speed", "court_guilt")
				target.remove_movespeed_modifier(REF(src))
			if("stealth")
				target.remove_filter(REF(src))
			if("armor", "vulnerability", "shield", "dodge", "arcane_ward")
				REMOVE_TRAIT(target, TRAIT_ARTIFACT_DAMAGE_RECEIVER, REF(src))
			if("guidance")
				REMOVE_TRAIT(target, TRAIT_ARTIFACT_GUIDED, REF(src))
			if("weaken", "duel")
				REMOVE_TRAIT(target, TRAIT_ARTIFACT_WEAKENED, REF(src))
			if("pacify")
				REMOVE_TRAIT(target, TRAIT_PACIFISM, REF(src))
			if("duck", "mimic")
				target.remove_alt_appearance(REF(src))
			if("blood_mark")
				target.remove_filter(REF(src))
			if("prism", "aura_trace")
				target.remove_filter(REF(src))
			if("mood")
				var/datum/stress_event/artifact_mood/mood = target.has_stress_type(strength)
				if(mood)
					mood.sources -= REF(src)
					if(!length(mood.sources))
						target.remove_stress(strength)
	if(effect)
		LAZYREMOVE(effect.conditions, src)
	effect = null
	target_ref = null
	return ..()

/datum/artifact_condition/proc/refresh(duration)
	end_time = world.time + duration
	deltimer(expiry_timer)
	expiry_timer = addtimer(CALLBACK(src, PROC_REF(expire)), duration, TIMER_STOPPABLE)
	if(kind == effect.spell_visual_condition)
		clear_artifact_spell_visuals(spell_visuals)
		var/atom/target = target_ref.resolve()
		spell_visuals = effect.play_spell_visual(effect.type, target, target, lifetime = duration)

/datum/artifact_condition/proc/expire()
	expiry_timer = null
	qdel(src)

/datum/artifact_condition/proc/on_target_lost()
	SIGNAL_HANDLER
	qdel(src)

/datum/artifact_condition/proc/tick()
	tick_timer = null
	var/mob/living/target = target_ref.resolve()
	if(!artifact_living_target(target))
		qdel(src)
		return
	switch(kind)
		if("poison")
			artifact_deal_damage(target, min(strength * stacks, ARTIFACT_MAX_POISON_PER_TICK), TOX)
		if("regeneration")
			target.heal_overall_damage(strength, strength)
	if(!QDELETED(src) && world.time + tick_interval < end_time)
		tick_timer = addtimer(CALLBACK(src, PROC_REF(tick)), tick_interval, TIMER_STOPPABLE)

/datum/artifact_condition/proc/on_incoming_damage(datum/source, list/hit)
	SIGNAL_HANDLER
	if(hit["damage"] <= 0)
		return
	if(hit["bypass_temporary_guard"] && (kind == "armor" || kind == "shield" || kind == "arcane_ward"))
		return
	switch(kind)
		if("armor")
			hit["damage"] = max(0, hit["damage"] - strength)
		if("vulnerability")
			if(hit["type"] == BRUTE)
				hit["damage"] *= strength
		if("shield")
			hit["damage"] = max(0, hit["damage"] - strength)
			qdel(src)
		if("arcane_ward")
			var/blocked = min(hit["damage"], strength)
			hit["damage"] -= blocked
			strength -= blocked
			if(strength <= 0)
				qdel(src)
		if("dodge")
			if(!hit["attacker"])
				return
			hit["damage"] = 0
			to_chat(source, span_notice(artifact_localize(source, "Артефакт уводит вас из-под удара.", "The artifact draws you out of the blow's path.")))
			qdel(src)

/datum/artifact_condition/proc/on_outgoing_damage(datum/source, list/modifiers)
	SIGNAL_HANDLER
	if(kind == "duel" && modifiers["target"] == effect?.holder?.wearer)
		return
	if(kind == "weaken" || kind == "duel")
		modifiers["penalty"] = max(modifiers["penalty"], strength)
	else if(modifiers["type"] == BRUTE)
		modifiers["bonus"] = max(modifiers["bonus"], strength)

/datum/artifact_condition/proc/on_collect_boons(datum/source, list/boons)
	SIGNAL_HANDLER
	if(end_time > world.time)
		boons += list(list("kind" = kind, "duration" = end_time - world.time, "strength" = strength, "interval" = tick_interval))

/datum/artifact_condition/proc/on_cleansed(datum/source, list/cleansed)
	SIGNAL_HANDLER
	if(cleansed["remaining"] > 0)
		cleansed["remaining"]--
		cleansed["count"]++
		qdel(src)

/proc/artifact_living_target(atom/target)
	if(!isliving(target) || QDELETED(target))
		return FALSE
	var/mob/living/living_target = target
	return living_target.stat != DEAD

/proc/artifact_deal_damage(mob/living/target, amount, damage_type = BRUTE, def_zone = BODY_ZONE_CHEST, cutting = FALSE, bypass_temporary_guard = FALSE)
	if(!artifact_living_target(target) || amount <= 0)
		return FALSE
	GLOB.artifact_secondary_damage++
	var/previous_bypass = target.artifact_bypass_temporary_guard
	target.artifact_bypass_temporary_guard = bypass_temporary_guard
	. = target.apply_damage(amount, damage_type, def_zone, skip_dtype = TRUE, can_crit = FALSE)
	target.artifact_bypass_temporary_guard = previous_bypass
	if(. && iscarbon(target) && (damage_type == BRUTE || damage_type == BURN))
		// Carbon limbs derive their damage from injuries. Use the same second step as melee.
		var/mob/living/carbon/carbon_target = target
		var/obj/item/bodypart/part = carbon_target.get_bodypart(def_zone)
		if(part)
			var/before = part.get_damage()
			var/wound_type = damage_type == BURN ? WOUND_BURN : (cutting ? WOUND_SLASH : WOUND_INTERNAL_BRUISE)
			part.bodypart_attacked_by(wound_type, ., null, def_zone, silent = TRUE, modifiers = list(CRIT_MOD_CHANCE = -100), organ_bonus = CANT_ORGAN, pre_applied = TRUE, allow_minor_injury = TRUE)
			. = part.get_damage() > before
	GLOB.artifact_secondary_damage--

/obj/projectile/proc/report_artifact_damage(mob/living/shooter, mob/living/victim, amount)
	if(fired_from && shooter && amount > 0)
		SEND_SIGNAL(fired_from, COMSIG_ARTIFACT_PROJECTILE_DAMAGE, shooter, victim, amount, damage_type)

/// Shared by every artifact on this victim, including delayed throw impacts.
/proc/artifact_apply_control(mob/living/target, kind, requested_time)
	if(!artifact_living_target(target) || world.time < target.artifact_control_ready_at)
		return FALSE
	var/control_time = min(requested_time, ARTIFACT_MAX_CONTROL_SECONDS SECONDS)
	var/datum/status_effect/incapacitating/status
	switch(kind)
		if(ARTIFACT_CONTROL_ROOT)
			status = target.Immobilize(control_time)
			if(!status)
				return FALSE
		if(ARTIFACT_CONTROL_KNOCKDOWN)
			status = target.Knockdown(control_time)
			if(!status)
				return FALSE
		if(ARTIFACT_CONTROL_DELAY)
			var/previous = target.next_move
			target.changeNext_move(control_time)
			// Critical condition and action-speed modifiers may multiply the delay.
			target.next_move = max(previous, min(target.next_move, world.time + control_time))
			if(target.next_move <= previous)
				return FALSE
		else
			return FALSE
	if(status && status.duration == world.time + control_time)
		addtimer(CALLBACK(status, TYPE_PROC_REF(/datum/status_effect/incapacitating, expire_artifact_control)), control_time)
	target.artifact_control_ready_at = world.time + control_time + ARTIFACT_CONTROL_RECOVERY
	return TRUE

/// Native non-ticking stuns are swept every two seconds. End ours on time unless another source extended it.
/datum/status_effect/incapacitating/proc/expire_artifact_control()
	if(duration != -1 && duration <= world.time)
		qdel(src)

/mob/living
	var/tmp/artifact_control_ready_at = 0
	var/tmp/artifact_bypass_temporary_guard = FALSE

/// Called by native damage after armor. The list lets independent sources compose their changes.
/mob/living/proc/artifact_adjust_incoming_damage(amount, damage_type, forced, mob/living/attack_source)
	if(forced || amount <= 0)
		return amount
	var/has_receiver = HAS_TRAIT(src, TRAIT_ARTIFACT_DAMAGE_RECEIVER)
	if(!has_receiver && !attack_source && !damage_attack_context_weakref)
		return amount
	var/mob/living/attacker = GLOB.artifact_secondary_damage ? null : (attack_source || get_damage_attack_context())
	if(attacker && (HAS_TRAIT(attacker, TRAIT_ARTIFACT_WEAKENED) || HAS_TRAIT(attacker, TRAIT_ARTIFACT_GUIDED)))
		var/list/modifiers = list("type" = damage_type, "target" = src, "penalty" = 0, "bonus" = 0)
		SEND_SIGNAL(attacker, COMSIG_ARTIFACT_OUTGOING_DAMAGE, modifiers)
		amount *= (1 - modifiers["penalty"]) * (1 + modifiers["bonus"])
	if(!has_receiver)
		return amount
	var/list/hit = list("damage" = amount, "type" = damage_type, "attacker" = attacker, "bypass_temporary_guard" = artifact_bypass_temporary_guard)
	SEND_SIGNAL(src, COMSIG_ARTIFACT_ADJUST_DAMAGE, hit)
	return max(0, hit["damage"])

/proc/artifact_roll_rarity()
	switch(rand(1, 100))
		if(1 to 42)
			return ARTIFACT_RARITY_COMMON
		if(43 to 67)
			return ARTIFACT_RARITY_UNCOMMON
		if(68 to 83)
			return ARTIFACT_RARITY_RARE
		if(84 to 92)
			return ARTIFACT_RARITY_EPIC
		if(93 to 98)
			return ARTIFACT_RARITY_MYTHIC
		if(99 to 100)
			return ARTIFACT_RARITY_LEGENDARY

/proc/artifact_item_category(item_type)
	if(ispath(item_type, /obj/item/weapon/shield))
		return ARTIFACT_CAT_ARMOR
	if(ispath(item_type, /obj/item/weapon) || ispath(item_type, /obj/item/gun))
		return ARTIFACT_CAT_WEAPON
	if(ispath(item_type, /obj/item/clothing/ring) || ispath(item_type, /obj/item/clothing/neck) || ispath(item_type, /obj/item/clothing/wrists) || ispath(item_type, /obj/item/clothing/head/crown))
		return ARTIFACT_CAT_JEWELRY
	if(ispath(item_type, /obj/item/clothing))
		var/obj/item/clothing/clothing_type = item_type
		if(ispath(item_type, /obj/item/clothing/armor) || ispath(item_type, /obj/item/clothing/head/helmet) || initial(clothing_type.armor_class) > ARMOR_CLASS_NONE)
			return ARTIFACT_CAT_ARMOR
		return ARTIFACT_CAT_CLOTHING
	if(ispath(item_type, /obj/item/toy))
		return ARTIFACT_CAT_TOY
	return ARTIFACT_CAT_MUNDANE

/proc/artifact_effect_catalog(debuffs = FALSE)
	var/static/list/effect_types
	var/static/list/debuff_types
	if(!effect_types)
		effect_types = list()
		debuff_types = list()
		for(var/datum/artifact_effect/entry as anything in subtypesof(/datum/artifact_effect))
			if(initial(entry.abstract))
				continue
			if(ispath(entry, /datum/artifact_debuff))
				debuff_types += entry
			else
				effect_types += entry
	return debuffs ? debuff_types : effect_types

/proc/artifact_available_effects(item_type, pools, debuffs = FALSE)
	var/category = artifact_item_category(item_type)
	var/list/eligible = list()
	for(var/datum/artifact_effect/entry as anything in artifact_effect_catalog(debuffs))
		var/pool = initial(entry.pool_flag)
		if((pool ? (pool & pools) : debuffs) && (initial(entry.allowed_categories) & category))
			eligible += entry
	return eligible

/proc/artifact_available_debuffs(item_type, pools)
	return artifact_available_effects(item_type, pools, TRUE)

/// Returns paths only. Both live components and the constructor roll through this proc.
/proc/artifact_roll_effects(item_type, rarity, pools)
	var/list/available = artifact_available_effects(item_type, pools)
	if(!length(available))
		return null
	var/list/effects = list(pick_n_take(available))
	var/list/debuffs = list()
	var/list/available_debuffs = artifact_available_debuffs(item_type, pools)
	for(var/index in 2 to rarity)
		if(length(available) && prob(ARTIFACT_EXTRA_EFFECT_CHANCE))
			effects += pick_n_take(available)
	for(var/index in 1 to length(effects))
		if(length(available_debuffs) && prob(50))
			debuffs += pick_n_take(available_debuffs)
	return list("effects" = effects, "debuffs" = debuffs)

/proc/artifact_event_description(events, mob/reader)
	var/list/triggers = list()
	if(events & ARTIFACT_WEAR)
		triggers += artifact_localize(reader, "при экипировке", "while equipped")
	if(events & ARTIFACT_HIT)
		triggers += artifact_localize(reader, "при попадании", "on hit")
	if(events & ARTIFACT_HURT)
		triggers += artifact_localize(reader, "при получении урона", "on taking damage")
	if(events & ARTIFACT_USE)
		triggers += artifact_localize(reader, "по кнопке артефакта", "on activation")
	if(events & ARTIFACT_TOUCH)
		triggers += artifact_localize(reader, "при мирном касании", "on peaceful contact")
	if(events & ARTIFACT_MOVE)
		triggers += artifact_localize(reader, "при смене клетки", "on taking a step")
	if(events & ARTIFACT_WHISPER)
		triggers += artifact_localize(reader, "при услышанном шёпоте", "on hearing a whisper")
	if(events & ARTIFACT_SPEECH)
		triggers += artifact_localize(reader, "при речи или шёпоте", "on speech or whispers")
	if(events & ARTIFACT_EMOTE)
		triggers += artifact_localize(reader, "при эмоции", "on emote")
	if(events & ARTIFACT_MISS)
		triggers += artifact_localize(reader, "при промахе", "on a miss")
	if(events & ARTIFACT_AROUSAL)
		triggers += artifact_localize(reader, "при изменении состояния носителя", "when the wearer's state changes")
	if(events & ARTIFACT_ATTACK)
		triggers += artifact_localize(reader, "перед атакой", "before an attack")
	return jointext(triggers, ", ")

/datum/artifact_condition/proc/on_push_throw(datum/source, datum/thrownthing/throwing, spin)
	SIGNAL_HANDLER
	throw_ref = WEAKREF(throwing)
	UnregisterSignal(source, COMSIG_MOVABLE_POST_THROW)

/datum/artifact_condition/proc/on_push_impact(mob/living/target, atom/obstacle, datum/thrownthing/throwing)
	SIGNAL_HANDLER
	if(!IS_WEAKREF_OF(throw_ref, throwing))
		return
	if(obstacle?.density && !ismob(obstacle) && throwing.dist_travelled < throwing.maxrange && artifact_living_target(target))
		artifact_apply_control(target, ARTIFACT_CONTROL_KNOCKDOWN, strength)
	qdel(src)

/datum/artifact_condition/proc/on_mimic_hit(mob/living/target)
	SIGNAL_HANDLER
	if(target.health < last_mimic_health)
		qdel(src)
	else
		last_mimic_health = target.health

/datum/artifact_condition/proc/on_court_step(mob/living/target, atom/old_location, direction, forced)
	SIGNAL_HANDLER
	if(!forced && isturf(target.loc) && old_location != target.loc)
		playsound(target, 'sound/items/servant_bell.ogg', 22, TRUE, -4)

/obj/effect/artifact_aura_light
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/artifact_aura_light/Initialize(mapload, tint)
	. = ..()
	set_light(2, 1, 0.8, l_color = tint, l_on = TRUE)

/datum/stress_event/artifact_mood
	var/list/sources = list()
	var/desc_en

/datum/stress_event/artifact_mood/get_desc(mob/living/user)
	return artifact_localize(user, desc, desc_en)

/proc/artifact_repeat_emote(mob/living/user, key)
	var/previous = GLOB.artifact_repeating_emote
	GLOB.artifact_repeating_emote = TRUE
	user.emote(key, forced = TRUE)
	GLOB.artifact_repeating_emote = previous
