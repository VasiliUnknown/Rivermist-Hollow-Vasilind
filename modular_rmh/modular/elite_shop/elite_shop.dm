// ============================================================================
// ELITE SHOP: CATALOG, CUSTOM CONSIGNMENT, CASH HELPERS & TREASURY BILLING
// ============================================================================

GLOBAL_DATUM(elite_shop_catalog, /datum/elite_shop_catalog)

/proc/get_elite_shop_catalog()
	if(!GLOB.elite_shop_catalog)
		GLOB.elite_shop_catalog = new /datum/elite_shop_catalog()
	return GLOB.elite_shop_catalog

/// Safely parses a numeric parameter from TGUI JSON (handles both native numbers and numeric strings).
/proc/elite_shop_parse_num(raw)
	if(isnum(raw))
		return raw
	if(istext(raw))
		return text2num(raw)
	return null

/// TRUE if this player's role may add or withdraw custom items in the Treasury Armory.
/// Authorized roles: Merchant, Banker, Burgmeister, and Councilman/Councilwoman.
/proc/can_manage_elite_custom_stock(mob/living/carbon/human/user)
	if(!istype(user) || !user.mind?.assigned_role)
		return FALSE
	var/datum/job/role = user.mind.assigned_role
	if(is_merchant_job(role) || is_banker_job(role) || is_burgmeister_job(role))
		return TRUE
	if(istype(role, /datum/job/councilor) || istype(role, /datum/job/advclass/councilor))
		return TRUE
	return FALSE

/// Returns a refusal reason string if the item cannot be stocked as custom Armory merchandise, or null if valid.
/proc/elite_shop_custom_item_refusal(obj/item/item)
	if(!isitem(item))
		return "Only items can be stocked."
	if(item.item_flags & (ABSTRACT | DROPDEL))
		return "That item cannot be placed on sale."
	if(HAS_TRAIT(item, TRAIT_NODROP))
		return "That item cannot leave your grasp."
	if(istype(item, /obj/item/coin))
		return "Currency cannot be stocked for sale."
	if(item.GetComponent(/datum/component/quest_object))
		return "Contract goods cannot be stocked."
	return null

/datum/elite_shop_offer
	var/id
	var/name
	var/category
	var/desc = ""
	var/item_desc = ""
	var/cost = 100
	var/item_path
	/// Starting stock at roundstart and amount restored by a Treasury Armory Restock Crate.
	var/starting_stock = 1
	/// Remaining stock currently available in the Treasury Armory Depot (-1 = unlimited).
	var/stock = 1
	/// Custom offers are NOT replenished by standard import restock crates.
	var/is_custom = FALSE
	/// Actual physical item held in consignment for a custom offer.
	var/obj/item/stored_item
	/// Name of the official who stocked this custom offer.
	var/added_by = ""
	/// Cached data-URI PNG preview generated lazily on first UI open.
	var/preview_icon
	var/preview_built = FALSE

/datum/elite_shop_offer/Destroy()
	if(stored_item && !QDELETED(stored_item))
		QDEL_NULL(stored_item)
	return ..()

/datum/elite_shop_offer/proc/ensure_preview()
	if(preview_built)
		return
	preview_built = TRUE
	if(stored_item && !QDELETED(stored_item))
		if(stored_item.desc)
			item_desc = stored_item.desc
		var/icon/stored_flat = getFlatIcon(stored_item, SOUTH, no_anim = TRUE)
		if(stored_flat)
			preview_icon = "data:image/png;base64,[icon2base64(stored_flat)]"
		return
	if(!ispath(item_path, /obj/item))
		return
	var/obj/item/sample = new item_path(null)
	if(!sample)
		return
	if(sample.desc)
		item_desc = sample.desc
	var/icon/flat = getFlatIcon(sample, SOUTH, no_anim = TRUE)
	if(flat)
		preview_icon = "data:image/png;base64,[icon2base64(flat)]"
	qdel(sample)

/datum/elite_shop_catalog
	var/list/datum/elite_shop_offer/offers = list()
	/// A new quote for every listing, even when the same physical item is listed again.
	var/next_custom_id = 0
	/// Shared by all counters. Stock and customer-specific data stay out of this cache.
	var/list/standard_meta
	var/list/categories = list("Rings", "Amulets", "Weapons", "Armor", "Elixirs", "Scrolls", "Custom")

