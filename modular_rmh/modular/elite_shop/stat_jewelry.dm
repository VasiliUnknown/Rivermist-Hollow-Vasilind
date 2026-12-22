// ============================================================================
// ELITE SHOP: STAT JEWELRY (Rings +1, Necklaces +2)
// ============================================================================

/// Flat stat modifier component granted while wearing an elite-shop accessory.
/// Uses a slot + stat source_key so two identical rings for the same stat do not
/// double-stack, while a ring (+1) and an amulet (+2) for the same stat combine (+3).
/datum/component/elite_stat_boost
	dupe_mode = COMPONENT_DUPE_ALLOWED
	var/source_key
	var/stat_key = STAT_STRENGTH
	var/bonus_amount = 1

/datum/component/elite_stat_boost/Initialize(source_key, stat_key, bonus_amount = 1)
	if(!istype(parent, /mob/living) || !source_key || !(stat_key in MOBSTATS))
		return COMPONENT_INCOMPATIBLE
	src.source_key = source_key
	src.stat_key = stat_key
	src.bonus_amount = bonus_amount
	apply_bonus()

/datum/component/elite_stat_boost/Destroy()
	var/mob/living/living_parent = parent
	remove_bonus()
	. = ..()
	for(var/datum/component/elite_stat_boost/other in living_parent?.GetComponents(/datum/component/elite_stat_boost))
		if(other != src && other.source_key == source_key)
			other.apply_bonus()
			break

/datum/component/elite_stat_boost/proc/apply_bonus()
	var/mob/living/living_parent = parent
	if(!living_parent)
		return
	living_parent.set_stat_modifier(source_key, stat_key, bonus_amount)

/datum/component/elite_stat_boost/proc/remove_bonus()
	var/mob/living/living_parent = parent
	if(!living_parent)
		return
	living_parent.remove_stat_modifier(source_key)


// ----------------------------------------------------------------------------
// STAT RINGS (+1 to a single attribute, ITEM_SLOT_RING)
// ----------------------------------------------------------------------------
/obj/item/clothing/ring/gold/elite_stat
	name = "gilded signet"
	desc = "An ornate treasury signet etched with focusing runes."
	icon_state = "ring_protection" // TODO(visual): replace with custom ring sprites
	sellprice = 100
	misc_flags = CRAFTING_TEST_EXCLUDE
	var/boosted_stat = STAT_STRENGTH
	var/boost_amount = 1
	var/datum/component/elite_stat_boost/equipped_stat_bonus
	var/datum/weakref/bonus_owner_ref

/obj/item/clothing/ring/gold/elite_stat/equipped(mob/user, slot)
	. = ..()
	if(!(slot & ITEM_SLOT_RING) || !istype(user, /mob/living))
		remove_stat_bonus()
		return
	apply_stat_bonus(user)

/obj/item/clothing/ring/gold/elite_stat/proc/on_unequipped(mob/living/wearer, obj/item/removed_item)
	SIGNAL_HANDLER
	if(removed_item != src)
		return
	remove_stat_bonus()

/obj/item/clothing/ring/gold/elite_stat/dropped(mob/user, silent)
	. = ..()
	remove_stat_bonus()

/obj/item/clothing/ring/gold/elite_stat/Destroy()
	remove_stat_bonus()
	return ..()

/obj/item/clothing/ring/gold/elite_stat/proc/apply_stat_bonus(mob/living/user)
	remove_stat_bonus()
	bonus_owner_ref = WEAKREF(user)
	RegisterSignal(user, COMSIG_MOB_UNEQUIPPED_ITEM, PROC_REF(on_unequipped))
	equipped_stat_bonus = user.AddComponent(/datum/component/elite_stat_boost, "elite_ring_[boosted_stat]", boosted_stat, boost_amount)

/obj/item/clothing/ring/gold/elite_stat/proc/remove_stat_bonus()
	var/mob/living/bonus_owner = bonus_owner_ref?.resolve()
	if(bonus_owner)
		UnregisterSignal(bonus_owner, COMSIG_MOB_UNEQUIPPED_ITEM)
	if(equipped_stat_bonus)
		QDEL_NULL(equipped_stat_bonus)
	bonus_owner_ref = null

/obj/item/clothing/ring/gold/elite_stat/strength
	name = "Ring of Vigor"
	desc = "A heavy gilded band inscribed with runes of might. Grants +1 Strength while worn."
	boosted_stat = STAT_STRENGTH

/obj/item/clothing/ring/gold/elite_stat/speed
	name = "Ring of Swiftness"
	desc = "A sleek gilded band inscribed with runes of celerity. Grants +1 Speed while worn."
	boosted_stat = STAT_SPEED

/obj/item/clothing/ring/gold/elite_stat/constitution
	name = "Ring of Vitality"
	desc = "A sturdy gilded band inscribed with runes of resilience. Grants +1 Constitution while worn."
	boosted_stat = STAT_CONSTITUTION

/obj/item/clothing/ring/gold/elite_stat/endurance
	name = "Ring of Stamina"
	desc = "A reinforced gilded band inscribed with runes of persistence. Grants +1 Endurance while worn."
	boosted_stat = STAT_ENDURANCE

/obj/item/clothing/ring/gold/elite_stat/perception
	name = "Ring of Clarity"
	desc = "A faceted gilded band inscribed with runes of sight. Grants +1 Perception while worn."
	boosted_stat = STAT_PERCEPTION

