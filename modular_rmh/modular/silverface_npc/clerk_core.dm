// ============================================================================
// SILVERFACE NPC MERCHANT CLERK
// Immortal Waterdeep Guild shopkeeper who tends the Silverface counter,
// sells public imports and local merchant warehouse stock, can be sent by
// the player Merchant to walk upstairs or sleep in the merchant quarters, and
// pays out shift earnings with a heavy treasury tax.
// ============================================================================

#define SILVERFACE_DUTY_COUNTER "counter"
#define SILVERFACE_DUTY_RESTING "resting"
#define SILVERFACE_DUTY_SLEEPING "sleeping"
#define SILVERFACE_DUTY_RETURNING "returning"
#define SILVERFACE_DUTY_RECALLED "recalled"
#define SILVERFACE_DUTY_WAITING "waiting"
#define SILVERFACE_BELL_WAIT (15 MINUTES)
#define SILVERFACE_DUTY_FETCHING "fetching"

#define SILVERFACE_NPC_TREASURY_TAX_PCT 40
#define SILVERFACE_MARKUP_MIN 10
#define SILVERFACE_MARKUP_MAX 100
#define SILVERFACE_DEFAULT_MARKUP 50
#define SILVERFACE_MAX_SHIFT_EARNINGS 16000000
#define SILVERFACE_STEP_DELAY (0.35 SECONDS)
#define SILVERFACE_STORAGE_RADIUS 16
#define SILVERFACE_STROLL_RADIUS 8
#define SILVERFACE_MAX_PATH_FAILURES 3
#define SILVERFACE_PATH_TIMEOUT (10 SECONDS)
#define SILVERFACE_MAX_CART_LINES 15
#define SILVERFACE_MAX_CART_QTY 25
#define SILVERFACE_HAGGLE_DURATION (15 MINUTES)
#define SILVERFACE_HAGGLE_COOLDOWN (60 MINUTES)
#define SILVERFACE_MAX_SALES_LOG 15
#define SILVERFACE_SCHEDULE_ALWAYS "always"
#define SILVERFACE_SCHEDULE_DAY "day"

GLOBAL_LIST_EMPTY(silverface_merchants)

/// Safely parses a numeric parameter from TGUI JSON (handles both native numbers and numeric strings).
/proc/silverface_parse_num(raw)
	if(isnum(raw))
		return raw
	if(istext(raw))
		return text2num(raw)
	return null

/datum/outfit/silverface_clerk
	name = "Waterdeep Guild Clerk"
	head = /obj/item/clothing/head/chaperon/colored/greyscale/silk/random
	neck = /obj/item/clothing/neck/mercator
	armor = /obj/item/clothing/shirt/robe/merchant
	shirt = /obj/item/clothing/shirt/tunic/noblecoat
	pants = /obj/item/clothing/pants/tights/colored/black
	shoes = /obj/item/clothing/shoes/nobleboot
	belt = /obj/item/storage/belt/leather/suspenders
	ring = /obj/item/clothing/ring/gold/guild_mercator

