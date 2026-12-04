GLOBAL_VAR_INIT(artifact_crafting_enabled, TRUE)
GLOBAL_VAR_INIT(artifact_loot_enabled, TRUE)
GLOBAL_VAR_INIT(artifact_loot_chance, 1)
GLOBAL_VAR_INIT(artifact_secondary_damage, 0)
GLOBAL_VAR_INIT(artifact_repeating_emote, FALSE)
GLOBAL_VAR_INIT(artifact_repeating_speech, FALSE)
GLOBAL_VAR_INIT(artifact_sharing_sensation, FALSE)
GLOBAL_VAR_INIT(artifact_following, FALSE)

/proc/artifact_localize(mob/reader, russian, english)
	return get_preferred_ui_language(reader) == "ru" ? russian : english

/proc/artifact_roll_ceiling(rarity)
	var/progress = clamp(rarity, ARTIFACT_RARITY_COMMON, ARTIFACT_RARITY_LEGENDARY) / ARTIFACT_RARITY_LEGENDARY
	return round(ARTIFACT_MIN_ROLLED_NUMBER + (ARTIFACT_MAX_ROLLED_NUMBER - ARTIFACT_MIN_ROLLED_NUMBER) * progress ** 2 + 0.5)

/proc/artifact_cooldown_ceiling(rarity)
	var/progress = (artifact_roll_ceiling(rarity) - ARTIFACT_MIN_ROLLED_NUMBER) / (ARTIFACT_MAX_ROLLED_NUMBER - ARTIFACT_MIN_ROLLED_NUMBER)
	return round(ARTIFACT_MIN_ACTIVATION_SECONDS + (ARTIFACT_MAX_ACTIVATION_SECONDS - ARTIFACT_MIN_ACTIVATION_SECONDS) * progress + 0.5)

/// Entries may also specify a legacy preset key and a minimum roll.
/// Localized field labels and domain limits. The generation limit is also bounded by rarity.
/proc/artifact_parameter_catalog()
	var/static/list/parameters = list(
		"duration" = list("Duration (s)", "Длительность (с)", 900),
		"delay" = list("Interval (s)", "Интервал (с)", 900),
		"damage" = list("Damage", "Урон", 1000),
		"burn" = list("Burn damage or healing", "Ожоги", 1000),
		"healing" = list("Healing", "Лечение", 1000),
		"guard" = list("Damage absorbed", "Поглощение урона", 1000),
		"stamina" = list("Stamina", "Выносливость", 1000),
		"health" = list("Maximum health", "Максимальное здоровье", 1000),
		"mana" = list("Mana", "Мана", 1000),
		"penetration" = list("Armor penetration", "Пробитие брони", 100),
		"percent" = list("Modifier (%)", "Изменение (%)", 100),
		"chance" = list("Chance (%)", "Шанс (%)", 100),
		"radius" = list("Radius (tiles)", "Радиус (клетки)", 5),
		"distance" = list("Distance (tiles)", "Дистанция (клетки)", 6),
		"charges" = list("Charges", "Заряды", 1000),
		"bolts" = list("Darts", "Снаряды", 8),
		"stacks" = list("Fire or poison stacks", "Стаки огня или яда", 20),
		"volume" = list("Sound volume", "Громкость", 100),
		"arousal" = list("Sensory intensity", "Интенсивность ощущения", 100),
		"temperature" = list("Temperature change", "Изменение температуры", 5),
		"tick_nutrition" = list("Nutrition per second", "Расход сытости в секунду", 2, "nutrition", 1),
		"tick_damage" = list("Toxin per second per dose", "Токсины в секунду за дозу", 3, "damage", 1),
		"poison_stacks" = list("Maximum venom doses", "Максимум доз яда", 3, "stacks"),
		"poison_seconds" = list("Poison duration (s)", "Длительность отравления (с)", 12, "duration"),
		"control_seconds" = list("Control duration (s)", "Длительность контроля (с)", ARTIFACT_MAX_CONTROL_SECONDS, "duration"),
	)
	return parameters

/proc/artifact_parameter_min(list/definition)
	return length(definition) >= 5 ? definition[5] : ARTIFACT_MIN_ROLLED_NUMBER

/proc/artifact_parameter_value(list/definition, value)
	if(istext(value))
		value = text2num(value)
	if(isnum(value))
		return clamp(round(value + 0.5), artifact_parameter_min(definition), definition[3])

/proc/artifact_parameter_fields(datum/artifact_effect/entry)
	var/names = initial(entry.numeric_fields)
	return names ? splittext(names, " ") : null

/// Keep only fields owned by selected effects. With a rarity, fill missing numbers once.
/proc/artifact_prepare_numbers(list/effects, list/debuffs, list/saved, rarity = 0)
	var/list/numbers = list()
	var/list/catalog = artifact_parameter_catalog()
	var/ceiling = rarity ? artifact_roll_ceiling(rarity) : 0
	for(var/datum/artifact_effect/entry as anything in effects + debuffs)
		var/list/fields = artifact_parameter_fields(entry)
		if(!length(fields))
			continue
		var/id = "[entry]"
		var/list/explicit_numbers = saved?[id]
		var/list/values = list()
		for(var/field in fields)
			var/list/definition = catalog[field]
			var/value
			if(islist(explicit_numbers))
				var/raw = explicit_numbers[field]
				if(isnull(raw) && length(definition) >= 4)
					raw = explicit_numbers[definition[4]]
				value = artifact_parameter_value(definition, raw)
			if(isnull(value) && ceiling)
				value = rand(artifact_parameter_min(definition), min(ceiling, definition[3]))
			if(!isnull(value))
				values[field] = value
		if(length(values))
			numbers[id] = values
	return numbers

/proc/artifact_skill_tier(mob/living/user, skill)
	if(!user)
		return 0
	return clamp(round((GET_MOB_SKILL_VALUE(user, skill) || 0) / SKILL_LEVEL_NOVICE), 0, ARTIFACT_RARITY_LEGENDARY)

/proc/artifact_core_label(mob/reader, label)
	if(label == "Эфирное ядро")
		return artifact_localize(reader, label, "Aether core")
	if(label == "Природный резонанс")
		return artifact_localize(reader, label, "Natural resonance")
	var/prefix = "Ядро из "
	if(findtextEx(label, prefix) == 1)
		return artifact_localize(reader, label, "Core made from [copytext(label, length(prefix) + 1)]")
	return label
