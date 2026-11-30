/obj/item/artifact_core
	name = "artifact core"
	desc = "A reforged gem that can infuse an item. Use it on a legendary forge or an artificer table."
	icon = 'icons/roguetown/items/gems.dmi'
	icon_state = "diamond_cut"
	w_class = WEIGHT_CLASS_TINY
	var/rarity = ARTIFACT_RARITY_COMMON
	var/core_type = "Эфирное ядро"
	var/stability = 75
	var/exhaust = 25
	var/working = FALSE

/obj/item/artifact_core/examine(mob/user)
	. = ..()
	if(isliving(user))
		var/mob/living/worker = user
		if(worker.can_work_artifact_bench())
			var/core = html_encode(artifact_core_label(user, core_type))
			. += span_notice(artifact_localize(user, "Ядро: [core]. Стабильность: [stability]%. Выхлоп: [exhaust]%.", "Core: [core]. Stability: [stability]%. Exhaust: [exhaust]%."))

/obj/item/artifact_core/get_examine_desc(mob/user)
	return artifact_localize(user, "Перекованный самоцвет для инфузии предмета. Примените его на легендарной кузне или верстаке Изобретателя.", ..())

/obj/machinery/light/fueled/forge/legendary
	name = "legendary forge"
	desc = "An old forge design with a channel for crystallizing magic. A lit forge can reforge a gem with one blacksteel ingot and one silver ingot. Use a core here to infuse a weapon, armor or jewelry."

/obj/machinery/light/fueled/forge/legendary/get_examine_desc(mob/user)
	return artifact_localize(user, "Кузня с желобом для кристаллизации магии. Разожгите её и примените самоцвет, чтобы перековать его с одним слитком чёрной стали и одним слитком серебра. Примените ядро для инфузии оружия, брони или украшения.", ..())

/datum/blueprint_recipe/masonry/legendary_forge
	name = "legendary forge"
	desc = "A masterwork forge that can reforge gems and fuse artifact cores."
	result_type = /obj/machinery/light/fueled/forge/legendary
	required_materials = list(/obj/item/ingot/blacksteel = 2, /obj/item/ingot/silver = 1, /obj/item/natural/stone = 4, /obj/item/ore/coal = 1)
	supports_directions = TRUE
	craftdiff = 5

