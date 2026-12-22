// ============================================================================
// ELITE SHOP: LONG-DURATION STAT ELIXIRS (+2 stat for 30 minutes per 5u sip)
// ============================================================================

#define ELITE_ELIXIR_DOSE 5
#define ELITE_ELIXIR_DURATION (30 MINUTES)

// --- HUD Status Alerts (with automatic countdown from /datum/status_effect) ---
/atom/movable/screen/alert/status_effect/buff/elite_elixir
	desc = "A steady, refined alchemical boon courses through you."
	// TODO(visual): assign custom 32x32 icon / icon_state per stat

/atom/movable/screen/alert/status_effect/buff/elite_elixir/strength
	name = "Elixir of Vigor (+2 STR)"

/atom/movable/screen/alert/status_effect/buff/elite_elixir/speed
	name = "Elixir of Swiftness (+2 SPD)"

/atom/movable/screen/alert/status_effect/buff/elite_elixir/constitution
	name = "Elixir of Vitality (+2 CON)"

/atom/movable/screen/alert/status_effect/buff/elite_elixir/endurance
	name = "Elixir of Stamina (+2 END)"

/atom/movable/screen/alert/status_effect/buff/elite_elixir/perception
	name = "Elixir of Clarity (+2 PER)"

/atom/movable/screen/alert/status_effect/buff/elite_elixir/intelligence
	name = "Elixir of Acumen (+2 INT)"

/atom/movable/screen/alert/status_effect/buff/elite_elixir/charisma
	name = "Elixir of Presence (+2 CHA)"

/atom/movable/screen/alert/status_effect/buff/elite_elixir/fortune
	name = "Elixir of Fortune (+2 LCK)"


// --- Status Effects ---
/datum/status_effect/buff/elite_elixir
	duration = ELITE_ELIXIR_DURATION
	status_type = STATUS_EFFECT_REFRESH
	tick_interval = STATUS_EFFECT_NO_TICK
	processing_speed = STATUS_EFFECT_NORMAL_PROCESS
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir

/datum/status_effect/buff/elite_elixir/strength
	id = "elite_elixir_str"
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir/strength
	effectedstats = list(STAT_STRENGTH = 2)

/datum/status_effect/buff/elite_elixir/speed
	id = "elite_elixir_spd"
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir/speed
	effectedstats = list(STAT_SPEED = 2)

/datum/status_effect/buff/elite_elixir/constitution
	id = "elite_elixir_con"
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir/constitution
	effectedstats = list(STAT_CONSTITUTION = 2)

/datum/status_effect/buff/elite_elixir/endurance
	id = "elite_elixir_end"
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir/endurance
	effectedstats = list(STAT_ENDURANCE = 2)

/datum/status_effect/buff/elite_elixir/perception
	id = "elite_elixir_per"
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir/perception
	effectedstats = list(STAT_PERCEPTION = 2)

/datum/status_effect/buff/elite_elixir/intelligence
	id = "elite_elixir_int"
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir/intelligence
	effectedstats = list(STAT_INTELLIGENCE = 2)

/datum/status_effect/buff/elite_elixir/charisma
	id = "elite_elixir_cha"
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir/charisma
	effectedstats = list(STAT_CHARISMA = 2)

/datum/status_effect/buff/elite_elixir/fortune
	id = "elite_elixir_lck"
	alert_type = /atom/movable/screen/alert/status_effect/buff/elite_elixir/fortune
	effectedstats = list(STAT_FORTUNE = 2)


// --- Reagents (triggered on 5u dose) ---
/datum/reagent/elite_elixir
	name = "Refined Elixir"
	reagent_state = LIQUID
	metabolization_rate = REAGENTS_INSANELY_SLOW_METABOLISM
	var/buff_status_type

/datum/reagent/elite_elixir/on_transfer(atom/target, method = TOUCH, trans_volume, mob/transfered_by = null)
	. = ..()
	if(method != INGEST || !buff_status_type)
		return
	// Consume complete 5u doses directly from the receiving stomach (same pattern as Mercy Draught),
	// because swallowed liquid enters the stomach first and trickles into M.reagents slowly.
	var/obj/item/organ/stomach/stomach = target
	if(!istype(stomach) || QDELETED(stomach.owner) || QDELETED(stomach.reagents))
		return
	var/mob/living/drinker = stomach.owner
	if(stomach.reagents.has_reagent(type, ELITE_ELIXIR_DOSE))
		drinker.apply_status_effect(buff_status_type)
		stomach.reagents.remove_reagent(type, ELITE_ELIXIR_DOSE)