/mob/living/simple_animal/silverface_merchant
	name = "Guild Clerk"
	desc = "A guild-licensed shopkeeper employed by the Waterdeep Merchant's Guild. Stands behind the counter to serve citizens, and answers to the Waterdeep Guild Merchant."
	unique_name = FALSE
	maxHealth = 1000
	health = 1000
	status_flags = GODMODE
	damage_coeff = list(BRUTE = 0, BURN = 0, TOX = 0, CLONE = 0, STAMINA = 0, OXY = 0)
	anchored = TRUE
	density = TRUE
	move_resist = INFINITY
	mob_biotypes = MOB_ORGANIC | MOB_HUMANOID
	speed = 1
	cmode = FALSE
	wander = FALSE
	response_help_continuous = "speaks with"
	response_help_simple = "speak with"

	/// Shared trade warehouse network ID (matches GOLDFACE / SILVERFACE).
	var/trade_warehouse_id = "waterdeep_merchant_main"
	/// Current duty, including both stockroom trips.
	var/duty_state = SILVERFACE_DUTY_COUNTER
	/// Trading point / shop area this clerk is bound to.
	var/area/shop_area
	/// Auto-detected counter table inside the shop area.
	var/datum/weakref/counter_table_ref
	/// Assigned counter turf (behind the counter table) and facing direction.
	var/turf/counter_turf
	var/counter_dir = SOUTH
	/// Optional custom rest turf inside merchant quarters; falls back to nearby bed/area.
	var/turf/rest_turf
	/// Area where the clerk is allowed to wander and rest when off-duty.
	var/area/rest_area
	/// Current bed the clerk is heading to or sleeping in.
	var/datum/weakref/target_bed_ref
	/// A night shift change waits for the current trade to settle.
	var/sleep_after_trade = FALSE
	/// Temporary off-duty target. Automatic choices never overwrite the assigned quarters.
	var/turf/break_destination
	var/next_counter_scan = 0
	var/next_storage_scan = 0
	/// Connected rooms are shared by staff, actions and deadlines belong to one clerk.
	var/datum/silverface_layout/shop_layout
	var/datum/weakref/work_target
	var/work_action
	var/work_until = 0
	var/next_work_time = 0
	/// The bell starts this deadline only after the clerk reaches the post.
	var/await_orders_until = 0
	/// During a walk, pause and look around occasionally, without a second timer.
	var/next_glance_time = 0
	/// Linger on one floor for a few stops before visiting the other.
	var/stops_before_stairs = 0
	/// Cooldown for ambient overhead lines and movement pauses.
	var/next_ambient_time = 0
	var/next_wander_time = 0
	var/next_counter_stroll_time = 0
	/// Private copy of the route and a single outstanding step timer.
	var/list/turf/current_path = list()
	var/turf/path_target_turf
	var/path_min_dist = 0
	var/path_busy = FALSE
	/// Route building and step timers can both outlive a change of duty.
	var/path_generation = 0
	var/path_index = 1
	var/path_failures = 0
	var/path_retry_at = 0
	var/path_progress_deadline = 0
	var/turf/blocked_step
	var/move_step_timer
	/// Short-lived fallback while the initial floor plan is being prepared.
	var/list/datum/weakref/cached_shop_storages = list()
	/// Active cart order currently being fetched from stockroom cabinets/crates.
	var/list/active_order = null
	/// Outstanding trade legs must expire even when distant mobs stop receiving Life.
	var/trip_deadline_timer
	/// Optional forced personality typepath; randomized among the 5 guild clerks on spawn if null.
	var/personality_type = null
	/// Active personality datum defining name, species, appearance, buyback rules, and RU/EN dialogue.
	var/datum/clerk_personality/personality
	/// Active buyback order currently being stowed into storage before paying the seller.
	var/list/active_buyback = null
	/// True while a purchase batch is being staged/delivered.
	var/sale_in_progress = FALSE

	/// Configurable service markup (%) added on top of raw import pack cost (default 50%).
	var/markup_pct = SILVERFACE_DEFAULT_MARKUP
	/// Heavy treasury tax (%) deducted when the Merchant collects the clerk's shift earnings.
	var/shift_treasury_tax_pct = SILVERFACE_NPC_TREASURY_TAX_PCT
	/// Whether public faction imports are currently offered by this clerk.
	var/sell_imports = TRUE
	/// Full list of public Silverface supply categories available to toggle.
	var/list/all_public_cats = list(
		"Storage",
		"Drinks",
		"Food",
		"Jewelry",
		"Instruments",
		"Luxury",
		"Intimate Toys",
		"Bondage Gear",
		"Livestock",
		"Seeds",
		"Tools",
		"Medicine",
		"Misc",
	)
	/// Active subset of public categories enabled by the player Merchant.
	var/list/enabled_cats = list()

	/// Physical coins currently handed to the clerk, isolated per customer by REF(user).
	var/list/customer_cash = list()
	/// Last dialogue reaction per user: REF(user) -> list("event" = ..., "index" = ..., "custom_en" = ..., "custom_ru" = ...).
	var/list/customer_reaction = list()
	/// Per-customer temporary haggle price modifier: REF(user) -> list("mod_pct" = -20..+25, "expires" = time, "cooldown" = time).
	var/list/customer_haggle = list()
	/// Per-customer temporary charm bonus from gifted items: REF(user) -> list("bonus" = int, "expires" = time, "item_name" = text).
	var/list/customer_gift_bonus = list()
	/// Preferred opening TGUI tab per user (set by radial menu choice: "counter" or "manage").
	var/list/customer_open_tab = list()
	/// Clerk's innate bargaining charisma rolled on spawn (10-14) for opposed charisma checks.
	var/clerk_charisma = 12
	/// Species & racial/gender haggle compatibility hooks (ready for future race-relations expansion).
	var/clerk_species_path = /datum/species/human
	var/list/favored_species = list()
	var/list/disliked_species = list()
	var/list/refused_species = list()
	/// Anti-spam cooldown for in-world voice lines.
	var/next_bark_time = 0
	/// Cached radial menu icons matching faction traders.
	var/static/list/radial_icons_cache = list()
	/// Cached flat portrait PNG for TGUI banner.
	var/fallback_portrait = null

	/// Accumulated earnings made by the clerk during the shift (awaiting payout to Merchant).
	var/shift_earnings = 0
	/// Lifetime shift metrics for business discussion.
	var/sales_count = 0
	var/total_gross_sales = 0
	var/total_paid_to_merchant = 0
	var/total_tax_to_treasury = 0
	/// Recent shift sales ring-buffer (last SILVERFACE_MAX_SALES_LOG entries) for management UI.
	var/list/sales_log = list()
	/// Automatic shift schedule: "always" (24/7) or "day" (sleeps at night, opens at dawn).
	var/schedule_mode = SILVERFACE_SCHEDULE_ALWAYS
	/// TRUE while visually carrying a fetched order parcel back to the counter table.
	var/carrying_parcel = FALSE
	/// Created once per outfit, aligned to the same hand offsets as a player.
	var/list/parcel_overlays

	/// Bilingual short dialogue pools keyed by event_key -> list("en" = list(...), "ru" = list(...)).
	var/static/list/dialogue_lines = list(
		"greeting" = list(
			"en" = list(
				"Good day. Looking for something from the list?",
				"Come in. Put your coin on the desk when you're ready.",
				"Hello. What can I get for you?",
			),
			"ru" = list(
				"Добрый день. Ищете что-то по списку?",
				"Заходите. Монеты кладите на край стола, когда выберете.",
				"Здравствуйте. Что вам нужно?",
			),
		),
		"off_duty" = list(
			"en" = list(
				"I'm off the counter for a bit. Check back later.",
				"Taking a short break right now.",
				"Counter's closed for a while. Catch me when I'm back.",
			),
			"ru" = list(
				"Я сейчас не за прилавком. Загляните попозже.",
				"У меня небольшой перерыв.",
				"Лавка пока закрыта. Подходите, когда вернусь.",
			),
		),
		"sleeping" = list(
			"en" = list(
				"*sleeps quietly*",
				"*breathes steadily in his sleep*",
			),
			"ru" = list(
				"*тихо спит*",
				"*ровно дышит во сне*",
			),
		),
		"coin_given" = list(
			"en" = list(
				"Counted. Pick what you need from the list.",
				"Alright, got your coin here. Go ahead.",
			),
			"ru" = list(
				"Пересчитал. Выбирайте, что нужно.",
				"Хорошо, монеты у меня. Смотрите список.",
			),
		),
		"buy" = list(
			"en" = list(
				"Here you go.",
				"All set.",
				"Done. Noted it in the shift book.",
			),
			"ru" = list(
				"Держите, всё готово.",
				"Готово. Забирайте.",
				"Хорошо. Записал в книгу смены.",
			),
		),
		"order_accepted" = list(
			"en" = list(
				"Alright, give me a minute to check the crates in back.",
				"Got the list. I'll go fetch it from storage.",
			),
			"ru" = list(
				"Хорошо, минуту - схожу проверю ящики на складе.",
				"Записал. Сейчас принесу со склада.",
			),
		),
		"rummaging" = list(
			"en" = list(
				"*looks through the crates*",
				"*checks the tags on a shipping crate*",
			),
			"ru" = list(
				"*перебирает вещи в ящике*",
				"*сверяет бирки на ящиках*",
			),
		),
		"order_delivered" = list(
			"en" = list(
				"Your order is ready. Take a look.",
				"Got it all from the back. Count it if you like.",
			),
			"ru" = list(
				"Ваш заказ готов. Посмотрите.",
				"Принёс со склада. Можете пересчитать.",
			),
		),
		"order_busy" = list(
			"en" = list(
				"One moment - finishing another order first.",
			),
			"ru" = list(
				"Минуту - я пока с другим заказом.",
			),
		),
		"haggle_win" = list(
			"en" = list(
				"Fair enough. I can knock a little off.",
				"Alright, let's settle at a lower price.",
			),
			"ru" = list(
				"Резонно. Могу немного уступить.",
				"Хорошо, пусть будет чуть дешевле.",
			),
		),
		"haggle_crit" = list(
			"en" = list(
				"Alright, you make a strong case. I'll drop it more than I meant to.",
			),
			"ru" = list(
				"Ладно, убедили. Скину больше, чем собирался.",
			),
		),
		"haggle_fail" = list(
			"en" = list(
				"No, I can't go that low. The price stands higher now.",
				"That's not a serious offer. I'll have to raise it for a while.",
			),
			"ru" = list(
				"Нет, ниже я не спущу. Теперь цена для вас выше.",
				"Так не пойдёт. Придётся накинуть сверху.",
			),
		),
		"haggle_apology_win" = list(
			"en" = list(
				"Alright, forget it. Back to the usual prices.",
			),
			"ru" = list(
				"Ладно, проехали. Возвращаю обычные цены.",
			),
		),
		"haggle_apology_fail" = list(
			"en" = list(
				"Maybe later. I'm not in the mood to re-figure it now.",
			),
			"ru" = list(
				"Как-нибудь позже. Пока оставлю как есть.",
			),
		),
		"haggle_cooldown" = list(
			"en" = list(
				"We already settled the terms for this hour.",
			),
			"ru" = list(
				"Мы уже обсудили цены на этот час.",
			),
		),
		"haggle_refused" = list(
			"en" = list(
				"The listed price stands. I won't haggle on this.",
			),
			"ru" = list(
				"Цена по списку не меняется. Торговаться не буду.",
			),
		),
		"no_cash" = list(
			"en" = list(
				"Not enough coin on the desk for that.",
				"Short a bit. Put the rest on the counter first.",
			),
			"ru" = list(
				"На столе не хватает монет.",
				"Немного не хватает. Доложите сначала.",
			),
		),
		"sent_rest" = list(
			"en" = list(
				"Alright. I'll step away for a bit.",
				"Understood. Going to take a breather.",
			),
			"ru" = list(
				"Хорошо. Отойду немного от прилавка.",
				"Понял. Пойду передохну.",
			),
		),
		"sent_sleep" = list(
			"en" = list(
				"Alright, I'll turn in for a while. Call when you need me.",
				"Heading upstairs to rest. Wake me if the shop should open.",
			),
			"ru" = list(
				"Хорошо, пойду прилягу. Позовите, когда понадоблюсь.",
				"Пойду отдохну. Разбудите, если нужно открыть лавку.",
			),
		),
		"called_back" = list(
			"en" = list(
				"Coming. Heading back to the desk.",
				"Alright, back to work.",
			),
			"ru" = list(
				"Иду. Возвращаюсь за прилавок.",
				"Хорошо, возвращаюсь к делу.",
			),
		),
		"arrived_counter" = list(
			"en" = list(
				"Back at the counter.",
				"I'm here. Shop's open.",
			),
			"ru" = list(
				"Я на месте.",
				"Вернулся за прилавок. Лавка открыта.",
			),
		),
		"prices_updated" = list(
			"en" = list(
				"Noted. I'll update the ledger prices.",
				"Alright, new markup is set.",
			),
			"ru" = list(
				"Понял. Поправлю цены в книге.",
				"Хорошо, новую наценку учту.",
			),
		),
		"goods_updated" = list(
			"en" = list(
				"Got it. I'll stick to the updated list.",
				"Alright, only offering what's marked.",
			),
			"ru" = list(
				"Принято. Буду держать только отмеченный список.",
				"Хорошо, лишнего выставлять не стану.",
			),
		),
		"payout" = list(
			"en" = list(
				"Here's the shift take. The treasury already took its cut.",
				"Settled the box. Your share is here, tax went to the town.",
			),
			"ru" = list(
				"Вот выручка за смену. Долю казны уже отложил.",
				"Смену свёл. Твоя часть здесь, налог ушёл городу.",
			),
		),
		"payout_empty" = list(
			"en" = list(
				"Nothing in the box yet.",
			),
			"ru" = list(
				"В кассе пока пусто.",
			),
		),
		"outlaw" = list(
			"en" = list(
				"I can't serve someone on the Watch's list. Sorry.",
			),
			"ru" = list(
				"Извините, но по списку стражи я вас обслуживать не могу.",
			),
		),
		"buyback_accept" = list(
			"en" = list("I'll put this in the crate and bring your coin."),
			"ru" = list("Уберу это в ящик и принесу расчёт."),
		),
		"buyback_done" = list(
			"en" = list(
				"All put away. Here's your coin.",
			),
			"ru" = list(
				"Убрал в ящик. Вот расчёт.",
			),
		),
		"ambient_counter" = list(
			"en" = list(
				"*flips a page in the ledger*",
				"*straightens a stack of notes*",
				"*leans slightly on the counter*",
				"Hmm... well now...",
			),
			"ru" = list(
				"*перелистывает страницу в книге*",
				"*ровняет стопку записок*",
				"*спокойно опирается о край прилавка*",
				"Пу-пу-пу...",
				"М-да... хм-м-м...",
			),
		),
		"ambient_rest" = list(
			"en" = list(
				"*stretches quietly*",
				"*looks out toward the street*",
				"*checks his coat pocket*",
				"Hmm...",
			),
			"ru" = list(
				"*тихо разминает спину*",
				"*смотрит в сторону улицы*",
				"*проверяет карман камзола*",
				"М-да... тихо сегодня.",
				"Пу-пу-пу...",
			),
		),
		"ambient_sleep" = list(
			"en" = list(
				"*sleeps quietly*",
				"*turns over in his sleep*",
			),
			"ru" = list(
				"*тихо спит*",
				"*переворачивается во сне*",
			),
		),
		"gift_loved" = list(
			"en" = list(
				"Oh... thank you. That's genuinely kind of you.",
				"I appreciate that. I'll keep it right here behind the desk.",
			),
			"ru" = list(
				"О... спасибо. Приятно, нечасто так радуют.",
				"Благодарю. Отложу это себе за прилавок.",
			),
		),
		"gift_ignored" = list(
			"en" = list(
				"I don't really need that, thanks.",
			),
			"ru" = list(
				"Мне это ни к чему, спасибо.",
			),
		),
	)

	/// Feminine Russian grammatical overrides for fallback lines when gender == FEMALE.
	var/static/list/dialogue_lines_female = list(
		"sleeping" = list("*тихо спит*", "*ровно дышит во сне*"),
		"coin_given" = list("Пересчитала. Выбирайте, что нужно.", "Хорошо, монеты у меня. Смотрите список."),
		"buy" = list("Держите, всё готово.", "Готово. Забирайте.", "Хорошо. Записала в книгу смены."),
		"order_accepted" = list("Хорошо, минуту - схожу проверю ящики на складе.", "Записала. Сейчас принесу со склада."),
		"order_delivered" = list("Ваш заказ готов. Посмотрите.", "Принесла со склада. Можете пересчитать."),
		"haggle_crit" = list("Ладно, убедили. Скину больше, чем собиралась."),
		"haggle_fail" = list("Нет, ниже я не спущу. Теперь цена для вас выше.", "Так не пойдёт. Придётся накинуть сверху."),
		"sent_rest" = list("Хорошо. Отойду немного от прилавка.", "Поняла. Пойду передохну."),
		"sent_sleep" = list("Хорошо, пойду прилягу. Позовите, когда понадоблюсь.", "Пойду отдохну. Разбудите, если нужно открыть лавку."),
		"arrived_counter" = list("Я на месте.", "Вернулась за прилавок. Лавка открыта."),
		"prices_updated" = list("Поняла. Поправлю цены в книге.", "Хорошо, новую наценку учту."),
		"payout" = list("Вот выручка за смену. Долю казны уже отложила.", "Смену свела. Твоя часть здесь, налог ушёл городу."),
		"buyback_accept" = list("Уберу это в ящик и принесу расчёт."),
		"buyback_done" = list("Убрала в ящик. Вот расчёт."),
		"ambient_rest" = list("*тихо разминает спину*", "*смотрит в сторону улицы*", "*поправляет подол*", "М-да... тихо сегодня.", "Пу-пу-пу..."),
		"ambient_sleep" = list("*тихо спит*", "*переворачивается во сне*"),
	)