/datum/elite_shop_catalog/New()
	. = ..()
	build_default_catalog()

/datum/elite_shop_catalog/proc/add_offer(id, name, category, item_path, cost, desc = "", stock = 3, is_custom = FALSE)
	var/datum/elite_shop_offer/offer = new()
	offer.id = id
	offer.name = name
	offer.category = category
	offer.item_path = item_path
	offer.cost = cost
	offer.desc = desc
	offer.starting_stock = stock
	offer.stock = stock
	offer.is_custom = is_custom
	offers += offer

/// Places a real physical item from an authorized official into the Treasury Armory as a custom offer.
/// Never replenished by standard restock crates.
/datum/elite_shop_catalog/proc/add_custom_item_offer(obj/item/item, cost, mob/living/carbon/human/official, custom_desc = "")
	var/refusal = elite_shop_custom_item_refusal(item)
	if(refusal)
		return list("ok" = FALSE, "error" = refusal)
	if(!isnum(cost) || cost < 10 || cost >= INFINITY)
		return list("ok" = FALSE, "error" = "Price must be at least 10 amna.")
	cost = clamp(floor(cost), 10, 50000)

	if(isnull(custom_desc))
		custom_desc = ""
	if(!istype(official) || !official.is_holding(item) || !istext(custom_desc))
		return list("ok" = FALSE, "error" = "Invalid consignment.")
	if(!official.transferItemToLoc(item, null) || QDELETED(item) || item.loc)
		return list("ok" = FALSE, "error" = "Could not place the item into vault consignment.")

	var/datum/elite_shop_offer/offer = new()
	offer.id = "custom_[++next_custom_id]"
	offer.name = item.name
	offer.category = "Custom"
	offer.item_path = item.type
	offer.cost = cost
	custom_desc = trim(custom_desc, MAX_MESSAGE_LEN)
	offer.desc = length(custom_desc) ? custom_desc : "Custom offering stocked by [official.real_name]."
	offer.item_desc = item.desc || ""
	offer.starting_stock = 0
	offer.stock = 1
	offer.is_custom = TRUE
	offer.stored_item = item
	offer.added_by = official.real_name
	offer.ensure_preview()
	offers += offer

	SStreasury.log_to_steward("Custom Armory listing added by [official.real_name]: [offer.name] ([cost] amna).")
	return list("ok" = TRUE, "offer" = offer)

/// Withdraws an unsold custom offer and returns its physical item to return_turf.
/datum/elite_shop_catalog/proc/remove_custom_offer(offer_id, turf/return_turf, mob/living/carbon/human/official)
	var/datum/elite_shop_offer/picked = get_offer(offer_id)
	if(!picked || !picked.is_custom || picked.stock != 1)
		return list("ok" = FALSE, "error" = "Custom offer not found.")

	var/obj/item/returned = picked.stored_item
	if(!deliver_custom_item(picked, return_turf || get_turf(official)))
		return list("ok" = FALSE, "error" = "Could not return that item.")
	var/offer_name = picked.name

	SStreasury.log_to_steward("Custom Armory listing withdrawn by [official.real_name]: [offer_name].")
	return list("ok" = TRUE, "item" = returned, "name" = offer_name)

/// A failed transfer must leave the original consignment available for another attempt.
/datum/elite_shop_catalog/proc/deliver_custom_item(datum/elite_shop_offer/offer, turf/destination)
	var/obj/item/item = offer.stored_item
	if(QDELETED(item) || item.loc || QDELETED(destination) || destination.density)
		return FALSE
	if(!item.forceMove(destination) || QDELETED(item) || item.loc != destination)
		if(!QDELETED(item) && item.loc)
			item.moveToNullspace()
		return FALSE
	offer.stored_item = null
	offers -= offer
	qdel(offer)
	return TRUE

/// Replenishes all standard (non-custom) offers back up to their starting_stock cap.
/// Custom offers (is_custom = TRUE) are intentionally skipped.
/datum/elite_shop_catalog/proc/restock_standard_offers()
	var/restocked_entries = 0
	var/restocked_units = 0
	for(var/datum/elite_shop_offer/offer as anything in offers)
		if(offer.is_custom)
			continue
		if(offer.starting_stock <= 0 || offer.stock < 0)
			continue
		if(offer.stock >= offer.starting_stock)
			continue
		var/added = offer.starting_stock - offer.stock
		offer.stock = offer.starting_stock
		restocked_entries++
		restocked_units += added
	return list("entries" = restocked_entries, "units" = restocked_units)

