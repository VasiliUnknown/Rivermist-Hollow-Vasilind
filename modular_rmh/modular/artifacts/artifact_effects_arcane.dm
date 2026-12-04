// Artifact-scale versions of common fantasy spells.

/datum/artifact_effect/arcane
	events = ARTIFACT_USE
	pool_flag = ARTIFACT_POOL_COMBAT

/datum/artifact_effect/arcane/missile
	numeric_fields = "bolts damage"
	abstract = FALSE
	name = "Мистический снаряд"
	summary = "Поражает выбранную цель силовым залпом"
	desc = "Выпускает залп по видимой цели с убывающим уроном снарядов. До модификаторов суммарный урон попаданий ограничен 220% базового."
	name_en = "Magic Missile"
	summary_en = "Hits the chosen target with a volley of force"
	desc_en = "Fires a volley of weakening darts at a visible target. The combined damage of landed darts is capped at 220% of base damage before modifiers."
	effect_color = "#83BDFA"
	mask_hint = ARTIFACT_MASK_GLOW
	activation_hint = ARTIFACT_ACT_MISSILE
	aimed = TRUE
	automatic_spell_visual = FALSE

/datum/artifact_effect/arcane/missile/on_trigger(event, mob/living/user, mob/living/target)
	if(!arcane_target(user, target))
		return FALSE
	var/darts = number("bolts")
	var/base_damage = number("damage")
	var/max_total = base_damage * 2.2
	var/dealt_total = 0
	var/landed = FALSE
	var/fired_darts = 0
	for(var/index in 1 to darts)
		if(!artifact_living_target(target) || dealt_total >= max_total)
			break
		var/step_damage = max(1, round(base_damage * (1 - (index - 1) * 0.2), 0.1))
		step_damage = min(step_damage, max_total - dealt_total)
		fired_darts++
		if(artifact_deal_damage(target, step_damage))
			dealt_total += step_damage
			landed = TRUE
	if(landed)
		note_activation_recipient(target)
		play_spell_visual(type, user, target, count = fired_darts)
	return landed

/datum/artifact_effect/arcane/shield
	numeric_fields = "duration guard"
	abstract = FALSE
	name = "Магический щит"
	summary = "Поглощает урон, пока заряжен барьер"
	desc = "Создаёт дымчатый барьер. Он исчезает, когда кончается время или исчерпан запас поглощения."
	name_en = "Arcane Shield"
	summary_en = "Absorbs damage while its barrier lasts"
	desc_en = "Raises a misty barrier until its duration or absorption reserve runs out."
	effect_color = "#96D9EA"
	pool_flag = ARTIFACT_POOL_UTILITY
	mask_hint = ARTIFACT_MASK_OBJECT_AURA
	activation_hint = ARTIFACT_ACT_SHIELD
	automatic_spell_visual = FALSE
	spell_visual_condition = "arcane_ward"

/datum/artifact_effect/arcane/shield/on_trigger(event, mob/living/user)
	return add_condition(user, "arcane_ward", duration(), number("guard"))

/datum/artifact_effect/arcane/burning_hands
	numeric_fields = "radius damage stacks"
	abstract = FALSE
	name = "Огненные руки"
	summary = "Обжигает и поджигает существ перед носителем"
	desc = "Выпускает конус пламени по направлению взгляда. Ближайшие цели получают ожоги и могут загореться."
	name_en = "Burning Hands"
	summary_en = "Burns creatures in front of the wearer"
	desc_en = "Sends a cone of flame in the direction you face. Nearby creatures burn and can catch fire."
	effect_color = "#F38149"
	mask_hint = ARTIFACT_MASK_EMBER
	activation_hint = ARTIFACT_ACT_FLASH
	automatic_spell_visual = FALSE

/datum/artifact_effect/arcane/burning_hands/on_trigger(event, mob/living/user)
	var/radius = number("radius")
	var/list/forward = list(user.dir, turn(user.dir, 45), turn(user.dir, -45))
	var/affected = FALSE
	for(var/mob/living/victim in view(radius, user))
		if(!(get_dir(user, victim) in forward) || !arcane_target(user, victim))
			continue
		var/did_damage = artifact_deal_damage(victim, number("damage"), BURN)
		if(artifact_living_target(victim))
			victim.adjust_fire_stacks(number("stacks"))
			victim.IgniteMob()
		if(did_damage || victim.on_fire)
			note_activation_recipient(victim)
			affected = TRUE
	if(affected)
		play_spell_visual(type, user, user)
	return affected

/datum/artifact_effect/arcane/misty_step
	numeric_fields = "distance"
	abstract = FALSE
	name = "Туманный шаг"
	summary = "Переносит владельца вперёд в дымке"
	desc = "Перемещает вас на несколько свободных клеток по направлению взгляда. Преграды и закрытые для перемещения места останавливают шаг."
	name_en = "Misty Step"
	summary_en = "Blinks the wearer forward in mist"
	desc_en = "Moves you several clear tiles in the direction you face. Obstacles and restricted areas stop the step."
	effect_color = "#BACAD9"
	pool_flag = ARTIFACT_POOL_UTILITY
	mask_hint = ARTIFACT_MASK_DISTORT
	activation_hint = ARTIFACT_ACT_MIST