/mob/living/simple_animal/silverface_merchant/Initialize(mapload)
	. = ..()
	GLOB.silverface_merchants += src
	status_flags |= GODMODE
	anchored = FALSE
	move_resist = INFINITY
	enabled_cats = all_public_cats.Copy()
	counter_turf = get_turf(src)
	counter_dir = dir
	next_counter_stroll_time = world.time + 10 SECONDS
	shop_area = get_area(counter_turf)
	rest_area = shop_area
	if(!personality_type)
		personality_type = pick(
			/datum/clerk_personality/albrecht,
			/datum/clerk_personality/mirella,
			/datum/clerk_personality/dorgar,
			/datum/clerk_personality/seraphina,
			/datum/clerk_personality/skrix,
		)
	personality = new personality_type()
	if(name == initial(name))
		name = personality.name_en
	desc = personality.desc_en
	gender = personality.gender
	clerk_species_path = personality.species_path
	favored_species = personality.favored_species.Copy()
	disliked_species = personality.disliked_species.Copy()
	refused_species = personality.refused_species.Copy()
	clerk_charisma = rand(personality.clerk_charisma_min, personality.clerk_charisma_max)

	if(!length(radial_icons_cache))
		radial_icons_cache = list(
			"trade" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_buy"),
			"sell" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_sell"),
			"haggle" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_talk"),
			"manage" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_storage"),
			"charm" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_talk"),
			"hard_bargain" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_buying"),
			"apologize" = image(icon = 'icons/hud/radial.dmi', icon_state = "radial_yes"),
		)

	INVOKE_ASYNC(src, PROC_REF(build_clerk_appearance))
	next_work_time = world.time + rand(10 SECONDS, 18 SECONDS)
	// Delay table detection slightly on mapload so map tables have finished initializing.
	if(mapload)
		addtimer(CALLBACK(src, PROC_REF(auto_detect_counter_post), TRUE), 1 SECONDS)
	else
		auto_detect_counter_post(TRUE)
	// Build the shared floor plan before the first customer asks for upstairs stock.
	addtimer(CALLBACK(src, PROC_REF(get_shop_layout)), 2 SECONDS)
	RegisterSignal(src, COMSIG_ATOM_CLICKEDON, PROC_REF(on_counter_click))
	RegisterSignal(SSdcs, COMSIG_GLOB_TIME_OF_DAY_CHANGED, PROC_REF(on_time_of_day_changed))
	get_merchant_warehouse()

