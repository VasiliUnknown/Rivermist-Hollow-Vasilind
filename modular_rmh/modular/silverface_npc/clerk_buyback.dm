// ============================================================================
// GUILD CLERK: BUYBACK FROM COUNTER TABLE
// Appraises items laid on the counter table using the clerk's personality,
// picks them up (parcel overlay), carries them via A* to a shippingcrate or
// GOLDFACE, stows them, returns, and hands the coin payout into the seller's hands.
// ============================================================================

#define SILVERFACE_DUTY_BUYBACK "buyback"
#define SILVERFACE_MAX_BUYBACK_ITEMS 10

/mob/living/simple_animal/silverface_merchant/proc/is_buyback_eligible(obj/item/I)
	if(!isitem(I) || QDELETED(I) || I.anchored)
		return FALSE
	if(I.item_flags & (ABSTRACT | DROPDEL))
		return FALSE
	if(HAS_TRAIT(I, TRAIT_NODROP))
		return FALSE
	if(istype(I, /obj/item/coin))
		return FALSE
	if(I.GetComponent(/datum/component/quest_object))
		return FALSE
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/appraise_buyback_item(obj/item/I, mob/living/carbon/human/seller)
	if(!is_buyback_eligible(I))
		return 0
	var/datum/clerk_personality/P = personality
	if(P && istype(I, /obj/item/book) && P.book_flat_min > 0 && P.book_flat_max >= P.book_flat_min)
		return rand(P.book_flat_min, P.book_flat_max)

	var/base_val = max(1, I.get_real_price())
	var/mult = P ? P.buyback_mult : 0.65

	if(P)
		if(P.tool_buyback_mult != 1.0 && (istype(I, /obj/item/weapon/pick) || istype(I, /obj/item/weapon/chisel) || istype(I, /obj/item/weapon/shovel) || istype(I, /obj/item/weapon/hoe) || istype(I, /obj/item/weapon/sickle) || istype(I, /obj/item/weapon/pitchfork)))
			mult *= P.tool_buyback_mult
		else if(P.alcohol_buyback_mult != 1.0 && istype(I, /obj/item/reagent_containers/glass/bottle/beer))
			mult *= P.alcohol_buyback_mult
		else if(P.instrument_buyback_mult != 1.0 && istype(I, /obj/item/instrument))
			mult *= P.instrument_buyback_mult
		else if(P.shiny_buyback_mult != 1.0 && (istype(I, /obj/item/clothing/ring) || istype(I, /obj/item/clothing/neck)))
			mult *= P.shiny_buyback_mult
		else if(P.exotic_buyback_mult != 1.0 && length(I.enchantments))
			mult *= P.exotic_buyback_mult

		// Job-based modifiers (e.g. Dorgar respects Towners, underpays Adventurers)
		var/datum/job/role = seller?.mind?.assigned_role
		if(role)
			if(P.towner_buyback_mult != 1.0 && istype(role, /datum/job/towner))
				mult *= P.towner_buyback_mult
			else if(P.adventurer_buyback_mult != 1.0 && istype(role, /datum/job/advclass))
				mult *= P.adventurer_buyback_mult

	return max(1, round(base_val * mult))

/mob/living/simple_animal/silverface_merchant/proc/get_table_buyback_quote(mob/living/carbon/human/seller)
	var/obj/structure/table/table = counter_table_ref?.resolve()
	var/turf/table_turf = get_counter_turf(seller)
	var/list/items = list()
	var/total = 0
	if(!table_turf || !is_counter_table(table) || table.loc != table_turf)
		return list("items" = items, "total" = 0)
	for(var/obj/item/I in table_turf)
		if(!is_buyback_eligible(I))
			continue
		var/val = appraise_buyback_item(I, seller)
		if(val <= 0)
			continue
		items[I] = val
		total += val
		if(length(items) >= SILVERFACE_MAX_BUYBACK_ITEMS)
			break
	return list("items" = items, "total" = total)

/mob/living/simple_animal/silverface_merchant/proc/start_buyback_order(mob/living/carbon/human/seller)
	if(!istype(seller) || sale_in_progress)
		return list("ok" = FALSE, "error" = "busy")
	if(trade_in_progress() || !attend_counter(seller))
		set_reaction(seller, "order_busy", speak_in_world = TRUE)
		return list("ok" = FALSE, "error" = "busy")

	var/list/quote = get_table_buyback_quote(seller)
	var/list/items = quote["items"]
	var/total_payout = quote["total"]
	if(!length(items) || total_payout <= 0)
		show_overhead_line("Leave the items on the counter first so I can look them over.", "Выложите вещи на стол, я посмотрю.")
		return list("ok" = FALSE, "error" = "no_items")

	// Secure a destination before taking anything from the table.
	var/list/storages = find_shop_storages(2)
	if(!length(storages))
		show_overhead_line("I have nowhere to store these goods.", "Мне некуда убрать этот товар.")
		return list("ok" = FALSE, "error" = "no_storage")
	var/atom/storage = storages[1]
	var/atom/alternate = length(storages) > 1 ? storages[2] : null
	stop_pathing()
	duty_state = SILVERFACE_DUTY_BUYBACK
	// Keep strong references while the goods are in transit, with their original quotes.
	var/list/carried = list()
	active_buyback = list(
		"seller_ref" = WEAKREF(seller),
		"seller_name" = seller.real_name,
		"items" = carried,
		"payout" = 0,
		"storage_ref" = WEAKREF(storage),
		"alternate_ref" = alternate ? WEAKREF(alternate) : null,
		"phase" = "to_storage",
	)
	set_trip_deadline(active_buyback)
	for(var/obj/item/item as anything in items)
		if(QDELETED(item) || item.loc != get_counter_turf(seller) || !is_buyback_eligible(item))
			cancel_active_buyback()
			return list("ok" = FALSE, "error" = "move_failed")
		item.moveToNullspace()
		if(QDELETED(item) || !isnull(item.loc))
			cancel_active_buyback()
			return list("ok" = FALSE, "error" = "move_failed")
		carried[item] = items[item]

	set_carrying_parcel(TRUE)
	var/accept_en = get_dialogue_line("buyback_accept", 1, "en")
	var/accept_ru = get_dialogue_line("buyback_accept", 1, "ru")
	show_overhead_line("[total_payout] amna. [accept_en]", "[total_payout] амнов. [accept_ru]")
	SStgui.close_user_uis(seller, src)
	SStgui.update_uis(src)
	tick_buyback_order()
	return list("ok" = TRUE, "payout" = total_payout, "count" = length(items))

