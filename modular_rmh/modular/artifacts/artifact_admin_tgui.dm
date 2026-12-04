/client/proc/open_artifact_constructor()
	set name = "Artifact Constructor"
	set category = "Admin.Events"
	set popup_menu = FALSE
	set desc = "Configure an artifact on an existing item or spawn one from a preset."

	if(!check_rights_for(src, R_ADMIN) || !mob)
		return
	var/datum/artifact_constructor/constructor = new(src, mob.get_active_held_item())
	constructor.ui_interact(mob)

/datum/artifact_constructor
	var/owner_ckey
	var/datum/weakref/target_ref
	var/item_type = /obj/item/toy
	var/rarity = ARTIFACT_RARITY_COMMON
	var/pools = ARTIFACT_POOL_STANDARD
	var/mask = ARTIFACT_MASK_NONE
	var/tint
	var/list/effects = list()
	var/list/debuffs = list()
	var/list/settings
	var/status
	var/error = FALSE
	var/datum/artifact_visual_pulse/visual_preview

/datum/artifact_constructor/New(client/admin, obj/item/selected)
	. = ..()
	owner_ckey = admin.ckey
	settings = artifact_settings()
	load_artifact_presets()
	if(!QDELETED(selected))
		select_item(selected)
	if(!length(effects))
		randomize(admin.mob)

/datum/artifact_constructor/Destroy()
	SStgui.close_uis(src)
	QDEL_NULL(visual_preview)
	target_ref = null
	return ..()

/datum/artifact_constructor/proc/can_access(mob/user)
	return user?.client && user.ckey == owner_ckey && check_rights_for(user.client, R_ADMIN)

/datum/artifact_constructor/ui_state(mob/user)
	return GLOB.always_state

