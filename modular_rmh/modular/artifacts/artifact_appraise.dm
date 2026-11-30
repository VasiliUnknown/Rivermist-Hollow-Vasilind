GLOBAL_DATUM_INIT(artifact_job_listener, /datum/artifact_job_listener, new)

/datum/job
	var/appraise_flags = NONE

/datum/job/guild_master_wizard
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/guild_wizard_apprentice
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/guild_wizard
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/advclass/guild_wizard
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/advclass/town_scholar_apprentice/librarian
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/advclass/town_scholar/archivist
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/advclass/town_scholar/explorer
	appraise_flags = APPRAISE_ACADEMIC

/datum/job/advclass/town_scholar/artificer
	appraise_flags = APPRAISE_INVENTOR

/datum/job/advclass/town_scholar_apprentice/artificer
	appraise_flags = APPRAISE_INVENTOR

/datum/job/lord
	appraise_flags = APPRAISE_NOBLE

/datum/job/burgmeister
	appraise_flags = APPRAISE_NOBLE

/datum/job/advclass/burgmeister
	appraise_flags = APPRAISE_NOBLE

/datum/job/councilor
	appraise_flags = APPRAISE_NOBLE

/datum/job/advclass/councilor
	appraise_flags = APPRAISE_NOBLE

/datum/job/advclass/servant/concubine
	appraise_flags = APPRAISE_NOBLE

/datum/job/waterdeep_merchant
	appraise_flags = APPRAISE_NOBLE

/datum/job/waterdeep_guild_assistant
	appraise_flags = APPRAISE_NOBLE

/datum/job/advclass/waterdeep_guild_assistant
	appraise_flags = APPRAISE_NOBLE

/datum/artifact_job_listener/New()
	. = ..()
	RegisterSignal(SSdcs, COMSIG_GLOB_JOB_AFTER_SPAWN, PROC_REF(on_job_spawn))

/datum/artifact_job_listener/proc/on_job_spawn(datum/source, datum/job/job, mob/living/carbon/human/spawned, client/player_client)
	SIGNAL_HANDLER
	if(!istype(spawned) || !job)
		return

	var/flags = job.appraise_flags
	if(!flags && job.title == "Consort")
		flags = APPRAISE_NOBLE
	var/datum/action/cooldown/artifact_appraise/assessment = locate() in spawned.actions
	if(!flags)
		qdel(assessment)
		return
	if(!assessment)
		assessment = new(spawned)
		assessment.localize_button(spawned)
		assessment.appraise_flags = flags
		assessment.Grant(spawned)
	else
		assessment.appraise_flags = flags

/datum/action/cooldown/artifact_appraise
	name = "Изучить артефакт"
	desc = "Оценить скрытые свойства предмета в активной руке."
	check_flags = AB_CHECK_CONSCIOUS
	show_to_observers = FALSE
	cooldown_time = 60 SECONDS
	var/appraise_flags = NONE

/datum/action/cooldown/artifact_appraise/proc/localize_button(mob/user)
	name = artifact_localize(user, "Изучить артефакт", "Appraise artifact")
	desc = artifact_localize(user, "Оценить скрытые свойства предмета в активной руке.", "Study the hidden properties of the item in your active hand.")

/proc/refresh_artifact_action_language(mob/user)
	for(var/datum/action/action as anything in user?.actions)
		if(istype(action, /datum/action/cooldown/artifact_appraise))
			var/datum/action/cooldown/artifact_appraise/assessment = action
			assessment.localize_button(user)
		else if(istype(action, /datum/action/cooldown/artifact_activate))
			var/datum/action/cooldown/artifact_activate/activation = action
			activation.localize_button(user)
		else
			continue
		action.build_all_button_icons(force = TRUE)

/datum/action/cooldown/artifact_appraise/Activate(atom/target)
	if(!isliving(owner) || !appraise_flags)
		return FALSE
	var/mob/living/user = owner
	var/obj/item/item = user.get_active_held_item()
	if(!item)
		to_chat(user, span_warning(artifact_localize(user, "Возьмите предмет в активную руку.", "Hold the item in your active hand.")))
		return FALSE
	if(!do_after(user, 12 SECONDS, target = item, timed_action_flags = IGNORE_SLOWDOWNS, display_over_user = TRUE))
		return FALSE
	if(QDELETED(src) || QDELETED(item) || owner != user || !appraise_flags || !IsAvailable() || user.get_active_held_item() != item)
		return FALSE
	..()
	var/datum/component/artifact/artifact = item.GetComponent(/datum/component/artifact)
	if(!artifact)
		to_chat(user, span_notice(artifact_localize(user, "В [item] не чувствуется артефактного резонанса.", "You sense no artifact resonance in [item].")))
		return TRUE
	artifact.remember_spell_reader(user)
	if(!artifact.identified)
		artifact.identified = TRUE
		artifact.apply_item_visual_mask(artifact.mask_color)
	to_chat(user, artifact.appraisal(appraise_flags, user))
	return TRUE