/mob/living/simple_animal/silverface_merchant/proc/tick_buyback_order(list/expected_order)
	if(!active_buyback || (expected_order && expected_order != active_buyback) || sale_in_progress)
		return
	var/phase = active_buyback["phase"]
	if(phase == "to_counter")
		tick_order_return(active_buyback)
		return
	var/datum/weakref/storage_ref = active_buyback["storage_ref"]
	var/atom/storage = storage_ref?.resolve()
	if(phase == "stowing")
		if(world.time < active_buyback["rummage_until"])
			return
		if(is_shop_storage(storage))
			playsound(storage, 'sound/misc/cupboard_close.ogg', 75, TRUE, -1)
		return_from_stockroom(active_buyback)
		return
	var/valid_storage = is_shop_storage(storage)
	if(!valid_storage || !at_destination(get_turf(storage), 1))
		if(valid_storage && walk_order_route(active_buyback, get_turf(storage), 1))
			return
		// Only one fallback, sharing the original deadline even if furniture moves.
		var/datum/weakref/alternate_ref = active_buyback["alternate_ref"]
		if(world.time < active_buyback["travel_deadline"] && is_shop_storage(alternate_ref?.resolve()))
			stop_pathing()
			active_buyback["storage_ref"] = alternate_ref
			active_buyback["alternate_ref"] = null
			tick_buyback_order()
			return
		cancel_active_buyback()
		return

	stop_pathing()
	face_atom(storage)
	playsound(storage, 'sound/misc/cupboard_open.ogg', 75, TRUE, -1)
	var/atom/destination = istype(storage, /obj/structure/closet/crate/chest/shippingcrate) ? storage : get_turf(storage)
	var/list/carried = active_buyback["items"]
	for(var/obj/item/item as anything in carried)
		if(QDELETED(item) || !isnull(item.loc))
			continue
		item.forceMove(destination)
		if(!QDELETED(item) && item.loc == destination)
			active_buyback["payout"] += carried[item]
		else if(!QDELETED(item) && isnull(item.loc))
			item.forceMove(get_counter_turf())
	carried.Cut()
	if(!active_buyback["payout"])
		cancel_active_buyback()
		return
	set_carrying_parcel(FALSE)
	active_buyback["phase"] = "stowing"
	active_buyback["rummage_until"] = world.time + 1.8 SECONDS
	show_overhead_line("*sets the items inside the crate*", "*убирает вещи в ящик*")
	addtimer(CALLBACK(src, PROC_REF(tick_buyback_order), active_buyback), 1.9 SECONDS)

/mob/living/simple_animal/silverface_merchant/proc/finish_buyback_order()
	if(!active_buyback || !active_buyback["payout"] || length(active_buyback["items"]))
		return FALSE
	var/list/order = active_buyback
	active_buyback = null
	var/datum/weakref/seller_ref = order["seller_ref"]
	var/mob/living/carbon/human/seller = seller_ref?.resolve()
	var/payout = order["payout"]
	dispense_coins_to_hands_or_counter(payout, seller)
	record_shift_sale(order["seller_name"], "Buyback payout", payout)
	if(!QDELETED(src))
		set_reaction(seller, "buyback_done", speak_in_world = TRUE)
		playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
	end_stockroom_trip()
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/cancel_active_buyback(silent = FALSE)
	if(!active_buyback)
		return FALSE
	if(active_buyback["payout"] > 0)
		return finish_buyback_order()
	var/list/order = active_buyback
	active_buyback = null
	var/datum/weakref/seller_ref = order["seller_ref"]
	var/mob/living/carbon/human/seller = seller_ref?.resolve()
	var/turf/drop = get_counter_turf(seller)
	for(var/obj/item/item as anything in order["items"])
		if(!QDELETED(item) && isnull(item.loc))
			item.forceMove(drop)
	if(!silent && seller)
		to_chat(seller, span_warning("[name] sets the items back on the counter."))
	end_stockroom_trip()
	return TRUE