/mob/living/simple_animal/silverface_merchant/Destroy()
	GLOB.silverface_merchants -= src
	UnregisterSignal(src, COMSIG_ATOM_CLICKEDON)
	UnregisterSignal(SSdcs, COMSIG_GLOB_TIME_OF_DAY_CHANGED)
	stop_pathing()
	set_carrying_parcel(FALSE)
	cancel_active_order(silent = TRUE)
	cancel_active_buyback(silent = TRUE)
	unbuckle_from_bed()
	return_all_customer_cash()
	QDEL_NULL(personality)
	customer_reaction.Cut()
	customer_haggle.Cut()
	customer_gift_bonus.Cut()
	customer_open_tab.Cut()
	sales_log.Cut()
	release_shop_layout()
	cached_shop_storages.Cut()
	return ..()

/// Only the graphics are worn. No physical container or stock is spawned.
/mob/living/simple_animal/silverface_merchant/proc/prepare_parcel_overlays(list/hand_offset)
	var/mutable_appearance/front = mutable_appearance(silverface_crate_inhand(FALSE), layer = -HANDS_LAYER)
	var/mutable_appearance/back = mutable_appearance(silverface_crate_inhand(TRUE), layer = -HANDS_BEHIND_LAYER)
	if(hand_offset)
		front.pixel_x = hand_offset[1]
		front.pixel_y = hand_offset[2]
		back.pixel_x = front.pixel_x
		back.pixel_y = front.pixel_y
	parcel_overlays = list(back, front)