/datum/reagent/elite_elixir/on_mob_life(mob/living/carbon/M, efficiency)
	// Fallback if injected directly into bloodstream (bypassing stomach).
	if(buff_status_type && M.has_reagent(type, ELITE_ELIXIR_DOSE))
		M.apply_status_effect(buff_status_type)
		M.remove_reagent(type, ELITE_ELIXIR_DOSE)
	return ..()

/datum/reagent/elite_elixir/strength
	name = "Elixir of Vigor"
	color = "#c85010"
	taste_description = "warm spiced iron"
	buff_status_type = /datum/status_effect/buff/elite_elixir/strength

/datum/reagent/elite_elixir/speed
	name = "Elixir of Swiftness"
	color = "#d8d840"
	taste_description = "crisp citrus and static"
	buff_status_type = /datum/status_effect/buff/elite_elixir/speed

/datum/reagent/elite_elixir/constitution
	name = "Elixir of Vitality"
	color = "#7a1c1c"
	taste_description = "rich dark honey"
	buff_status_type = /datum/status_effect/buff/elite_elixir/constitution

/datum/reagent/elite_elixir/endurance
	name = "Elixir of Stamina"
	color = "#4e7a28"
	taste_description = "bitter herbs and salt"
	buff_status_type = /datum/status_effect/buff/elite_elixir/endurance

/datum/reagent/elite_elixir/perception
	name = "Elixir of Clarity"
	color = "#50b4d8"
	taste_description = "cold mint and pine"
	buff_status_type = /datum/status_effect/buff/elite_elixir/perception

/datum/reagent/elite_elixir/intelligence
	name = "Elixir of Acumen"
	color = "#3258a8"
	taste_description = "cool spring water"
	buff_status_type = /datum/status_effect/buff/elite_elixir/intelligence

/datum/reagent/elite_elixir/charisma
	name = "Elixir of Presence"
	color = "#c450a8"
	taste_description = "rosewater and spiced wine"
	buff_status_type = /datum/status_effect/buff/elite_elixir/charisma

/datum/reagent/elite_elixir/fortune
	name = "Elixir of Fortune"
	color = "#e0b830"
	taste_description = "liquid sunlight"
	buff_status_type = /datum/status_effect/buff/elite_elixir/fortune


// --- Vials (25u = 5 sips of 5u) ---
/obj/item/reagent_containers/glass/bottle/vial/elite_elixir
	name = "Treasury Elixir"
	desc = "A gilded apothecary vial sealed by the town treasury. Each 5u sip grants a lasting boon for a quarter of a day."
	amount_per_transfer_from_this = ELITE_ELIXIR_DOSE
	sellprice = 80

/obj/item/reagent_containers/glass/bottle/vial/elite_elixir/strength
	name = "Elixir of Vigor"
	list_reagents = list(/datum/reagent/elite_elixir/strength = 25)

/obj/item/reagent_containers/glass/bottle/vial/elite_elixir/speed
	name = "Elixir of Swiftness"
	list_reagents = list(/datum/reagent/elite_elixir/speed = 25)

/obj/item/reagent_containers/glass/bottle/vial/elite_elixir/constitution
	name = "Elixir of Vitality"
	list_reagents = list(/datum/reagent/elite_elixir/constitution = 25)

/obj/item/reagent_containers/glass/bottle/vial/elite_elixir/endurance
	name = "Elixir of Stamina"
	list_reagents = list(/datum/reagent/elite_elixir/endurance = 25)

/obj/item/reagent_containers/glass/bottle/vial/elite_elixir/perception
	name = "Elixir of Clarity"
	list_reagents = list(/datum/reagent/elite_elixir/perception = 25)

/obj/item/reagent_containers/glass/bottle/vial/elite_elixir/intelligence
	name = "Elixir of Acumen"
	list_reagents = list(/datum/reagent/elite_elixir/intelligence = 25)

/obj/item/reagent_containers/glass/bottle/vial/elite_elixir/charisma
	name = "Elixir of Presence"
	list_reagents = list(/datum/reagent/elite_elixir/charisma = 25)

/obj/item/reagent_containers/glass/bottle/vial/elite_elixir/fortune
	name = "Elixir of Fortune"
	list_reagents = list(/datum/reagent/elite_elixir/fortune = 25)