/datum/component/artifact/proc/appraisal(flags, mob/living/user)
	var/obj/item/item = parent
	var/list/report = list(span_notice("<b>[html_encode(item.name)]</b>"))
	if(flags & APPRAISE_ACADEMIC)
		for(var/datum/artifact_effect/effect as anything in effects)
			report += "[span_notice("<b>[html_encode(effect.localized_name(user))]</b>")] · [artifact_event_description(effect.events, user)]"
			report += effect.localized_description(user)
			if(length(effect.numbers))
				report += effect.appraised_numbers(user)
			if(istype(effect, /datum/artifact_effect/story) && length(settings["story_text"]))
				report += artifact_localize(user, "Запись «[html_encode(settings["story_text"])]».", "Inscription: “[html_encode(settings["story_text"])]”.")
		if(pool_flags & ARTIFACT_POOL_ERP)
			report += erp_appraisal(user)
		if(event_mask & ARTIFACT_USE)
			var/delay = activation_cooldown() / (1 SECONDS)
			report += artifact_localize(user, "Перезарядка ручной активации [delay] с.", "Manual activation recharges in [delay]s.")
		if(length(debuffs))
			report += span_warning("<b>[artifact_localize(user, "Побочные искажения", "Distortions")]</b>")
			for(var/datum/artifact_debuff/debuff as anything in debuffs)
				report += "[span_warning("<b>[html_encode(debuff.localized_name(user))]</b>")] · [artifact_event_description(debuff.events, user)]. [debuff.localized_description(user)]"
				if(length(debuff.numbers))
					report += debuff.appraised_numbers(user)
		else
			report += artifact_localize(user, "Побочных искажений нет.", "There are no distortions.")
	if(flags & APPRAISE_INVENTOR)
		var/core = html_encode(artifact_core_label(user, core_type))
		var/success = 100 - extraction_risk(user)
		report += artifact_localize(user, "Ядро: [core]. Стабильность: [core_stability]%. Выхлоп: [exhaust_level]%.", "Core: [core]. Stability: [core_stability]%. Exhaust: [exhaust_level]%.")
		report += artifact_localize(user, "С вашим навыком ядро уцелеет при извлечении с вероятностью [success]%.", "At your skill level, the core has a [success]% chance to survive extraction.")
		for(var/datum/artifact_effect/effect as anything in effects)
			report += "• [span_notice(effect.localized_summary(user))]."
	if(flags & APPRAISE_NOBLE)
		report += artifact_localize(user, "Редкость: [rarity] из [ARTIFACT_RARITY_LEGENDARY]. Оценка: [estimated_value] монет.", "Rarity: [rarity] of [ARTIFACT_RARITY_LEGENDARY]. Estimated value: [estimated_value] coins.")
		for(var/datum/artifact_effect/effect as anything in effects)
			report += "• [span_notice("<b>[html_encode(effect.localized_name(user))]</b>")] · [effect.localized_summary(user)]."
	if(user)
		report += skill_observations(user)
	return jointext(report, "<br>")

/datum/artifact_effect/proc/appraised_numbers(mob/living/user)
	var/list/catalog = artifact_parameter_catalog()
	var/list/values = list()
	for(var/field in numbers)
		var/list/definition = catalog[field]
		var/amount = field == "charges" ? "[charges]/[numbers[field]]" : "[numbers[field]]"
		values += "[artifact_localize(user, definition[2], definition[1])] [amount]"
	return jointext(values, " · ")

/mob/living/proc/can_work_artifact_bench()
	var/datum/action/cooldown/artifact_appraise/assessment = locate() in actions
	return !!(assessment?.appraise_flags & APPRAISE_INVENTOR)

