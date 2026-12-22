// ============================================================================
// ELITE SHOP: TREASURY ARMORY DEPOT & IMPORT RESTOCK CRATE
// ============================================================================

/// Steward Import entry (automatically appears in MASTER OF NERVES -> Import).
/// Spawns a sealed restock crate in the town warehouse when purchased by the Steward.
/datum/stock/import/elite_armory_restock
	name = "Treasury Armory Restock Crate"
	desc = "A heavy sealed crate that replenishes the starting stock of all standard Treasury Armory wares. Does not replenish custom items."
	item_type = /obj/structure/closet/crate/chest/steward/elite_restock
	export_price = 4500
	importexport_amt = 1

/// Heavy sealed crate delivered via Steward Import.
/// Trigger lives on the crate itself (Moved): as soon as it is brought within 2 tiles
/// of a Guild Banker NPC or the Treasury Armory Depot, it automatically unloads and restocks.
/obj/structure/closet/crate/chest/steward/elite_restock
	name = "treasury armory restock crate"
	desc = "A heavy iron-banded crate sealed with the town's treasury wax. Bring it up to the Guild Banker or the Treasury Armory Depot to automatically replenish all standard Armory wares. Custom stock is unaffected."
	sellprice = 0
	var/consumed = FALSE

/obj/structure/closet/crate/chest/steward/elite_restock/Initialize(mapload)
	. = ..()
	addtimer(CALLBACK(src, PROC_REF(try_auto_deliver)), 1 SECONDS)

/obj/structure/closet/crate/chest/steward/elite_restock/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	// Ignore initial placement from nullspace (e.g. deliver_city_special_order) so synchronous
	// self-deletion cannot trigger a false failed-delivery refund; the Initialize timer handles
	// post-delivery proximity checks safely after delivery is confirmed.
	if(!consumed && isturf(loc) && !isnull(old_loc))
		try_auto_deliver()

/obj/structure/closet/crate/chest/steward/elite_restock/proc/try_auto_deliver()
	if(QDELETED(src) || consumed || !isturf(loc))
		return FALSE
	var/mob/deliverer = pulledby
	var/mob/living/simple_animal/town_banker/banker = locate() in range(2, src)
	if(banker && !QDELETED(banker))
		return banker.consume_restock_crate(src, deliverer)
	var/obj/structure/fake_machine/elite_vault_depot/depot = locate() in range(2, src)
	if(depot && !QDELETED(depot))
		return depot.consume_restock_crate(src, deliverer)
	return FALSE

/obj/structure/closet/crate/chest/steward/elite_restock/open(mob/living/user, force = FALSE)
	if(user)
		to_chat(user, span_warning("[src] is hermetically sealed. Bring it close to the Guild Banker or the Treasury Armory Depot to unload its stock."))
	return FALSE

/// Dedicated Treasury Vault machine representing the physical stock of the Elite Shop.
/// Shares live stock with the Town Banker NPC and accepts imported restock crates.
/obj/structure/fake_machine/elite_vault_depot
	name = "TREASURY ARMORY DEPOT"
	desc = "An armored treasury stock vault linked to the Guild Banker. Load imported Treasury Armory Restock Crates here to replenish standard wares, or insert coins to purchase directly."
	icon = 'icons/roguetown/misc/machines.dmi'
	icon_state = "stockpile_vendor"
	density = TRUE
	anchored = TRUE
	max_integrity = 0
	blade_dulling = DULLING_BASH
	obj_flags = CAN_BE_HIT | USES_TGUI
	SET_BASE_PIXEL(0, 32)
	/// Physical coins currently inserted into the depot, isolated per customer by REF(user).
	var/list/customer_cash = list()
	/// Total number of restock crates unloaded into this depot during the round.
	var/restocks_loaded = 0

/obj/structure/fake_machine/elite_vault_depot/Initialize()
	. = ..()
	set_light(1, 1, 1, l_color = "#f1c40f")

/obj/structure/fake_machine/elite_vault_depot/Destroy()
	for(var/cust_ref in customer_cash)
		var/amt = customer_cash[cust_ref]
		if(isnum(amt) && amt > 0)
			rmh_trade_dispense_coins(amt, get_turf(src))
	customer_cash.Cut()
	return ..()