/datum/elite_shop_catalog/proc/get_offer(offer_id)
	for(var/datum/elite_shop_offer/offer as anything in offers)
		if(offer.id == offer_id)
			return offer
	return null

/datum/elite_shop_catalog/proc/build_default_catalog()
	// --- Rings (+1 stat, slot RING) ---
	add_offer("ring_str", "Ring of Vigor (+1 STR)", "Rings", /obj/item/clothing/ring/gold/elite_stat/strength, 300, "Grants +1 Strength while worn.", stock = 3)
	add_offer("ring_spd", "Ring of Swiftness (+1 SPD)", "Rings", /obj/item/clothing/ring/gold/elite_stat/speed, 300, "Grants +1 Speed while worn.", stock = 3)
	add_offer("ring_con", "Ring of Vitality (+1 CON)", "Rings", /obj/item/clothing/ring/gold/elite_stat/constitution, 300, "Grants +1 Constitution while worn.", stock = 3)
	add_offer("ring_end", "Ring of Stamina (+1 END)", "Rings", /obj/item/clothing/ring/gold/elite_stat/endurance, 300, "Grants +1 Endurance while worn.", stock = 3)
	add_offer("ring_per", "Ring of Clarity (+1 PER)", "Rings", /obj/item/clothing/ring/gold/elite_stat/perception, 300, "Grants +1 Perception while worn.", stock = 3)
	add_offer("ring_int", "Ring of Acumen (+1 INT)", "Rings", /obj/item/clothing/ring/gold/elite_stat/intelligence, 300, "Grants +1 Intelligence while worn.", stock = 3)
	add_offer("ring_cha", "Ring of Presence (+1 CHA)", "Rings", /obj/item/clothing/ring/gold/elite_stat/charisma, 300, "Grants +1 Charisma while worn.", stock = 3)
	add_offer("ring_lck", "Ring of Fortune (+1 LCK)", "Rings", /obj/item/clothing/ring/gold/elite_stat/fortune, 300, "Grants +1 Fortune while worn.", stock = 3)

	// --- Amulets (+2 stat, slot NECK) ---
	add_offer("neck_str", "Amulet of Vigor (+2 STR)", "Amulets", /obj/item/clothing/neck/elite_amulet/strength, 450, "Grants +2 Strength while worn.", stock = 3)
	add_offer("neck_spd", "Amulet of Swiftness (+2 SPD)", "Amulets", /obj/item/clothing/neck/elite_amulet/speed, 450, "Grants +2 Speed while worn.", stock = 3)
	add_offer("neck_con", "Amulet of Vitality (+2 CON)", "Amulets", /obj/item/clothing/neck/elite_amulet/constitution, 450, "Grants +2 Constitution while worn.", stock = 3)
	add_offer("neck_end", "Amulet of Stamina (+2 END)", "Amulets", /obj/item/clothing/neck/elite_amulet/endurance, 450, "Grants +2 Endurance while worn.", stock = 3)
	add_offer("neck_per", "Amulet of Clarity (+2 PER)", "Amulets", /obj/item/clothing/neck/elite_amulet/perception, 450, "Grants +2 Perception while worn.", stock = 3)
	add_offer("neck_int", "Amulet of Acumen (+2 INT)", "Amulets", /obj/item/clothing/neck/elite_amulet/intelligence, 450, "Grants +2 Intelligence while worn.", stock = 3)
	add_offer("neck_cha", "Amulet of Presence (+2 CHA)", "Amulets", /obj/item/clothing/neck/elite_amulet/charisma, 450, "Grants +2 Charisma while worn.", stock = 3)
	add_offer("neck_lck", "Amulet of Fortune (+2 LCK)", "Amulets", /obj/item/clothing/neck/elite_amulet/fortune, 450, "Grants +2 Fortune while worn.", stock = 3)

	// --- High-End Weapons (500 - 1450 amna) ---
	add_offer("wep_knuck_silver", "Silver Knuckles", "Weapons", /obj/item/weapon/knuckles/silver, 500, "Silver-studded knuckles imbued with Nightlurkers Bane.", stock = 2)
	add_offer("wep_knuck_bsteel", "Blacksteel Knuckles", "Weapons", /obj/item/weapon/knuckles/blacksteel, 650, "Heavy blacksteel knuckles of extreme durability.", stock = 2)
	add_offer("wep_lrapier", "Lord's Rapier", "Weapons", /obj/item/weapon/sword/rapier/dec/lord, 1000, "Elegant silvered noble rapier.", stock = 2)
	add_offer("wep_gold_claymore", "Ravoxian Claymore", "Weapons", /obj/item/weapon/sword/long/greatsword/claymore/gold, 1150, "Uncraftable steel-and-gold templar greatsword.", stock = 2)
	add_offer("wep_decimator", "Decimator", "Weapons", /obj/item/weapon/sword/long/judgement/evil, 1250, "Blackened silver-gripped blade of dread renown.", stock = 2)
	add_offer("wep_vlord", "The Jaded Fang", "Weapons", /obj/item/weapon/sword/long/vlord, 1300, "Ancestral vampiric blade that drains life on hit.", stock = 2)
	add_offer("wep_deepduke", "Deep Duke's Staff", "Weapons", /obj/item/weapon/mace/goden/deepduke, 1350, "Heavy seaglass-and-metal bashing staff of immense integrity.", stock = 1)
	add_offer("wep_dreamaxe", "Otherworldly Axe", "Weapons", /obj/item/weapon/greataxe/dreamscape, 1450, "Cold, heavy greataxe renowned for its supreme parry.", stock = 1)

	// --- High-End Armor ---
	add_offer("arm_master_leather", "Masterwork Leather Armor", "Armor", /obj/item/clothing/armor/leather/masterwork, 350, "Light masterwork armor with broad crit protection.", stock = 3)
	add_offer("arm_bsteel_cuirass", "Blacksteel Plate", "Armor", /obj/item/clothing/armor/plate/blkknight, 550, "Medium blacksteel cuirass with shoulder guards.", stock = 2)
	add_offer("arm_bsteel_modern", "Blacksteel Half-Plate", "Armor", /obj/item/clothing/armor/plate/blacksteel/modern, 600, "Refined blacksteel half-plate with sloped pauldrons.", stock = 2)
	add_offer("arm_gold_heroic", "Golden Heroic Cuirass", "Armor", /obj/item/clothing/armor/cuirass/ornate/gold/heroic, 650, "Resplendent golden cuirass with tassets.", stock = 2)
	add_offer("arm_fluted_dec", "Decorated Plate Armor", "Armor", /obj/item/clothing/armor/plate/full/fluted/decorated, 700, "Steel full plate with golden fluting.", stock = 2)
	add_offer("arm_hussar", "Hussar's Plate Harness", "Armor", /obj/item/clothing/armor/plate/hussar, 750, "Ornate winged cavalry plate harness.", stock = 2)
	add_offer("arm_inq_duster", "Plated Inquisitorial Duster", "Armor", /obj/item/clothing/armor/medium/scale/inqcoat/armored/heavy, 750, "Heavy longcoat fitted over blessed plate.", stock = 2)
	add_offer("arm_bsteel_full", "Ancient Blacksteel Full Plate", "Armor", /obj/item/clothing/armor/plate/full/blacksteel, 850, "Full suit of ancient blacksteel plate.", stock = 2)
	add_offer("arm_samsibsa", "Samsiba-Cheolpan Scale Plate", "Armor", /obj/item/clothing/armor/plate/full/samsibsa, 900, "Kozakuran composite gilded-blacksteel scale plate.", stock = 2)
	add_offer("arm_dreamwalker", "Dreamwalker Full Plate", "Armor", /obj/item/clothing/armor/plate/full/dreamwalker, 900, "Ornate full plate of the Dreamwalkers.", stock = 2)
	add_offer("arm_vamp_maille", "Regal Maille", "Armor", /obj/item/clothing/armor/chainmail/iron/vampire, 950, "Crimson silk and enchanted gilt-bronze maille.", stock = 2)
	add_offer("arm_legate_bsteel", "Legate's Lorica Musculata", "Armor", /obj/item/clothing/armor/plate/full/blacksteel/legate, 950, "Sculpted imperial blacksteel full plate.", stock = 2)
	add_offer("arm_aonic_ornate", "Aonic Plate Armor", "Armor", /obj/item/clothing/armor/plate/full/fluted/ornate, 1050, "Blessed silver-fluted masterwork full plate.", stock = 2)

	// --- Long-Duration Elixirs (+2 stat for 30 min per 5u sip, 25u vial) ---
	add_offer("elix_str", "Elixir of Vigor (25u)", "Elixirs", /obj/item/reagent_containers/glass/bottle/vial/elite_elixir/strength, 250, "+2 Strength for 30 min per 5u sip.", stock = 5)
	add_offer("elix_spd", "Elixir of Swiftness (25u)", "Elixirs", /obj/item/reagent_containers/glass/bottle/vial/elite_elixir/speed, 250, "+2 Speed for 30 min per 5u sip.", stock = 5)
	add_offer("elix_con", "Elixir of Vitality (25u)", "Elixirs", /obj/item/reagent_containers/glass/bottle/vial/elite_elixir/constitution, 250, "+2 Constitution for 30 min per 5u sip.", stock = 5)
	add_offer("elix_end", "Elixir of Stamina (25u)", "Elixirs", /obj/item/reagent_containers/glass/bottle/vial/elite_elixir/endurance, 250, "+2 Endurance for 30 min per 5u sip.", stock = 5)
	add_offer("elix_per", "Elixir of Clarity (25u)", "Elixirs", /obj/item/reagent_containers/glass/bottle/vial/elite_elixir/perception, 250, "+2 Perception for 30 min per 5u sip.", stock = 5)
	add_offer("elix_int", "Elixir of Acumen (25u)", "Elixirs", /obj/item/reagent_containers/glass/bottle/vial/elite_elixir/intelligence, 250, "+2 Intelligence for 30 min per 5u sip.", stock = 5)
	add_offer("elix_cha", "Elixir of Presence (25u)", "Elixirs", /obj/item/reagent_containers/glass/bottle/vial/elite_elixir/charisma, 250, "+2 Charisma for 30 min per 5u sip.", stock = 5)
	add_offer("elix_lck", "Elixir of Fortune (25u)", "Elixirs", /obj/item/reagent_containers/glass/bottle/vial/elite_elixir/fortune, 250, "+2 Fortune for 30 min per 5u sip.", stock = 5)

	// --- Appraisal & Enchantment Scrolls ---
	add_offer("scroll_artifact_master", "Master Scroll of Artifact Appraisal", "Scrolls", /obj/item/artifact_identify_scroll/master, 250, "Full academic artifact appraisal scroll (reveals properties, rarity, and distortions).", stock = 7)
	add_offer("scroll_silver", "Scroll of Nightlurkers Bane", "Scrolls", /obj/item/elite_enchant_scroll/silver, 500, "Weapon enchant: bane against vampires and werewolves.", stock = 3)
	add_offer("scroll_shrink", "Scroll of Dimensional Shrink", "Scrolls", /obj/item/elite_enchant_scroll/dimensional_shrink, 650, "Item enchant: shrinks inside closed containers.", stock = 3)
	add_offer("scroll_frostveil", "Scroll of Frostveil", "Scrolls", /obj/item/elite_enchant_scroll/frostveil, 800, "Armor enchant: chills melee attackers.", stock = 2)
	add_offer("scroll_mana_cap", "Scroll of Mana Capacity", "Scrolls", /obj/item/elite_enchant_scroll/mana_capacity, 900, "Wearable enchant: increases max mana capacity.", stock = 2)
	add_offer("scroll_mana_reg", "Scroll of Mana Regeneration", "Scrolls", /obj/item/elite_enchant_scroll/mana_regeneration, 1000, "Wearable enchant: passively regenerates mana.", stock = 2)
	add_offer("scroll_phoenix", "Scroll of Phoenix Guard", "Scrolls", /obj/item/elite_enchant_scroll/phoenix_guard, 1050, "Armor enchant: ignites melee attackers.", stock = 2)
	add_offer("scroll_frostbite", "Scroll of Frostbite", "Scrolls", /obj/item/elite_enchant_scroll/frostbite, 1100, "Weapon enchant: applies frost on hit.", stock = 2)
	add_offer("scroll_lightning", "Scroll of Lightning", "Scrolls", /obj/item/elite_enchant_scroll/lightning, 1300, "Weapon enchant: chain lightning on hit.", stock = 2)
	add_offer("scroll_vampiric", "Scroll of Vampiric Drain", "Scrolls", /obj/item/elite_enchant_scroll/vampiric, 1500, "Weapon enchant: drains life on hit.", stock = 1)