/datum/component/artifact/proc/skill_observations(mob/living/user, extended = TRUE)
	var/list/observations = list()
	var/reading = artifact_skill_tier(user, /datum/attribute/skill/misc/reading)
	var/mathematics = artifact_skill_tier(user, /datum/attribute/skill/labor/mathematics)
	if(reading >= 2)
		observations += artifact_localize(user, "Чтение: в узоре различимы руны артефакта.", "Reading: you recognize artifact runes in the pattern.")
		if(extended && reading >= 4)
			var/datum/artifact_effect/primary = effects[1]
			if(primary.pool_flag != ARTIFACT_POOL_ERP)
				observations += artifact_localize(user, "Первая руна пробуждается [artifact_event_description(primary.events, user)].", "The first rune wakes [artifact_event_description(primary.events, user)].")
	if(mathematics >= 3)
		var/phase = rarity > 3 ? artifact_localize(user, "многослойный", "multilayered") : artifact_localize(user, "простой", "simple")
		observations += artifact_localize(user, "Математика: резонанс [phase].", "Mathematics: the resonance is [phase].")
		if(extended && mathematics >= 4)
			var/ceiling = artifact_roll_ceiling(rarity)
			observations += artifact_localize(user, "Математика даёт потолок естественного броска [ceiling].", "Mathematics indicates a natural roll ceiling of [ceiling].")
	return observations

/datum/component/artifact/proc/on_artifact_examine(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(isliving(user))
		examine_list += skill_observations(user, extended = FALSE)
		show_skill_insight(user)

/datum/component/artifact/proc/on_artifact_examine_more(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(isliving(user))
		examine_list += skill_observations(user)
		if(artifact_insight_skill(user) >= 3)
			remember_spell_reader(user)
		show_skill_insight(user)

/datum/component/artifact/proc/show_skill_insight(mob/living/user)
	var/obj/item/item = parent
	if(!user.client || QDELETED(item) || !isturf(item.loc) || item.invisibility > user.see_invisible || get_dist(user, item) > ARTIFACT_USE_RANGE)
		return
	var/skill = artifact_insight_skill(user)
	if(skill < 3)
		return
	for(var/datum/artifact_insight/previous as anything in insights)
		if(previous.viewer == user && !previous.intimate)
			qdel(previous)
			break
	var/datum/artifact_insight/glimpse = new(src, user, item, mask_color, skill)
	LAZYADD(insights, glimpse)

/proc/artifact_insight_skill(mob/living/user)
	return min(artifact_skill_tier(user, /datum/attribute/skill/misc/reading), artifact_skill_tier(user, /datum/attribute/skill/labor/mathematics))

/datum/component/artifact/proc/clear_insights()
	var/list/old_insights = insights
	insights = null
	QDEL_LIST(old_insights)

/// A short-lived overlay sent to one client. It never becomes part of the item's appearance.
/datum/artifact_insight
	var/datum/component/artifact/artifact
	var/mob/living/viewer
	var/client/viewing_client
	var/image/glimpse
	var/expiry
	var/intimate

/datum/artifact_insight/New(datum/component/artifact/source, mob/living/reader, atom/item, tint, skill, private_indicator = FALSE, lifetime)
	artifact = source
	viewer = reader
	viewing_client = reader.client
	intimate = private_indicator
	glimpse = isliving(item) ? image(item.appearance, item, layer = FLOAT_LAYER) : image(item.icon, item, item.icon_state, FLOAT_LAYER, item.dir)
	glimpse.filters = filter(type = "outline", size = skill >= 4 ? 2 : 1, color = "[tint]DE")
	glimpse.appearance_flags = RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
	viewing_client.images += glimpse
	RegisterSignal(reader, list(COMSIG_MOB_LOGOUT, COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH), PROC_REF(viewer_lost))
	if(!intimate || lifetime)
		expiry = addtimer(CALLBACK(src, PROC_REF(expire)), lifetime || ((skill >= 4 ? 14 : 9) SECONDS), TIMER_STOPPABLE)

/datum/artifact_insight/proc/viewer_lost()
	SIGNAL_HANDLER
	qdel(src)

/datum/artifact_insight/proc/expire()
	expiry = null
	qdel(src)

/datum/artifact_insight/Destroy()
	deltimer(expiry)
	if(viewer)
		UnregisterSignal(viewer, list(COMSIG_MOB_LOGOUT, COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH))
	viewing_client?.images.Remove(glimpse)
	if(artifact)
		LAZYREMOVE(artifact.insights, src)
	artifact = null
	viewer = null
	viewing_client = null
	glimpse = null
	return ..()