/obj/structure/fake_machine/elite_vault_depot/proc/get_customer_cash(mob/user)
	if(!user)
		return 0
	var/amt = customer_cash[REF(user)]
	return isnum(amt) ? max(0, floor(amt)) : 0

/obj/structure/fake_machine/elite_vault_depot/proc/return_customer_cash(mob/user, silent = FALSE)
	if(!user)
		return 0
	var/amt = elite_shop_refund(customer_cash, user, get_turf(user) || get_turf(src))
	if(amt && !silent)
		to_chat(user, span_notice("[src] returns [amt] amna in coins."))
	return amt

/obj/structure/fake_machine/elite_vault_depot/examine(mob/user)
	. = ..()
	. += span_info("Drag a <b>Treasury Armory Restock Crate</b> onto [src], or pull one adjacent and <b>Alt-Click</b> [src] to replenish all standard stock (custom offers are not replenished).")
	var/my_cash = get_customer_cash(user)
	if(my_cash > 0)
		. += span_notice("My coins loaded: [my_cash] amna.")
	if(restocks_loaded > 0)
		. += span_notice("Restock shipments unloaded this shift: [restocks_loaded].")

/obj/structure/fake_machine/elite_vault_depot/attackby(obj/item/I, mob/user, list/modifiers)
	if(istype(I, /obj/item/coin) && !istype(I, /obj/item/coin/inqcoin))
		if(!ishuman(user))
			return ..()
		if(user.real_name in GLOB.outlawed_players)
			say("OUTLAW DETECTED! REFUSING SERVICE!")
			return TRUE
		// Do not take the coins if the customer cannot open a window to spend or recover them.
		if(!user.is_holding(I) || !ui_interact(user) || QDELETED(src) || QDELETED(user))
			return TRUE
		if(ui_status(user, GLOB.physical_state) != UI_INTERACTIVE || (user.real_name in GLOB.outlawed_players))
			return TRUE
		var/money = elite_shop_credit_coin(customer_cash, user, I)
		if(!money)
			return TRUE
		to_chat(user, span_info("I insert [money] amna into [src]. My loaded balance: [get_customer_cash(user)] amna."))
		playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
		SStgui.update_uis(src)
		return TRUE
	return ..()

/obj/structure/fake_machine/elite_vault_depot/attack_hand(mob/living/user)
	. = ..()
	if(.)
		return
	if(!ishuman(user))
		return
	if(user.real_name in GLOB.outlawed_players)
		say("OUTLAW DETECTED! REFUSING SERVICE!")
		return
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(src, 'sound/misc/keyboard_enter.ogg', 100, FALSE, -1)
	ui_interact(user)

/obj/structure/fake_machine/elite_vault_depot/MouseDrop_T(atom/movable/O, mob/user)
	if(istype(O, /obj/structure/closet/crate/chest/steward/elite_restock))
		if(!ishuman(user) || !Adjacent(user) || !Adjacent(O))
			return FALSE
		consume_restock_crate(O, user)
		return TRUE
	return ..()

/obj/structure/fake_machine/elite_vault_depot/AltClick(mob/user)
	. = ..()
	if(!ishuman(user) || !Adjacent(user))
		return
	var/obj/structure/closet/crate/chest/steward/elite_restock/crate = locate() in range(1, src)
	if(!crate)
		to_chat(user, span_warning("There is no Treasury Armory Restock Crate adjacent to [src]."))
		return
	consume_restock_crate(crate, user)

/obj/structure/fake_machine/elite_vault_depot/proc/consume_restock_crate(obj/structure/closet/crate/chest/steward/elite_restock/crate, mob/user)
	if(QDELETED(crate) || crate.consumed)
		return FALSE
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	var/list/summary = catalog.restock_standard_offers()
	if(!summary["units"])
		if(user)
			to_chat(user, span_warning("[src] is already at full standard stock - keep [crate] until wares are sold."))
		return FALSE
	crate.consumed = TRUE
	restocks_loaded++

	qdel(crate)
	playsound(src, 'sound/misc/hiss.ogg', 100, FALSE, -1)
	playsound(src, 'sound/misc/disposalflush.ogg', 100, FALSE, -1)

	var/entries = summary["entries"]
	var/units = summary["units"]
	visible_message(span_boldnotice("[src] draws in the restock crate and seals shut! Standard Armory stock replenished (+[units] items across [entries] standard entries)."))
	SStreasury.log_to_steward("Treasury Armory Depot restocked by [user ? user.real_name : "unknown"] (+[units] standard items).")
	scom_announce("The Treasury Armory Depot has been restocked with fresh imperial wares!")
	SStgui.update_uis(src)
	return TRUE