/// Called after opening the UI, which can yield while the customer changes hands.
/proc/elite_shop_credit_coin(list/accounts, mob/living/carbon/human/customer, obj/item/coin/coin)
	if(QDELETED(customer) || QDELETED(coin) || !istype(coin) || istype(coin, /obj/item/coin/inqcoin) || !customer.is_holding(coin))
		return 0
	var/amount = coin.get_real_price()
	if(!rmh_city_integer(amount, 1, SHORT_REAL_LIMIT))
		return 0
	var/key = REF(customer)
	if(!rmh_city_integer((accounts[key] || 0) + amount, 1, SHORT_REAL_LIMIT))
		return 0
	accounts[key] += amount
	qdel(coin)
	return amount

/// Require an exact amount for both the custom deposit button and the deposit-all button.
/proc/elite_shop_deposit(list/accounts, mob/living/carbon/human/customer, amount)
	var/key = REF(customer)
	var/available = accounts[key]
	if(!isnum(available) || !rmh_city_integer(amount, 1, available))
		return null
	var/list/result = SStreasury.generate_money_account(amount, customer)
	if(!islist(result))
		return null
	accounts[key] = available - amount
	return result

/// Reserve the customer's entire counter balance during delivery. Keep it claimable on failure.
/proc/elite_shop_refund(list/accounts, mob/customer, turf/destination)
	var/key = REF(customer)
	var/amount = accounts[key]
	accounts -= key
	if(!isnum(amount) || amount <= 0)
		return 0
	if(!rmh_trade_dispense_coins(amount, destination))
		accounts[key] += amount
		to_chat(customer, span_warning("Your change could not be delivered. It is still available here."))
		return 0
	return amount