/mob/living/simple_animal/silverface_merchant/proc/set_carrying_parcel(carrying)
	carrying = !!carrying
	if(carrying_parcel == carrying)
		return
	carrying_parcel = carrying
	if(!parcel_overlays)
		prepare_parcel_overlays()
	if(carrying_parcel)
		add_overlay(parcel_overlays)
	else
		cut_overlay(parcel_overlays)

/// Records a completed sale in the bounded shift sales log (newest first).
/mob/living/simple_animal/silverface_merchant/proc/record_shift_sale(buyer_name, item_name, price)
	if(!length(item_name))
		return
	var/entry_time = "[round(world.time / (1 MINUTES))]m"
	var/list/entry = list(
		"buyer" = buyer_name || "Citizen",
		"item" = item_name,
		"price" = price,
		"time" = entry_time,
	)
	sales_log.Insert(1, list(entry))
	if(length(sales_log) > SILVERFACE_MAX_SALES_LOG)
		sales_log.Cut(SILVERFACE_MAX_SALES_LOG + 1)

/mob/living/simple_animal/silverface_merchant/proc/build_clerk_appearance()
	if(QDELETED(src))
		return
	var/mob/living/carbon/human/dummy/dummy = new()
	dummy.gender = gender
	var/sp_path = personality?.appearance_species_path || personality?.species_path || /datum/species/human
	dummy.set_species(sp_path, icon_update = FALSE)
	dummy.dna.features["body_build"] = dummy.dna.species.get_default_body_build(dummy.gender)
	dummy.stat = DEAD
	dummy.cmode = FALSE
	dummy.skin_tone = personality ? personality.skin_tone : pick(SKIN_TONE_WHITE2, SKIN_TONE_WHITE3, SKIN_TONE_TAN)
	if(personality?.hair_style)
		dummy.set_hair_style(personality.hair_style, FALSE)
	dummy.set_hair_color(personality ? personality.hair_color : pick("#513633", "#8A5A2B", "#2D2322", "#B45832"), FALSE)
	if(personality?.facial_hair_style)
		var/datum/bodypart_feature/hair/facial/beard = dummy.get_bodypart_feature_of_slot(BODYPART_FEATURE_FACIAL_HAIR)
		if(beard)
			beard.hair_color = personality.facial_hair_color || personality.hair_color
			beard.set_accessory_type(personality.facial_hair_style, beard.hair_color, dummy)
	dummy.set_eye_color(personality ? personality.eye_color : pick("#4A6B4A", "#5C4033", "#3D5A80"), updates_body = FALSE)
	dummy.update_organ_colors()
	var/outfit_type = (personality && personality.outfit_path) ? personality.outfit_path : /datum/outfit/silverface_clerk
	dummy.equipOutfit(outfit_type, visuals_only = TRUE)
	dummy.update_body()
	dummy.update_body_parts(TRUE)
	if(!QDELETED(src))
		icon_state = ""
		appearance_flags |= KEEP_TOGETHER
		copy_overlays(dummy, cut_old = TRUE)
		var/list/offsets = dummy.get_offset_features()
		var/list/hand_offset = offsets?[OFFSET_HANDS]
		if(!hand_offset && istype(dummy.dna.species, /datum/species/kobold))
			hand_offset = dummy.dna.species.offset_features_f[OFFSET_HANDS]
		prepare_parcel_overlays(hand_offset)
		if(carrying_parcel)
			add_overlay(parcel_overlays)
		fallback_portrait = null
	qdel(dummy)