/obj/item/clothing/ring/gold/elite_stat/intelligence
	name = "Ring of Acumen"
	desc = "An arcane gilded band inscribed with runes of thought. Grants +1 Intelligence while worn."
	boosted_stat = STAT_INTELLIGENCE

/obj/item/clothing/ring/gold/elite_stat/charisma
	name = "Ring of Presence"
	desc = "A polished gilded band inscribed with runes of grace. Grants +1 Charisma while worn."
	boosted_stat = STAT_CHARISMA

/obj/item/clothing/ring/gold/elite_stat/fortune
	name = "Ring of Fortune"
	desc = "A gleaming gilded band inscribed with runes of luck. Grants +1 Fortune while worn."
	boosted_stat = STAT_FORTUNE


// ----------------------------------------------------------------------------
// STAT AMULETS (+2 to a single attribute, ITEM_SLOT_NECK)
// ----------------------------------------------------------------------------
/obj/item/clothing/neck/elite_amulet
	name = "treasury amulet"
	desc = "A finely wrought pendant stamped with the town seal."
	icon = 'modular_rmh/modular/elite_shop/sprites/elite_amulets.dmi'
	mob_overlay_icon = 'modular_rmh/modular/elite_shop/sprites/elite_amulets_onmob.dmi'
	icon_state = "amulet_str"
	sellprice = 150
	misc_flags = CRAFTING_TEST_EXCLUDE
	var/boosted_stat = STAT_STRENGTH
	var/boost_amount = 2
	var/datum/component/elite_stat_boost/equipped_stat_bonus
	var/datum/weakref/bonus_owner_ref

/obj/item/clothing/neck/elite_amulet/equipped(mob/user, slot)
	. = ..()
	if(!(slot & ITEM_SLOT_NECK) || !istype(user, /mob/living))
		remove_stat_bonus()
		return
	apply_stat_bonus(user)

/obj/item/clothing/neck/elite_amulet/proc/on_unequipped(mob/living/wearer, obj/item/removed_item)
	SIGNAL_HANDLER
	if(removed_item != src)
		return
	remove_stat_bonus()

/obj/item/clothing/neck/elite_amulet/dropped(mob/user, silent)
	. = ..()
	remove_stat_bonus()

/obj/item/clothing/neck/elite_amulet/Destroy()
	remove_stat_bonus()
	return ..()

/obj/item/clothing/neck/elite_amulet/proc/apply_stat_bonus(mob/living/user)
	remove_stat_bonus()
	bonus_owner_ref = WEAKREF(user)
	RegisterSignal(user, COMSIG_MOB_UNEQUIPPED_ITEM, PROC_REF(on_unequipped))
	equipped_stat_bonus = user.AddComponent(/datum/component/elite_stat_boost, "elite_neck_[boosted_stat]", boosted_stat, boost_amount)

/obj/item/clothing/neck/elite_amulet/proc/remove_stat_bonus()
	var/mob/living/bonus_owner = bonus_owner_ref?.resolve()
	if(bonus_owner)
		UnregisterSignal(bonus_owner, COMSIG_MOB_UNEQUIPPED_ITEM)
	if(equipped_stat_bonus)
		QDEL_NULL(equipped_stat_bonus)
	bonus_owner_ref = null

/obj/item/clothing/neck/elite_amulet/strength
	name = "Amulet of Vigor"
	icon_state = "amulet_str"
	desc = "A heavy silver-and-gold pendant. Grants +2 Strength while worn."
	boosted_stat = STAT_STRENGTH

/obj/item/clothing/neck/elite_amulet/speed
	name = "Amulet of Swiftness"
	icon_state = "amulet_spd"
	desc = "A wind-etched pendant. Grants +2 Speed while worn."
	boosted_stat = STAT_SPEED

/obj/item/clothing/neck/elite_amulet/constitution
	name = "Amulet of Vitality"
	icon_state = "amulet_con"
	desc = "A bloodstone-set pendant. Grants +2 Constitution while worn."
	boosted_stat = STAT_CONSTITUTION

/obj/item/clothing/neck/elite_amulet/endurance
	name = "Amulet of Stamina"
	icon_state = "amulet_end"
	desc = "An iron-ringed pendant. Grants +2 Endurance while worn."
	boosted_stat = STAT_ENDURANCE

/obj/item/clothing/neck/elite_amulet/perception
	name = "Amulet of Clarity"
	icon_state = "amulet_per"
	desc = "A crystal-lensed pendant. Grants +2 Perception while worn."
	boosted_stat = STAT_PERCEPTION

/obj/item/clothing/neck/elite_amulet/intelligence
	name = "Amulet of Acumen"
	icon_state = "amulet_int"
	desc = "A rune-carved pendant. Grants +2 Intelligence while worn."
	boosted_stat = STAT_INTELLIGENCE

/obj/item/clothing/neck/elite_amulet/charisma
	name = "Amulet of Presence"
	icon_state = "amulet_cha"
	desc = "A gilt filigree pendant. Grants +2 Charisma while worn."
	boosted_stat = STAT_CHARISMA

/obj/item/clothing/neck/elite_amulet/fortune
	name = "Amulet of Fortune"
	icon_state = "amulet_lck"
	desc = "A four-leaf gilded pendant. Grants +2 Fortune while worn."
	boosted_stat = STAT_FORTUNE