/// The interface sends a coin count for a chosen denomination, or a total in amna for mixed change.
/proc/elite_shop_withdraw(mob/living/carbon/human/customer, amount, denomination, turf/destination)
	var/static/list/coin_types = list(
		"ROLDON" = /obj/item/coin/platinum,
		"DANTER" = /obj/item/coin/gold,
		"CENTAUR" = /obj/item/coin/electrum,
		"TARAN" = /obj/item/coin/silver,
		"FANDAR" = /obj/item/coin/copper,
	)
	var/balance = elite_shop_get_balance(customer)
	if(isnull(balance) || !rmh_city_integer(amount, 1, balance))
		return 0
	var/obj/item/coin/coin_type
	if(!isnull(denomination))
		if(!istext(denomination) || !(denomination in coin_types))
			return 0
		coin_type = coin_types[denomination]
		amount *= initial(coin_type.sellprice)
	if(amount > balance || amount > SStreasury.treasury_value)
		return 0

	// Deliver and settle in one tick. A rejected debit reclaims exactly the new stacks.
	var/list/coins = rmh_trade_prepare_coins(amount, coin_type)
	if(!length(coins) || !rmh_trade_deliver_prepared(coins, destination))
		return 0
	if(!SStreasury.withdraw_money_account(amount, customer))
		QDEL_LIST(coins)
		return 0
	return amount