/mob/living/simple_animal/silverface_merchant/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/namespaced/clerk_portraits))

/mob/living/simple_animal/silverface_merchant/proc/get_custom_portrait_url(mood = "idle")
	if(!personality)
		return null
	var/datum/asset/simple/namespaced/clerk_portraits/pack = get_asset_datum(/datum/asset/simple/namespaced/clerk_portraits)
	if(!pack || !length(pack.assets))
		return null
	var/filename = "[personality.id]_[mood].png"
	if(!(filename in pack.assets))
		filename = "[personality.id]_idle.png"
	var/datum/asset_cache_item/portrait = pack.assets[filename]
	if(!portrait)
		return null
	return SSassets.transport.get_asset_url(filename, portrait)

/mob/living/simple_animal/silverface_merchant/proc/ensure_fallback_portrait()
	if(fallback_portrait)
		return fallback_portrait
	var/icon/flat = getFlatIcon(src, SOUTH, no_anim = TRUE)
	if(flat)
		fallback_portrait = "data:image/png;base64,[icon2base64(flat)]"
	return fallback_portrait

/mob/living/simple_animal/silverface_merchant/death(gibbed)
	if(status_flags & GODMODE)
		health = maxHealth
		return FALSE
	return ..()

/mob/living/simple_animal/silverface_merchant/grabbedby(mob/living/carbon/user, suppress_message = FALSE, item_override)
	if(!suppress_message && user)
		to_chat(user, span_warning("[src] politely steps out of your grasp."))
	return FALSE

// ----------------------------------------------------------------------------
// PROPRIETOR & LANGUAGE HELPERS
// ----------------------------------------------------------------------------
/// TRUE for roles allowed to manage this clerk: Merchant, Banker, or Town Leadership (Lord / Burgmeister / Councilor).
/mob/living/simple_animal/silverface_merchant/proc/is_proprietor(mob/user)
	if(!ishuman(user))
		return FALSE
	var/mob/living/carbon/human/H = user
	var/datum/job/role = H.mind?.assigned_role
	if(is_merchant_job(role) || H.job == "Merchant")
		return TRUE
	if(is_banker_job(role) || is_lord_job(role) || is_burgmeister_job(role))
		return TRUE
	if(istype(role, /datum/job/councilor) || istype(role, /datum/job/advclass/councilor))
		return TRUE
	return FALSE

/// A dossier grants no authority to manage a shop or summon its staff.
/mob/living/simple_animal/silverface_merchant/proc/can_view_dossier(mob/user)
	var/datum/job/role = user?.mind?.assigned_role
	return is_merchant_job(role) || is_banker_job(role) || is_lord_job(role) || is_burgmeister_job(role) || istype(role, /datum/job/councilor) || istype(role, /datum/job/advclass/councilor) || istype(role, /datum/job/advclass/servant/maid)