/datum/artifact_constructor/ui_status(mob/user, datum/ui_state/state)
	return can_access(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/artifact_constructor/ui_interact(mob/user, datum/tgui/ui)
	if(!can_access(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ArtifactConstructor", artifact_localize(user, "Конструктор артефактов", "Artifact Constructor"))
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/artifact_constructor/ui_close(mob/user)
	. = ..()
	if(!QDELETED(src))
		qdel(src)

/datum/artifact_constructor/ui_static_data(mob/user)
	if(!can_access(user))
		return list()
	var/list/effect_data = list()
	var/list/debuff_data = list()
	for(var/datum/artifact_effect/effect as anything in artifact_effect_catalog())
		effect_data += list(artifact_catalog_option(effect, user))
	for(var/datum/artifact_debuff/debuff as anything in artifact_effect_catalog(TRUE))
		debuff_data += list(artifact_catalog_option(debuff, user))
	return list(
		"language" = get_preferred_ui_language(user),
		"effectCatalog" = effect_data,
		"debuffCatalog" = debuff_data,
		"storyEffect" = "[/datum/artifact_effect/story]",
		"morphEffect" = "[/datum/artifact_effect/erp_gender_morph]",
		"whisperEffect" = "[/datum/artifact_effect/erp/whisper]",
		"growthEffects" = list("[/datum/artifact_effect/erp/body/breasts]", "[/datum/artifact_effect/erp/body/belly]", "[/datum/artifact_effect/erp/body/butt]"),
		"heightEffect" = "[/datum/artifact_effect/erp/body/tall]",
		"heightLimits" = list(ARTIFACT_MIN_HEIGHT, ARTIFACT_MAX_HEIGHT),
		"growthLimit" = ARTIFACT_MAX_BREASTS_SIZE,
		"cooldownLimits" = list(ARTIFACT_MIN_ACTIVATION_SECONDS, ARTIFACT_MAX_ACTIVATION_SECONDS),
		"organLimits" = list("chest" = list(MIN_BREASTS_SIZE, ARTIFACT_MAX_BREASTS_SIZE), "belly" = list(MIN_BELLY_SIZE, ARTIFACT_MAX_BELLY_SIZE), "butt" = list(MIN_BUTT_SIZE, ARTIFACT_MAX_BUTT_SIZE)),
	)

/proc/artifact_catalog_option(datum/artifact_effect/entry, mob/user)
	var/tag = replacetext(replacetext("[entry]", "/datum/artifact_effect/", ""), "/datum/artifact_debuff/", "")
	return list(
		"id" = "[entry]",
		"name" = artifact_localize(user, initial(entry.name), initial(entry.name_en) || initial(entry.name)),
		"alternateName" = artifact_localize(user, initial(entry.name_en), initial(entry.name)),
		"desc" = artifact_localize(user, initial(entry.desc), initial(entry.desc_en) || initial(entry.desc)),
		"trigger" = artifact_event_description(initial(entry.events), user),
		"tag" = tag,
		"pool" = initial(entry.pool_flag),
		"categories" = initial(entry.allowed_categories),
	)

/datum/artifact_constructor/ui_data(mob/user)
	if(!can_access(user))
		return list()
	var/obj/item/item = target_ref?.resolve()
	var/list/saved = list()
	for(var/preset_name in GLOB.artifact_saved_presets)
		var/list/design = GLOB.artifact_saved_presets[preset_name]
		saved += list(list(
			"name" = preset_name,
			"itemType" = "[design["item_type"]]",
			"rarity" = design["rarity"],
			"canApply" = item && artifact_valid_selection(item.type, design["rarity"], design["pool_flags"], design["effects"], design["debuffs"]),
		))
	var/list/data = artifact_serialize_design(current_design())
	data["category"] = artifact_item_category(item_type)
	data["targetName"] = item?.name
	data["targetType"] = item ? "[item.type]" : null
	data["canApply"] = item && artifact_valid_selection(item.type, rarity, pools, effects, debuffs)
	data["canSpawn"] = check_rights_for(user.client, R_SPAWN)
	data["valid"] = artifact_valid_selection(item_type, rarity, pools, effects, debuffs)
	data["presets"] = saved
	data["presetsReadable"] = GLOB.artifact_presets_readable
	data["craftingEnabled"] = GLOB.artifact_crafting_enabled
	data["lootEnabled"] = GLOB.artifact_loot_enabled
	data["lootChance"] = GLOB.artifact_loot_chance
	data["autoCooldownMax"] = artifact_cooldown_ceiling(rarity)
	data["rollCeiling"] = artifact_roll_ceiling(rarity)
	data["effectNumbers"] = number_controls(user, data["rollCeiling"])
	var/datum/artifact_effect/theme = length(effects) ? effects[1] : null
	var/datum/artifact_effect/activation_theme = get_activation_theme()
	data["autoMask"] = artifact_resolve_mask(ARTIFACT_MASK_AUTO, theme ? initial(theme.pool_flag) : pools, theme ? initial(theme.mask_hint) : null)
	data["autoActivation"] = artifact_resolve_activation(ARTIFACT_ACT_AUTO, activation_theme ? initial(activation_theme.pool_flag) : pools, activation_theme ? initial(activation_theme.activation_hint) : null)
	data["status"] = status
	data["error"] = error
	return data

/datum/artifact_constructor/proc/number_controls(mob/user, ceiling)
	var/list/results = list()
	var/list/catalog = artifact_parameter_catalog()
	var/list/all_numbers = settings["effect_numbers"]
	for(var/datum/artifact_effect/entry as anything in effects + debuffs)
		var/list/fields = artifact_parameter_fields(entry)
		if(!length(fields))
			continue
		var/id = "[entry]"
		var/list/current = all_numbers[id]
		var/list/controls = list()
		for(var/field in fields)
			var/list/info = catalog[field]
			controls += list(list("id" = field, "label" = artifact_localize(user, info[2], info[1]), "min" = artifact_parameter_min(info), "max" = info[3], "rollMax" = min(ceiling, info[3]), "value" = current?[field]))
		results += list(list("id" = id, "name" = artifact_localize(user, initial(entry.name), initial(entry.name_en) || initial(entry.name)), "fields" = controls))
	return results

/datum/artifact_constructor/proc/current_design()
	return artifact_make_design(item_type, rarity, pools, mask, tint, effects, debuffs, settings)

/datum/artifact_constructor/proc/load_design(list/design)
	item_type = design["item_type"]
	rarity = design["rarity"]
	pools = design["pool_flags"]
	mask = design["visual_mask"]
	tint = design["mask_color"]
	var/list/saved_effects = design["effects"]
	var/list/saved_debuffs = design["debuffs"]
	effects = saved_effects.Copy()
	debuffs = saved_debuffs.Copy()
	settings = artifact_settings(design["settings"])

/datum/artifact_constructor/proc/select_item(obj/item/item)
	QDEL_NULL(visual_preview)
	target_ref = WEAKREF(item)
	var/datum/component/artifact/artifact = item.GetComponent(/datum/component/artifact)
	if(artifact)
		load_design(artifact.export_design())
	else
		item_type = item.type
		prune_selection()

/datum/artifact_constructor/proc/prune_selection()
	effects &= artifact_available_effects(item_type, pools)
	debuffs &= artifact_available_debuffs(item_type, pools)
	if(length(effects) > rarity)
		effects.Cut(rarity + 1)
	if(length(debuffs) > rarity)
		debuffs.Cut(rarity + 1)

/datum/artifact_constructor/proc/set_status(message, failed = FALSE)
	status = message
	error = failed
	return TRUE

/datum/artifact_constructor/proc/randomize(mob/user)
	var/list/rolled = artifact_roll_effects(item_type, rarity, pools)
	if(!rolled)
		return set_status(artifact_localize(user, "В выбранных пулах нет совместимых свойств.", "There are no compatible effects in the selected pools."), TRUE)
	effects = rolled["effects"]
	debuffs = rolled["debuffs"]
	settings["effect_numbers"] = artifact_prepare_numbers(effects, debuffs, null, rarity)
	return set_status(artifact_localize(user, "Свойства и побочные эффекты выбраны случайно.", "Effects and distortions were rolled."))

/datum/artifact_constructor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	if(!can_access(user))
		return FALSE
	status = null
	error = FALSE

	switch(action)
		if("use_held")
			var/obj/item/held = user.get_active_held_item()
			if(QDELETED(held))
				return set_status(artifact_localize(user, "Активная рука пуста.", "Your active hand is empty."), TRUE)
			select_item(held)
			return TRUE
		if("choose_target")
			var/list/nearby = list()
			for(var/obj/item/item in view(2, user))
				if(isturf(item.loc))
					nearby["[item.name] №[length(nearby) + 1]"] = item
			if(!length(nearby))
				return set_status(artifact_localize(user, "В двух клетках от вас нет предметов на земле.", "There are no items on the ground within two tiles."), TRUE)
			var/choice = tgui_input_list(user, artifact_localize(user, "Выберите предмет рядом", "Choose a nearby item"), artifact_localize(user, "Цель артефакта", "Artifact Target"), nearby)
			if(QDELETED(src) || !can_access(user))
				return FALSE
			var/obj/item/selected = nearby[choice]
			if(QDELETED(selected) || !isturf(selected.loc) || !(selected in view(2, user)))
				return FALSE
			select_item(selected)
			return TRUE
		if("set_type")
			var/path_text = artifact_limited_text(params["value"], 512)
			var/path = text2path(path_text)
			if(!ispath(path, /obj/item))
				return set_status(artifact_localize(user, "Введите существующий путь /obj/item/…", "Enter an existing /obj/item/… path."), TRUE)
			item_type = path
			prune_selection()
			return TRUE
		if("set_rarity")
			rarity = artifact_number(params["value"], rarity, ARTIFACT_RARITY_COMMON, ARTIFACT_RARITY_LEGENDARY)
			prune_selection()
			return TRUE
		if("set_mask")
			mask = artifact_normalize_mask(params["value"])
			return TRUE
		if("roll_mask")
			mask = pick(ARTIFACT_MASK_DIRTY, ARTIFACT_MASK_GLOW, ARTIFACT_MASK_DISTORT, ARTIFACT_MASK_BRIGHT, ARTIFACT_MASK_EMBER, ARTIFACT_MASK_RUNE, ARTIFACT_MASK_LEGACY_PULSE, ARTIFACT_MASK_OBJECT_AURA)
			return TRUE
		if("preview_mask")
			return preview_mask(user)
		if("preview_activation")
			return preview_activation(user)
		if("set_color")
			var/color = artifact_color(params["value"])
			if(!color && params["value"] != "")
				return set_status(artifact_localize(user, "Цвет должен быть в формате #RRGGBB.", "Enter the color as #RRGGBB."), TRUE)
			tint = color
			return TRUE
		if("toggle_pool")
			var/pool = artifact_number(params["pool"], 0, 0, ARTIFACT_POOL_ALL)
			if(!(pool in list(ARTIFACT_POOL_COMBAT, ARTIFACT_POOL_UTILITY, ARTIFACT_POOL_CHAOS, ARTIFACT_POOL_ERP)))
				return FALSE
			pools ^= pool
			prune_selection()
			return TRUE
		if("set_setting")
			var/key = params["key"]
			if(!istext(key) || !(key in list("story_text", "whisper_word", "chest_size", "belly_size", "butt_size", "growth", "height", "activation_style", "spell_visibility", "cooldown_seconds")))
				return FALSE
			settings[key] = params["value"]
			settings = artifact_settings(settings)
			return TRUE
		if("set_effect_number")
			var/id = params["id"]
			var/field = params["field"]
			if(!istext(id) || !istext(field))
				return FALSE
			var/datum/artifact_effect/entry = text2path(id)
			if(!(entry in effects) && !(entry in debuffs))
				return FALSE
			var/list/fields = artifact_parameter_fields(entry)
			if(!(field in fields))
				return FALSE
			var/list/all_numbers = settings["effect_numbers"]
			var/list/values = all_numbers[id] || list()
			var/list/catalog = artifact_parameter_catalog()
			var/amount = artifact_parameter_value(catalog[field], params["value"])
			if(isnull(amount))
				values -= field
			else
				values[field] = amount
			all_numbers[id] = values
			return TRUE
		if("roll_effect_numbers")
			settings["effect_numbers"] = artifact_prepare_numbers(effects, debuffs, null, rarity)
			return TRUE
		if("add_effect", "remove_effect")
			return edit_selection(action == "add_effect", effects, artifact_available_effects(item_type, pools), params["id"])
		if("add_debuff", "remove_debuff")
			return edit_selection(action == "add_debuff", debuffs, artifact_available_debuffs(item_type, pools), params["id"])
		if("randomize")
			return randomize(user)
		if("set_crafting")
			var/enabled = artifact_number(params["enabled"], null, 0, 1)
			if(isnull(enabled))
				return FALSE
			GLOB.artifact_crafting_enabled = enabled
			log_admin("[key_name(user)] set artifact crafting to [GLOB.artifact_crafting_enabled].")
			return TRUE
		if("set_loot")
			var/enabled = artifact_number(params["enabled"], null, 0, 1)
			if(isnull(enabled))
				return FALSE
			GLOB.artifact_loot_enabled = enabled
			log_admin("[key_name(user)] set artifact loot to [GLOB.artifact_loot_enabled].")
			return TRUE
		if("set_loot_chance")
			var/value = text2num(replacetext("[params["value"]]", ",", "."))
			if(!isnum(value))
				return FALSE
			GLOB.artifact_loot_chance = clamp(round(value, 0.01), 0.5, 1.5)
			log_admin("[key_name(user)] set artifact loot chance to [GLOB.artifact_loot_chance]%.")
			return TRUE
		if("save_preset")
			var/preset_name = artifact_preset_name(params["name"])
			var/list/design = current_design()
			if(!save_artifact_preset(preset_name, design))
				return set_status(artifact_localize(user, "Не удалось сохранить пресет. Проверьте имя, число свойств и файл пресетов.", "Could not save the preset. Check its name, effect count and the preset file."), TRUE)
			log_admin("[key_name(user)] saved artifact preset [preset_name].")
			return set_status(artifact_localize(user, "Пресет «[preset_name]» сохранён.", "Preset “[preset_name]” saved."))
		if("load_preset", "delete_preset", "apply_preset", "spawn_preset")
			var/preset_name = artifact_preset_name(params["name"])
			var/list/design = GLOB.artifact_saved_presets[preset_name]
			if(!design)
				return set_status(artifact_localize(user, "Пресет больше недоступен.", "That preset is no longer available."), TRUE)
			if(action == "load_preset")
				load_design(design)
				return set_status(artifact_localize(user, "Пресет «[preset_name]» загружен.", "Preset “[preset_name]” loaded."))
			if(action == "delete_preset")
				if(!delete_artifact_preset(preset_name))
					return set_status(artifact_localize(user, "Удалить пресет из файла не удалось.", "Could not remove the preset from the file."), TRUE)
				log_admin("[key_name(user)] deleted artifact preset [preset_name].")
				return set_status(artifact_localize(user, "Пресет «[preset_name]» удалён.", "Preset “[preset_name]” deleted."))
			return apply_or_spawn(user, design, action == "spawn_preset")
		if("apply", "spawn")
			return apply_or_spawn(user, current_design(), action == "spawn")
	return FALSE

/datum/artifact_constructor/proc/edit_selection(adding, list/selection, list/eligible, raw_id)
	if(!istext(raw_id))
		return FALSE
	var/path = text2path(raw_id)
	if(!(path in eligible))
		return FALSE
	if(adding)
		if(length(selection) >= rarity || (path in selection))
			return FALSE
		selection += path
	else
		if(!(path in selection))
			return FALSE
		selection -= path
	return TRUE

/datum/artifact_constructor/proc/get_activation_theme()
	for(var/datum/artifact_effect/entry as anything in effects)
		if(initial(entry.events) & ARTIFACT_USE)
			return entry
	return length(effects) ? effects[1] : null

/datum/artifact_constructor/proc/preview_mask(mob/user)
	QDEL_NULL(visual_preview)
	var/obj/item/item = target_ref?.resolve()
	if(QDELETED(item) || !(item.loc == user || (isturf(item.loc) && (item in view(ARTIFACT_USE_RANGE, user)))))
		return set_status(artifact_localize(user, "Выберите предмет из руки или рядом для просмотра маски.", "Choose a held or nearby item to preview the mask."), TRUE)
	var/datum/artifact_effect/theme = length(effects) ? effects[1] : null
	var/mode = artifact_resolve_mask(mask, theme ? initial(theme.pool_flag) : pools, theme ? initial(theme.mask_hint) : null)
	var/ink = tint || (theme ? initial(theme.effect_color) : "#FFFFFF")
	var/image/sample = image(loc = item)
	sample.appearance = item.appearance
	sample.override = TRUE
	sample.filters = null
	var/list/filter_data = artifact_mask_filter(mode, ink, TRUE, item.icon)
	if(filter_data)
		sample.filters = list(filter(arglist(filter_data)))
	visual_preview = new(item, 3 SECONDS, null, item)
	visual_preview.show_private(sample, list(user.client))
	return set_status(artifact_localize(user, "Маска показана вам на три секунды.", "The mask is shown to you for three seconds."))

/datum/artifact_constructor/proc/preview_activation(mob/user)
	QDEL_NULL(visual_preview)
	var/datum/artifact_effect/theme = get_activation_theme()
	var/style = artifact_resolve_activation(settings["activation_style"], theme ? initial(theme.pool_flag) : pools, theme ? initial(theme.activation_hint) : null)
	var/list/pattern = artifact_activation_pattern(style)
	if(!pattern)
		return set_status(artifact_localize(user, "Анимация активации отключена.", "The activation animation is turned off."))
	var/obj/item/item = target_ref?.resolve()
	var/atom/anchor = user
	if(!QDELETED(item) && isturf(item.loc) && (item in view(ARTIFACT_USE_RANGE, user)))
		anchor = item
	visual_preview = new(anchor, pattern[3], null, item)
	var/image/sample = visual_preview.make_image(pattern[1], pattern[2], artifact_visual_intensity(TRUE))
	visual_preview.show_private(sample, list(user.client))
	return set_status(artifact_localize(user, "Анимация показана только вам.", "The animation is shown only to you."))

/datum/artifact_constructor/proc/apply_or_spawn(mob/user, list/design, spawn_item)
	if(spawn_item)
		if(!check_rights_for(user.client, R_SPAWN))
			return set_status(artifact_localize(user, "У вашей роли отсутствует право на создание предметов.", "Your admin role does not have permission to spawn items."), TRUE)
		var/obj/item/spawned = artifact_spawn_design(get_turf(user), design)
		if(!spawned)
			return set_status(artifact_localize(user, "Предмет не создан. Проверьте путь и выбранные эффекты.", "The item could not be spawned. Check its path and selected effects."), TRUE)
		target_ref = WEAKREF(spawned)
		log_admin("[key_name(user)] spawned artifact [spawned.type] at [AREACOORD(spawned)] with [design["rarity"]] effects.")
		message_admins("[key_name_admin(user)] spawned artifact [spawned] at [AREACOORD(spawned)].")
		return set_status(artifact_localize(user, "Создан предмет «[spawned.name]».", "Spawned “[spawned.name]”."))
	var/obj/item/selected = target_ref?.resolve()
	if(QDELETED(selected) || !artifact_apply_design(selected, design))
		return set_status(artifact_localize(user, "Выберите существующую цель с совместимыми эффектами.", "Choose an existing target compatible with the selected effects."), TRUE)
	log_admin("[key_name(user)] configured artifact [selected.type] at [AREACOORD(selected)] with [design["rarity"]] effects.")
	message_admins("[key_name_admin(user)] configured artifact [selected] at [AREACOORD(selected)].")
	return set_status(artifact_localize(user, "Свойства применены к предмету «[selected.name]».", "Applied the effects to “[selected.name]”."))