/obj/machinery/light/fueled/forge/legendary/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/gem) && !user.cmode)
		reforge_gem(user, tool)
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/machinery/light/fueled/forge/legendary/proc/reforge_gem(mob/living/user, obj/item/gem/gem)
	if(!GLOB.artifact_crafting_enabled)
		to_chat(user, span_warning(artifact_localize(user, "Крафт артефактов сейчас отключён.", "Artifact crafting is currently disabled.")))
		return
	if(!on || !artifact_work_access(user, src) || !user.is_holding(gem))
		to_chat(user, span_warning(artifact_localize(user, "Возьмите гем в руку и разожгите легендарную кузню.", "Hold a gem and light the legendary forge.")))
		return
	if(gem.GetComponent(/datum/component/artifact))
		to_chat(user, span_warning(artifact_localize(user, "Перековать можно только обычный гем.", "Only an ordinary gem can be reforged.")))
		return
	if(!artifact_forge_skill(user))
		to_chat(user, span_warning(artifact_localize(user, "Для перековки требуется навык кузнечного дела хотя бы 10.", "Reforging requires at least 10 Blacksmithing skill.")))
		return

	var/obj/item/ingot/blacksteel/blacksteel
	var/obj/item/ingot/silver/silver
	var/list/materials = user.held_items.Copy()
	for(var/obj/item/ingot/material in view(1, src))
		if(isturf(material.loc))
			materials |= material
	for(var/obj/item/ingot/material in materials)
		if(!artifact_material_access(user, src, material))
			continue
		if(!blacksteel && istype(material, /obj/item/ingot/blacksteel))
			blacksteel = material
		else if(!silver && istype(material, /obj/item/ingot/silver))
			silver = material
	if(!blacksteel || !silver)
		to_chat(user, span_warning(artifact_localize(user, "Положите рядом с кузней слитки чёрной стали и серебра.", "Place blacksteel and silver ingots near the forge.")))
		return
	to_chat(user, span_notice(artifact_localize(user, "Вы начинаете перековывать [gem].", "You begin to reforge [gem].")))
	if(!do_after(user, 5 SECONDS, src, interaction_key = "artifact_reforge"))
		return
	if(!GLOB.artifact_crafting_enabled || QDELETED(src) || !on || !artifact_work_access(user, src) || QDELETED(gem) || !user.is_holding(gem) || gem.GetComponent(/datum/component/artifact))
		return
	if(!artifact_material_access(user, src, blacksteel) || !artifact_material_access(user, src, silver))
		to_chat(user, span_warning(artifact_localize(user, "Для завершения перековки нужны оба слитка.", "Both ingots are needed to finish reforging.")))
		return
	var/forge_skill = artifact_forge_skill(user)
	if(!forge_skill)
		return

	var/obj/item/artifact_core/core = new(get_turf(src))
	core.core_type = "Ядро из [gem.name]"
	var/legendary_bonus = forge_skill == ARTIFACT_RARITY_LEGENDARY && gem.quality == GEM_PERFECT && prob(20)
	core.rarity = clamp(gem.quality + legendary_bonus, ARTIFACT_RARITY_COMMON, forge_skill)
	core.stability = clamp(42 + gem.quality * 10 + (gem.is_cut ? 5 : 0) + (forge_skill - 1) * 3, 0, 100)
	core.exhaust = clamp(46 - gem.quality * 5 - (forge_skill - 1) * 2 + (legendary_bonus ? 10 : 0), 0, 100)
	qdel(gem)
	qdel(blacksteel)
	qdel(silver)
	user.put_in_hands(core)
	to_chat(user, span_notice(artifact_localize(user, "Перековка завершена. Вы получили артефактное ядро.", "Reforging complete. You receive an artifact core.")))

/obj/item/artifact_core/interact_with_atom(atom/target, mob/living/user, list/modifiers)
	if(user.cmode || !(istype(target, /obj/machinery/light/fueled/forge/legendary) || istype(target, /obj/machinery/artificer_table)))
		return ..()
	infuse_item(user, target)
	return ITEM_INTERACT_SUCCESS

/obj/item/artifact_core/proc/infuse_item(mob/living/user, obj/machinery/station)
	if(working || !artifact_work_access(user, station) || !user.is_holding(src))
		return
	var/categories = infusion_categories(user, station, TRUE)
	if(!categories)
		return
	var/list/choices = list()
	for(var/obj/item/item in user.held_items)
		if(artifact_can_infuse(user, station, item, categories))
			choices |= item
	for(var/obj/item/item in view(1, station))
		if(isturf(item.loc) && artifact_can_infuse(user, station, item, categories))
			choices |= item
	if(!length(choices))
		to_chat(user, span_warning(artifact_localize(user, "Положите совместимый предмет рядом со станцией или возьмите его во вторую руку.", "Place a compatible item near the station or hold it in your other hand.")))
		return
	working = TRUE
	var/list/options = list()
	for(var/obj/item/item as anything in choices)
		options["[item.name] ([length(options) + 1])"] = item
	var/selection = tgui_input_list(user, artifact_localize(user, "Выберите предмет для инфузии", "Choose an item to infuse"), artifact_localize(user, "Артефактное ядро", "Artifact Core"), options)
	var/obj/item/item = options[selection]
	if(!artifact_material_access(user, station, src) || !user.is_holding(src) || !artifact_can_infuse(user, station, item, infusion_categories(user, station, TRUE)))
		working = FALSE
		return
	if(do_after(user, 5 SECONDS, station, interaction_key = "artifact_infuse") && artifact_material_access(user, station, src) && user.is_holding(src) && artifact_can_infuse(user, station, item, infusion_categories(user, station, TRUE)))
		var/list/settings = list("core_type" = core_type, "stability" = stability, "exhaust" = exhaust)
		var/datum/component/artifact/artifact = item.AddComponent(/datum/component/artifact, rarity, ARTIFACT_POOL_STANDARD, null, null, null, null, TRUE, settings)
		if(artifact)
			to_chat(user, span_notice(artifact_localize(user, "Ядро вплавлено в [item].", "The core has been fused into [item].")))
			qdel(src)
			return
	working = FALSE