/datum/artifact_effect/arcane/misty_step/on_trigger(event, mob/living/user)
	if(!artifact_shift_eligible(user))
		return FALSE
	var/turf/origin = get_turf(user)
	var/distance = number("distance")
	var/turf/destination = artifact_shift_destination(user, user.dir, distance, view(distance, user))
	if(!destination || !artifact_execute_shift(user, destination))
		return FALSE
	if(!user.invisibility && user.alpha >= 200)
		note_activation_recipient(origin)
	return TRUE

/datum/artifact_effect/arcane/hex
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Сглаз"
	summary = "Ослабляет атаки выбранной цели"
	desc = "Временно ослабляет атаки выбранной цели. Порчу можно снять очищением."
	name_en = "Hex"
	summary_en = "Weakens the target's attacks"
	desc_en = "Temporarily weakens the target's attacks. Cleansing dispels the curse."
	effect_color = "#B387DA"
	pool_flag = ARTIFACT_POOL_CHAOS
	mask_hint = ARTIFACT_MASK_RUNE
	activation_hint = ARTIFACT_ACT_HEX
	aimed = TRUE

/datum/artifact_effect/arcane/hex/on_trigger(event, mob/living/user, mob/living/target)
	if(!arcane_target(user, target))
		return FALSE
	return add_condition(target, "weaken", duration(), percent())

/datum/artifact_effect/arcane/bless
	numeric_fields = "radius duration percent"
	abstract = FALSE
	name = "Благословение"
	summary = "Усиливает удары носителя и ближайших союзников"
	desc = "Временно увеличивает физический урон от ударов носителя и ближайших союзников."
	name_en = "Bless"
	summary_en = "Strengthens the wearer's and nearby allies' strikes"
	desc_en = "Temporarily increases the wearer's and nearby allies' physical strike damage."
	effect_color = "#EDD393"
	pool_flag = ARTIFACT_POOL_UTILITY
	mask_hint = ARTIFACT_MASK_GLOW
	activation_hint = ARTIFACT_ACT_BLESS

/datum/artifact_effect/arcane/bless/on_trigger(event, mob/living/user)
	var/radius = number("radius")
	for(var/mob/living/ally in view(radius, user))
		if(ally == user || user.ai_targeting_ally_check(ally, ignore_neutral = TRUE))
			add_condition(ally, "guidance", duration(), percent())
	return TRUE

/datum/artifact_effect/arcane/counterspell
	numeric_fields = "duration"
	abstract = FALSE
	name = "Антимагический импульс"
	summary = "Срывает наведение заклинания или заглушает артефакт"
	desc = "Срывает наведение магии у выбранного существа и ненадолго блокирует его следующее заклинание. По предмету импульс подавляет артефактные свойства."
	name_en = "Counterspell Pulse"
	summary_en = "Interrupts spell targeting or suppresses an artifact"
	desc_en = "Disrupts spell targeting and briefly blocks the target's next spell. When aimed at an item, suppresses its artifact properties."
	effect_color = "#8EE2CC"
	pool_flag = ARTIFACT_POOL_CHAOS
	mask_hint = ARTIFACT_MASK_DISTORT
	activation_hint = ARTIFACT_ACT_COUNTER
	aimed = TRUE

/datum/artifact_effect/arcane/counterspell/on_trigger(event, mob/living/user, atom/target)
	if(isitem(target))
		var/datum/component/artifact/other = target.GetComponent(/datum/component/artifact)
		if(QDELETED(other) || other == holder)
			return FALSE
		other.suppress_for(duration())
		return TRUE
	if(!arcane_target(user, target))
		return FALSE
	var/mob/living/victim = target
	var/datum/action/cooldown/spell/aiming = victim.click_intercept
	if(istype(aiming))
		aiming.unset_click_ability(victim, refund_cooldown = TRUE)
	return add_condition(victim, "counterspell", duration(), 1)

/datum/artifact_effect/arcane/proc/arcane_target(mob/living/user, atom/target)
	return target != user && artifact_living_target(target) && !HAS_TRAIT(target, TRAIT_ANTIMAGIC)

/datum/artifact_condition/proc/on_spell_start(mob/living/target, datum/action/action)
	SIGNAL_HANDLER
	if(!istype(action, /datum/action/cooldown/spell))
		return NONE
	to_chat(target, span_warning(artifact_localize(target, "Антимагический импульс срывает ваше заклинание.", "The antimagic pulse interrupts your spell.")))
	qdel(src)
	return COMPONENT_BLOCK_ABILITY_START

/datum/artifact_effect/arcane/compelled_duel
	numeric_fields = "duration percent"
	abstract = FALSE
	name = "Маяк дуэли"
	summary = "Ослабляет удары цели по другим"
	desc = "Помеченный противник наносит меньше урона всем, кроме носителя артефакта. Дальность применения четыре клетки."
	name_en = "Compelled Duel"
	summary_en = "Weakens attacks against others"
	desc_en = "Marks an opponent within four tiles. Their damage against anyone but the artifact's wearer is reduced."
	aimed = TRUE
	effect_color = "#DCB77B"
	activation_hint = ARTIFACT_ACT_SIGIL

/datum/artifact_effect/arcane/compelled_duel/on_trigger(event, mob/living/user, mob/living/target)
	if(!arcane_target(user, target))
		return FALSE
	return add_condition(target, "duel", duration(), percent())