/mob/living/simple_animal/silverface_merchant/proc/get_merchant_warehouse()
	return rmh_trade_warehouse(trade_warehouse_id, "merchant", src)

/mob/living/simple_animal/silverface_merchant/proc/show_overhead_line(line_en, line_ru = null)
	if((!line_en && !line_ru) || world.time < next_bark_time)
		return
	next_bark_time = world.time + 2 SECONDS
	var/lang_type = /datum/language/common
	for(var/mob/viewer in viewers(7, src))
		if(!viewer.client)
			continue
		var/pref_lang = get_preferred_ui_language(viewer)
		var/msg = (pref_lang == "ru" && line_ru) ? line_ru : (line_en || line_ru)
		if(!msg)
			continue
		if(copytext(msg, 1, 2) == "*")
			var/emote_text = trim(replacetext(msg, "*", ""))
			if(length(emote_text))
				viewer.create_chat_message(src, null, emote_text, list("emote"))
		else
			viewer.create_chat_message(src, lang_type, msg, list(speech_span))

/mob/living/simple_animal/silverface_merchant/proc/bark(msg)
	show_overhead_line(msg, msg)

/mob/living/simple_animal/silverface_merchant/proc/get_dialogue_line(event_key, index = 1, lang = "en")
	if(personality)
		var/p_line = personality.get_line(event_key, index, lang)
		if(p_line)
			return p_line
	if(lang == "ru" && gender == FEMALE)
		var/list/fem_pool = dialogue_lines_female[event_key]
		if(islist(fem_pool) && length(fem_pool))
			var/fem_idx = ((max(1, index) - 1) % length(fem_pool)) + 1
			return fem_pool[fem_idx]
	var/list/entry = dialogue_lines[event_key]
	if(!islist(entry))
		entry = dialogue_lines["greeting"]
	var/list/pool = entry?[lang] || entry?["en"]
	if(!islist(pool) || !length(pool))
		return ""
	var/safe_idx = ((max(1, index) - 1) % length(pool)) + 1
	return pool[safe_idx]

/mob/living/simple_animal/silverface_merchant/proc/set_reaction(mob/user, event_key, speak_in_world = FALSE, custom_en = null, custom_ru = null)
	var/list/entry = (personality && islist(personality.lines[event_key])) ? personality.lines[event_key] : dialogue_lines[event_key]
	var/list/en_pool = entry?["en"]
	var/idx = islist(en_pool) && length(en_pool) ? rand(1, length(en_pool)) : 1
	if(user)
		customer_reaction[REF(user)] = list(
			"event" = event_key,
			"index" = idx,
			"custom_en" = custom_en,
			"custom_ru" = custom_ru,
		)
	if(speak_in_world)
		var/line_en = custom_en || get_dialogue_line(event_key, idx, "en")
		var/line_ru = custom_ru || get_dialogue_line(event_key, idx, "ru")
		show_overhead_line(line_en, line_ru)