/// Returns the buyer's current bank balance, or null if they have no account.
/proc/elite_shop_get_balance(mob/living/carbon/human/buyer)
	if(!istype(buyer))
		return null
	var/account_key = SStreasury.resolve_bank_account_key(buyer)
	if(!account_key || !(account_key in SStreasury.bank_accounts))
		return null
	return SStreasury.bank_accounts[account_key]

/// Both terminals settle against the buyer's own cash and the exact quote shown by TGUI.
/proc/elite_shop_purchase_cash(mob/living/carbon/human/buyer, offer_id, expected_cost, list/accounts, turf/place_turf = null)
	if(!istype(buyer))
		return list("ok" = FALSE, "error" = "invalid_buyer")
	if(buyer.real_name in GLOB.outlawed_players)
		return list("ok" = FALSE, "error" = "outlaw")

	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	var/datum/elite_shop_offer/picked = catalog.get_offer(offer_id)
	if(!picked || !isnum(expected_cost) || picked.cost != expected_cost)
		return list("ok" = FALSE, "error" = "stale_offer")
	if(picked.stock == 0)
		return list("ok" = FALSE, "error" = "out_of_stock")
	var/key = REF(buyer)
	var/available = accounts[key]
	if(!isnum(available) || available < picked.cost)
		return list("ok" = FALSE, "error" = "insufficient_cash")

	var/turf/drop_turf = place_turf || get_turf(buyer)
	if(QDELETED(drop_turf) || drop_turf.density)
		return list("ok" = FALSE, "error" = "delivery_failed")
	var/bought_name = picked.name
	var/bought_cost = picked.cost
	var/is_custom = picked.is_custom
	var/obj/item/purchased
	var/delivered = FALSE
	accounts[key] -= bought_cost
	if(picked.stock > 0)
		picked.stock--
	try
		if(is_custom)
			purchased = picked.stored_item
			delivered = catalog.deliver_custom_item(picked, drop_turf)
		else if(ispath(picked.item_path, /obj/item))
			purchased = new picked.item_path(drop_turf)
			delivered = !QDELETED(purchased) && purchased.loc == drop_turf
	catch(var/exception/error)
		stack_trace("Armory delivery failed for [offer_id]: [error]")

	if(!delivered)
		accounts[key] += bought_cost
		if(!QDELETED(picked) && picked.stock >= 0)
			picked.stock++
		if(!is_custom && !QDELETED(purchased))
			qdel(purchased)
		return list("ok" = FALSE, "error" = "delivery_failed")

	SStreasury.give_money_treasury(bought_cost, "Treasury Elite Armory[is_custom ? " (Custom)" : ""]: [bought_name]")
	if(!place_turf)
		buyer.put_in_hands(purchased)
	return list("ok" = TRUE, "item" = purchased, "name" = bought_name, "cost" = bought_cost)