/obj/item/artifact_core/proc/infusion_categories(mob/living/user, obj/machinery/station, show_message)
	var/categories = artifact_station_categories(user, station, show_message)
	if(categories == ARTIFACT_CAT_FORGE && artifact_forge_skill(user) < rarity)
		if(show_message)
			to_chat(user, span_warning(artifact_localize(user, "Для ядра редкости [rarity] требуется кузнечное дело [rarity * SKILL_LEVEL_NOVICE].", "A rank [rarity] core requires [rarity * SKILL_LEVEL_NOVICE] Blacksmithing skill.")))
		return NONE
	return categories

/proc/artifact_forge_skill(mob/living/user)
	return artifact_skill_tier(user, /datum/attribute/skill/craft/blacksmithing)

/obj/machinery/artificer_table/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_PARENT_EXAMINE, PROC_REF(artifact_bench_examine))

/obj/machinery/artificer_table/proc/artifact_bench_examine(datum/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	if(isliving(user))
		var/mob/living/worker = user
		if(worker.can_work_artifact_bench())
			examine_list += span_notice(artifact_localize(user, "Используйте ядро для инкрустации одежды, игрушки или обычного предмета. ПКМ по верстаку артефактом в руке извлекает ядро.", "Use a core here to infuse clothing, a toy, or an ordinary item. Right-click the table with a held artifact to extract its core. Extraction requires Engineering skill."))

/datum/component/artifact
	var/extraction_in_progress = FALSE

/datum/component/artifact/proc/extract_core(mob/living/user, obj/machinery/artificer_table/station)
	var/obj/item/item = parent
	if(extraction_in_progress || !artifact_work_access(user, station) || !user.is_holding(item) || !artifact_station_categories(user, station, TRUE))
		return
	if(!artifact_skill_tier(user, /datum/attribute/skill/craft/engineering))
		to_chat(user, span_warning(artifact_localize(user, "Для извлечения требуется навык инженерии хотя бы 10.", "Extraction requires at least 10 Engineering skill.")))
		return
	extraction_in_progress = TRUE
	var/risk = extraction_risk(user)
	var/confirm = artifact_localize(user, "Извлечь", "Extract")
	var/cancel = artifact_localize(user, "Отмена", "Cancel")
	var/message = artifact_localize(user, "Предмет потеряет все свойства и искажения. Риск разрушить ядро: [risk]%. Уцелевшее ядро сохранит редкость, тип, стабильность и выхлоп. При новой инфузии свойства и искажения выпадут заново.", "The item will lose all effects and distortions. The core has a [risk]% chance to break. A surviving core keeps its rarity, type, stability, and exhaust. Infusing another item rolls new effects and distortions.")
	var/choice = tgui_alert(user, message, artifact_localize(user, "Извлечение ядра", "Extract Core"), list(confirm, cancel))
	if(choice == confirm && can_extract(user, item, station))
		if(do_after(user, 6 SECONDS, station, interaction_key = "artifact_extract") && can_extract(user, item, station))
			var/final_risk = extraction_risk(user)
			if(final_risk > risk)
				extraction_in_progress = FALSE
				to_chat(user, span_warning(artifact_localize(user, "Риск вырос до [final_risk]%. Запустите извлечение заново, чтобы подтвердить новый риск.", "The risk increased to [final_risk]%. Start extraction again to confirm the new risk.")))
				return
			if(prob(final_risk))
				to_chat(user, span_warning(artifact_localize(user, "Ядро рассыпается. Предмет теряет артефактные свойства.", "The core crumbles. The item loses its artifact properties.")))
			else
				var/obj/item/artifact_core/core = new(get_turf(station))
				core.rarity = rarity
				core.core_type = core_type
				core.stability = core_stability
				core.exhaust = exhaust_level
				user.put_in_hands(core)
				to_chat(user, span_notice(artifact_localize(user, "Ядро извлечено, предмет утратил артефактные свойства.", "You extract the core. The item loses its artifact properties.")))
			qdel(src)
			return
	extraction_in_progress = FALSE

/datum/component/artifact/proc/can_extract(mob/living/user, obj/item/item, obj/machinery/artificer_table/station)
	return !QDELETED(src) && !QDELETED(item) && wearer == user && user.is_holding(item) && artifact_work_access(user, station) && artifact_station_categories(user, station) && artifact_skill_tier(user, /datum/attribute/skill/craft/engineering)

/proc/artifact_station_categories(mob/living/user, obj/machinery/station, show_message = FALSE)
	if(!GLOB.artifact_crafting_enabled || QDELETED(station))
		if(show_message)
			to_chat(user, span_warning(artifact_localize(user, "Крафт артефактов сейчас отключён.", "Artifact crafting is currently disabled.")))
		return NONE
	if(istype(station, /obj/machinery/light/fueled/forge/legendary))
		var/obj/machinery/light/fueled/forge/legendary/forge = station
		if(forge.on)
			return ARTIFACT_CAT_FORGE
		if(show_message)
			to_chat(user, span_warning(artifact_localize(user, "Разожгите легендарную кузню.", "Light the legendary forge.")))
		return NONE
	if(istype(station, /obj/machinery/artificer_table) && user.can_work_artifact_bench())
		return ARTIFACT_CAT_BENCH
	if(show_message)
		to_chat(user, span_warning(artifact_localize(user, "Для операций с ядрами за верстаком нужна подготовка Изобретателя.", "Working with cores at the table requires the Artificer appraisal ability.")))
	return NONE

/proc/artifact_work_access(mob/living/user, atom/station)
	return !QDELETED(user) && !QDELETED(station) && user.stat == CONSCIOUS && !user.cmode && user.Adjacent(station) && !HAS_TRAIT(user, TRAIT_HANDS_BLOCKED)

/proc/artifact_material_access(mob/living/user, atom/station, obj/item/item)
	if(QDELETED(item) || !artifact_work_access(user, station))
		return FALSE
	return user.is_holding(item) || (isturf(item.loc) && user.Adjacent(item) && station.Adjacent(item))

/proc/artifact_can_infuse(mob/living/user, atom/station, obj/item/item, categories)
	return categories && artifact_material_access(user, station, item) && !istype(item, /obj/item/artifact_core) && !item.GetComponent(/datum/component/artifact) && (artifact_item_category(item.type) & categories)

/// One roll for each eligible item produced by a loot table.
/proc/maybe_generate_loot_artifact(atom/movable/spawned)
	if(!GLOB.artifact_loot_enabled || !isitem(spawned) || istype(spawned, /obj/item/artifact_core))
		return
	var/chance = clamp(GLOB.artifact_loot_chance, 0.5, 1.5)
	if(rand(1, 10000) > round(chance * 100))
		return
	var/obj/item/item = spawned
	if(item.GetComponent(/datum/component/artifact))
		return
	var/rarity = artifact_roll_rarity()
	var/list/settings = list("core_type" = "Природный резонанс", "stability" = rand(58, 90), "exhaust" = rand(10, 35) + rarity * 3)
	item.AddComponent(/datum/component/artifact, rarity, ARTIFACT_POOL_STANDARD, null, null, null, null, TRUE, settings)