/obj/structure/fake_machine/elite_vault_depot/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/fake_machine/elite_vault_depot/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		var/lang = get_preferred_ui_language(user)
		var/win_title = (lang == "ru") ? "Сокровищница казны" : "TREASURY ARMORY DEPOT"
		ui = new(user, src, "EliteShop", win_title, 860, 680)
		return ui.open()
	return TRUE

/obj/structure/fake_machine/elite_vault_depot/ui_close(mob/user)
	. = ..()
	if(ishuman(user))
		return_customer_cash(user)

/obj/structure/fake_machine/elite_vault_depot/ui_static_data(mob/user)
	return elite_shop_build_static_data()

/obj/structure/fake_machine/elite_vault_depot/ui_data(mob/user)
	var/list/data = elite_shop_build_ui_data(user, get_customer_cash(user))
	data["lang"] = get_preferred_ui_language(user)
	return data

/obj/structure/fake_machine/elite_vault_depot/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/carbon/human/buyer = ui.user
	if(buyer != usr || !istype(buyer) || !buyer.can_perform_action(src, NEED_DEXTERITY|FORBID_TELEKINESIS_REACH))
		return FALSE
	if(action != "return_cash" && (buyer.real_name in GLOB.outlawed_players))
		return FALSE
	switch(action)
		if("return_cash")
			return_customer_cash(buyer)
			return TRUE
		if("elite_shop_buy")
			var/list/result = elite_shop_purchase_cash(buyer, params["id"], params["price"], customer_cash)
			if(!result["ok"])
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				switch(result["error"])
					if("stale_offer")
						to_chat(buyer, span_warning("This offer has changed. Review the new listing before buying."))
					if("delivery_failed")
						to_chat(buyer, span_warning("The item could not be delivered. Your coins remain available here."))
					if("outlaw")
						say("OUTLAW DETECTED! REFUSING SERVICE!")
					if("insufficient_cash")
						say("Insert more amna coins to purchase this item.")
					if("out_of_stock")
						say("Out of stock! Load a Treasury Armory Restock Crate to replenish.")
					else
						say("Transaction declined.")
				return TRUE
			var/bought_name = result["name"]
			var/bought_cost = result["cost"]
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			to_chat(buyer, span_notice("Purchased [bought_name] for [bought_cost] amna. Funds deposited directly into the city treasury."))
			return TRUE
		if("add_custom_offer")
			if(!can_manage_elite_custom_stock(buyer))
				to_chat(buyer, span_warning("Only the Merchant, Banker, Burgmeister, or a Councilor may add custom Armory wares."))
				return FALSE
			var/obj/item/held = locate(params["ref"]) in buyer.held_items
			if(!held)
				to_chat(buyer, span_warning("Hold the item in your hand to stock it."))
				return FALSE
			var/price = elite_shop_parse_num(params["cost"])
			var/custom_desc = params["desc"]
			var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
			var/list/res = catalog.add_custom_item_offer(held, price, buyer, custom_desc)
			if(!res["ok"])
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				to_chat(buyer, span_warning(res["error"]))
				return FALSE
			var/datum/elite_shop_offer/added = res["offer"]
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			to_chat(buyer, span_notice("Added [added.name] to Custom Armory stock for [added.cost] amna."))
			return TRUE
		if("remove_custom_offer")
			if(!can_manage_elite_custom_stock(buyer))
				return FALSE
			var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
			var/list/res = catalog.remove_custom_offer(params["id"], get_turf(buyer), buyer)
			if(!res["ok"])
				playsound(src, 'sound/misc/machineno.ogg', 100, FALSE, -1)
				to_chat(buyer, span_warning(res["error"]))
				return FALSE
			playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
			to_chat(buyer, span_notice("Withdrew [res["name"]] from Custom Armory stock."))
			return TRUE
	return FALSE