/// Static TGUI payload for Elite Shop: categories + immutable descriptions & base64 previews for standard items.
/// Sent once per UI open via ui_static_data() so ui_data() does not re-transmit 55 base64 PNGs every tick.
/proc/elite_shop_build_static_data()
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	if(catalog.standard_meta)
		return list("categories" = catalog.categories, "standard_meta" = catalog.standard_meta)
	var/list/standard_meta = list()
	for(var/datum/elite_shop_offer/offer as anything in catalog.offers)
		if(offer.is_custom)
			continue
		offer.ensure_preview()
		standard_meta[offer.id] = list(
			"name" = offer.name,
			"category" = offer.category,
			"desc" = offer.desc,
			"item_desc" = offer.item_desc,
			"preview" = offer.preview_icon,
		)
	catalog.standard_meta = standard_meta
	return list("categories" = catalog.categories, "standard_meta" = standard_meta)

/// Lightweight dynamic TGUI payload for Elite Shop (used by both the Banker NPC and the Treasury Armory Depot).
/proc/elite_shop_build_ui_data(mob/user, cash_available = 0)
	var/datum/elite_shop_catalog/catalog = get_elite_shop_catalog()
	var/list/offer_list = list()
	for(var/datum/elite_shop_offer/offer as anything in catalog.offers)
		if(offer.is_custom)
			if(QDELETED(offer.stored_item))
				catalog.offers -= offer
				qdel(offer)
				continue
			offer.ensure_preview()
			offer_list += list(list(
				"id" = offer.id,
				"name" = offer.name,
				"category" = offer.category,
				"desc" = offer.desc,
				"item_desc" = offer.item_desc,
				"cost" = offer.cost,
				"stock" = offer.stock,
				"is_custom" = TRUE,
				"added_by" = offer.added_by,
				"preview" = offer.preview_icon,
			))
		else
			offer_list += list(list(
				"id" = offer.id,
				"cost" = offer.cost,
				"stock" = offer.stock,
				"is_custom" = FALSE,
			))

	var/can_manage = ishuman(user) && can_manage_elite_custom_stock(user)
	var/list/held_candidates = list()
	if(can_manage)
		var/mob/living/carbon/human/official = user
		for(var/obj/item/held in official.held_items)
			if(!held)
				continue
			var/refusal = elite_shop_custom_item_refusal(held)
			held_candidates += list(list(
				"ref" = REF(held),
				"name" = held.name,
				"suggested_price" = max(50, held.get_real_price() * 2),
				"refusal" = refusal,
			))

	return list(
		"cash" = max(0, floor(cash_available)),
		"offers" = offer_list,
		"can_manage_custom" = can_manage ? TRUE : FALSE,
		"held_items" = held_candidates,
	)