/mob/living/simple_animal/silverface_merchant/proc/get_user_reaction_line(mob/user, lang = "en")
	var/list/rec = user ? customer_reaction[REF(user)] : null
	if(islist(rec))
		if(lang == "ru" && rec["custom_ru"])
			return rec["custom_ru"]
		if(rec["custom_en"])
			return rec["custom_en"]
		return get_dialogue_line(rec["event"], rec["index"], lang)
	var/default_event = (duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : ((duty_state == SILVERFACE_DUTY_RESTING) ? "off_duty" : "greeting")
	return get_dialogue_line(default_event, 1, lang)

// ----------------------------------------------------------------------------
// PER-CUSTOMER CASH ISOLATION
// ----------------------------------------------------------------------------
/// No client-supplied amount or item reference. Take one stack, active hand first.
/mob/living/simple_animal/silverface_merchant/proc/deposit_held_coins(mob/living/carbon/human/customer)
	if(!istype(customer) || duty_state != SILVERFACE_DUTY_COUNTER || trade_in_progress())
		return FALSE
	if(!isturf(customer.loc) || customer.z != z || get_dist(src, customer) > 2 || !(src in dview(2, customer.loc)))
		set_reaction(customer, "greeting", custom_en = "Step up to the counter to hand me your coins.", custom_ru = "Подойдите к прилавку, чтобы передать монеты.")
		return FALSE
	for(var/obj/item/coin/stack in customer.get_active_held_items())
		if(!istype(stack, /obj/item/coin/inqcoin) && !QDELETED(stack))
			return accept_coin_item(customer, stack, from_menu = TRUE)
	set_reaction(customer, "greeting", custom_en = "Hold the coins in either hand first.", custom_ru = "Сначала возьмите монеты в любую руку.")
	return FALSE

/mob/living/simple_animal/silverface_merchant/proc/accept_coin_item(mob/living/carbon/human/customer, obj/item/coin/coin, from_menu = FALSE)
	if(!istype(customer) || !istype(coin) || QDELETED(coin) || istype(coin, /obj/item/coin/inqcoin))
		return FALSE
	if(IS_DEAD_OR_INCAP(customer) || customer.z != z || get_dist(src, customer) > 2 || coin.loc != customer || !customer.is_holding(coin) || HAS_TRAIT(coin, TRAIT_NODROP))
		return FALSE
	if(customer.real_name in GLOB.outlawed_players)
		set_reaction(customer, "outlaw", speak_in_world = TRUE)
		return TRUE
	if(duty_state != SILVERFACE_DUTY_COUNTER)
		set_reaction(customer, (duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : "off_duty", speak_in_world = TRUE)
		return TRUE
	if(trade_in_progress() || !attend_counter(customer))
		return TRUE
	var/money = coin.get_real_price()
	var/available = get_customer_cash(customer)
	if(!rmh_city_integer(money, 1, SHORT_REAL_LIMIT - available))
		return FALSE
	set_customer_cash(customer, available + money)
	qdel(coin)
	playsound(src, 'sound/misc/coininsert.ogg', 100, FALSE, -1)
	set_reaction(customer, "coin_given", speak_in_world = FALSE)
	to_chat(customer, span_info("I hand [money] amna to [src]. Cash on counter: [get_customer_cash(customer)] amna."))
	// A menu deposit refreshes the caller's existing UI in ui_act.
	if(!from_menu)
		ui_interact(customer)
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/accept_gift_item(mob/living/carbon/human/customer, obj/item/gift)
	if(!istype(customer) || !isitem(gift) || QDELETED(gift) || istype(gift, /obj/item/coin))
		return FALSE
	if(customer.real_name in GLOB.outlawed_players)
		set_reaction(customer, "outlaw", speak_in_world = TRUE)
		return TRUE
	if(duty_state != SILVERFACE_DUTY_COUNTER)
		set_reaction(customer, (duty_state == SILVERFACE_DUTY_SLEEPING) ? "sleeping" : "off_duty", speak_in_world = TRUE)
		return TRUE
	if(!personality || !personality.is_loved_gift(gift))
		set_reaction(customer, "gift_ignored", speak_in_world = TRUE)
		return FALSE
	if(gift.item_flags & (ABSTRACT | DROPDEL) || HAS_TRAIT(gift, TRAIT_NODROP) || gift.GetComponent(/datum/component/quest_object))
		return FALSE
	if(!customer.temporarilyRemoveItemFromInventory(gift, force = FALSE))
		return FALSE
	var/g_name = gift.name
	var/bonus = personality.gift_bonus || 3
	customer_gift_bonus[REF(customer)] = list(
		"bonus" = bonus,
		"expires" = world.time + SILVERFACE_HAGGLE_DURATION,
		"item_name" = g_name,
	)
	qdel(gift)
	playsound(src, 'sound/misc/coininsert.ogg', 65, FALSE, -1)
	set_reaction(customer, "gift_loved", speak_in_world = TRUE)
	var/lang = get_preferred_ui_language(customer)
	to_chat(customer, span_notice((lang == "ru") ? "[name] принимает [g_name]. Шанс лести повышен (+[bonus] на 15 мин)." : "[name] accepts the [g_name]. Charm bonus active (+[bonus] for 15 min)."))
	SStgui.update_uis(src)
	return TRUE

/mob/living/simple_animal/silverface_merchant/proc/on_counter_click(atom/source, mob/user, list/modifiers)
	SIGNAL_HANDLER
	if(!ishuman(user))
		return NONE
	var/mob/living/carbon/human/customer = user
	if(customer.cmode || customer.stat)
		return NONE
	var/distance = get_dist(src, customer)
	if(distance > 2 || z != customer.z)
		return NONE

	var/obj/item/held = customer.get_active_held_item()
	if(istype(held, /obj/item/coin) && !istype(held, /obj/item/coin/inqcoin))
		INVOKE_ASYNC(src, PROC_REF(accept_coin_item), customer, held)
		return COMSIG_MOB_CANCEL_CLICKON
	if(distance != 2)
		return NONE
	if(isitem(held) && !istype(held, /obj/item/coin/inqcoin))
		INVOKE_ASYNC(src, PROC_REF(accept_gift_item), customer, held)
		return COMSIG_MOB_CANCEL_CLICKON
	if(!held)
		INVOKE_ASYNC(src, PROC_REF(open_radial_menu), customer)
		return COMSIG_MOB_CANCEL_CLICKON
	return NONE

/mob/living/simple_animal/silverface_merchant/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(istype(tool, /obj/item/coin) && !istype(tool, /obj/item/coin/inqcoin))
		if(ishuman(user) && accept_coin_item(user, tool))
			return ITEM_INTERACT_SUCCESS
	else if(ishuman(user) && isitem(tool) && !user.cmode && accept_gift_item(user, tool))
		return ITEM_INTERACT_SUCCESS
	return ..()

/mob/living/simple_animal/silverface_merchant/attack_hand(mob/living/carbon/human/M)
	if(!ishuman(M))
		return ..()
	if(M.cmode || M.used_intent?.type == INTENT_HARM)
		set_reaction(M, "outlaw", speak_in_world = TRUE)
		return TRUE
	if(M.used_intent?.type == INTENT_GRAB)
		to_chat(M, span_warning("[src] neatly steps out of reach."))
		return TRUE
	INVOKE_ASYNC(src, PROC_REF(open_radial_menu), M)
	return TRUE
