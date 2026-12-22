// ============================================================================
// TOWN BANKER PERSONALITIES (Brigitta & Dave) — BILINGUAL RU / EN
// ============================================================================

/datum/asset/simple/namespaced/elite_banker_portraits
	assets = list(
		"brigitta_idle.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/brigitta_idle.png',
		"brigitta_happy.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/brigitta_happy.png',
		"brigitta_annoyed.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/brigitta_annoyed.png',
		"dave_idle.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/dave_idle.png',
		"dave_annoyed.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/dave_annoyed.png',
		"dave_drinking.png" = 'modular_rmh/modular/elite_shop/sprites/portraits/dave_drinking.png',
	)

/// The size-four tunic uses a single worn state with separate sleeves. Preserve the cloth colours.
/obj/item/clothing/shirt/tunic/brigitta
	name = "guild banker's tunic"
	desc = "A fitted black wool tunic with burgundy piping, gold embroidery and a garnet clasp."
	misc_flags = CRAFTING_TEST_EXCLUDE
	body_parts_covered = CHEST|GROIN|ARMS|VITALS
	icon = 'modular_rmh/modular/elite_shop/sprites/brigitta_tunic.dmi'
	color = null
	boobed = TRUE
	breast_sized_icon = 'modular_rmh/modular/elite_shop/sprites/brigitta_tunic.dmi'
	sleeved = 'modular_rmh/modular/elite_shop/sprites/brigitta_tunic.dmi'

/obj/item/clothing/face/spectacles/brigitta
	name = "gold-rimmed spectacles"
	misc_flags = CRAFTING_TEST_EXCLUDE
	mob_overlay_icon = 'modular_rmh/modular/elite_shop/sprites/brigitta_tunic.dmi'

/datum/outfit/town_banker_brigitta
	name = "Guild Banker Brigitta"
	head = null
	mask = /obj/item/clothing/face/spectacles/brigitta
	armor = null
	shirt = /obj/item/clothing/shirt/tunic/brigitta
	pants = /obj/item/clothing/pants/tights/colored/black
	shoes = /obj/item/clothing/shoes/nobleboot
	belt = null
	ring = /obj/item/clothing/ring/gold/guild_mercator

/datum/outfit/town_banker_dave
	name = "Guild Banker Dave"
	head = null
	mask = null
	armor = /obj/item/clothing/armor/gambeson/steward/townhall
	shirt = /obj/item/clothing/shirt/undershirt/fancy
	pants = /obj/item/clothing/pants/tights/colored/white
	shoes = /obj/item/clothing/shoes/nobleboot
	belt = /obj/item/storage/belt/leather/suspenders
	ring = /obj/item/clothing/ring/gold/guild_mercator


/datum/banker_personality
	var/id = "generic"
	var/name_en = "Guild Banker"
	var/name_ru = "Банкир Гильдии"
	var/title_en = "Waterdeep Guild Banker"
	var/title_ru = "Банкир Гильдии Глубоководья"
	var/desc_en = "A banker of the Waterdeep Merchant's Guild."
	var/desc_ru = "Банкир Торговой Гильдии Глубоководья."
	var/species_path = /datum/species/human
	var/outfit_path = /datum/outfit/waterdeep_banker
	var/gender = MALE
	var/skin_tone = SKIN_TONE_WHITE3
	var/hair_style
	var/hair_color
	var/facial_hair_style
	var/eye_color
	/// Visual-only outfits skip held items. Draw the prop with the normal hands layer.
	var/icon/prop_icon
	var/prop_state
	/// Size used for the standard worn clothing layers (0 = default).
	var/breast_size = 0
	/// Default mood key ("idle", "happy", "annoyed", "drinking").
	var/default_mood = "idle"
	/// Map of event_key -> list("en" = list(...), "ru" = list(...), "mood" = "...")
	var/list/lines = list()

/datum/banker_personality/proc/get_name(lang = "en")
	return (lang == "ru") ? name_ru : name_en

/datum/banker_personality/proc/get_title(lang = "en")
	return (lang == "ru") ? title_ru : title_en

/datum/banker_personality/proc/get_desc(lang = "en")
	return (lang == "ru") ? desc_ru : desc_en

/// Returns a deterministic line for (event_key, index, lang) so language switches update cleanly.
/datum/banker_personality/proc/get_line(event_key, index = 1, lang = "en")
	var/list/entry = lines[event_key]
	if(!islist(entry))
		entry = lines["greeting"]
	if(!islist(entry))
		return ""
	var/list/pool = entry[lang] || entry["en"]
	if(!islist(pool) || !length(pool))
		return ""
	var/safe_idx = ((max(1, index) - 1) % length(pool)) + 1
	return pool[safe_idx]

/datum/banker_personality/proc/get_event_mood(event_key)
	var/list/entry = lines[event_key]
	if(islist(entry) && entry["mood"])
		return entry["mood"]
	return default_mood

/datum/banker_personality/proc/pick_line_index(event_key)
	var/list/entry = lines[event_key]
	if(!islist(entry))
		return 1
	var/list/pool = entry["en"]
	if(!islist(pool) || !length(pool))
		return 1
	return rand(1, length(pool))


// ----------------------------------------------------------------------------
// 1. BRIGITTA — Strict, polite, bespectacled half-elf with a wooden clipboard
// ----------------------------------------------------------------------------
/datum/banker_personality/brigitta
	id = "brigitta"
	name_en = "Brigitta"
	name_ru = "Бригитта"
	title_en = "Senior Clerk, Waterdeep Guild Bank"
	title_ru = "Старший клерк банка Глубоководья"
	desc_en = "A strictly dressed, remarkably curvaceous half-elf woman with sharp spectacles and a wooden ledger clipboard. She greets every client with poised, professional courtesy."
	desc_ru = "Строго одетая, весьма пышная полуэльфийка в очках и с деревянным планшетом в руках. Она встречает каждого клиента с выверенной вежливостью и безупречными манерами."
	species_path = /datum/species/human/halfelf
	outfit_path = /datum/outfit/town_banker_brigitta
	gender = FEMALE
	skin_tone = SKIN_TONE_WHITE2
	hair_style = /datum/sprite_accessory/hair/head/highbun
	hair_color = "#BB5D38"
	eye_color = "#399A70"
	prop_icon = 'modular_rmh/modular/elite_shop/sprites/brigitta_tunic.dmi'
	prop_state = "ledger"
	breast_size = 4
	default_mood = "idle"
	lines = list(
		"greeting" = list(
			"mood" = "idle",
			"en" = list(
				"Good day. How may I help you?",
				"Welcome in. Ledger business, insurance, or the armory list?",
				"One moment - let me turn to a clean page. What do you need?",
			),
			"ru" = list(
				"Добрый день. Чем могу помочь?",
				"Здравствуйте. По счёту, страховке или к списку сокровищницы?",
				"Секунду, переверну страницу. Что вас интересует?",
			),
		),
		"open_account" = list(
			"mood" = "happy",
			"en" = list(
				"Done. Your name is entered and sealed.",
				"Your ledger is open. Everything is recorded cleanly.",
			),
			"ru" = list(
				"Готово. Имя внесено, запись заверена.",
				"Счёт открыт. Всё записано как положено.",
			),
		),
		"coin_given" = list(
			"mood" = "idle",
			"en" = list(
				"Counted. Should I credit your account or put it toward a purchase?",
				"All accounted for. Tell me how you'd like to direct it.",
			),
			"ru" = list(
				"Пересчитала. Записать на счёт или в оплату покупки?",
				"Всё сходится. Скажите, куда направить сумму.",
			),
		),
		"deposit" = list(
			"mood" = "happy",
			"en" = list(
				"Recorded in your ledger. Your coin is safe here.",
				"Thank you. The deposit is logged.",
			),
			"ru" = list(
				"Записала в вашу книгу. Монеты в сохранности.",
				"Спасибо. Вклад отмечен.",
			),
		),
		"withdraw" = list(
			"mood" = "idle",
			"en" = list(
				"Laid out on the counter. Please count it before you go.",
				"Withdrawal noted. Check the stack when you have a moment.",
			),
			"ru" = list(
				"Выложила на стойку. Пересчитайте перед уходом.",
				"Выдачу отметила. Сверьте сумму, пожалуйста.",
			),
		),
		"buy" = list(
			"mood" = "happy",
			"en" = list(
				"Thank you for your contribution to the city. Your item is on the counter.",
				"Recorded. May it serve you well.",
				"Done. The city appreciates the contribution.",
			),
			"ru" = list(
				"Благодарю за ваш вклад в казну города. Вещь уже на стойке.",
				"Записала. Пусть служит вам долго.",
				"Готово. Город ценит такой вклад.",
			),
		),
		"buy_big" = list(
			"mood" = "happy",
			"en" = list(
				"That is a substantial contribution to the city. I'll set the piece carefully on the counter.",
				"Noted in full. The treasury seldom sees sums like that - thank you.",
				"All sealed and logged. A generous contribution to Waterdeep's coffers.",
			),
			"ru" = list(
				"Это весомый вклад в казну города. Сейчас аккуратно выложу вещь на стойку.",
				"Записала полностью. Такие суммы в казне бывают нечасто - спасибо вам.",
				"Всё заверено. Достойный вклад в благополучие Глубоководья.",
			),
		),
		"no_cash" = list(
			"mood" = "annoyed",
			"en" = list(
				"I'm afraid that's short. Please place the full sum on the counter first.",
				"Not quite enough coin here. Come back once you have the rest.",
			),
			"ru" = list(
				"Боюсь, этого недостаточно. Выложите сначала полную сумму.",
				"Немного не хватает. Возвращайтесь, когда соберёте остальное.",
			),
		),
		"out_of_stock" = list(
			"mood" = "annoyed",
			"en" = list(
				"We're out of that one right now. It will have to wait for the next shipment.",
			),
			"ru" = list(
				"Этой позиции сейчас нет. Придётся дождаться следующей поставки.",
			),
		),
		"insure" = list(
			"mood" = "happy",
			"en" = list(
				"Sealed and logged. Your belongings are covered.",
			),
			"ru" = list(
				"Печать поставлена, запись внесена. Вещи застрахованы.",
			),
		),
		"custom_added" = list(
			"mood" = "happy",
			"en" = list(
				"Catalogued. It's now on the armory list.",
			),
			"ru" = list(
				"Внесла в опись. Позиция теперь в списке сокровищницы.",
			),
		),
		"restock" = list(
			"mood" = "happy",
			"en" = list(
				"Shipment logged. The shelves are restocked.",
			),
			"ru" = list(
				"Поставка принята по описи. Запасы пополнены.",
			),
		),
		"outlaw" = list(
			"mood" = "annoyed",
			"en" = list(
				"I can't serve anyone listed by the Watch. Please step away.",
			),
			"ru" = list(
				"Я не могу обслуживать тех, кто числится в списке стражи. Прошу отойти.",
			),
		),
	)


// ----------------------------------------------------------------------------
// 2. DAVE — Scruffy, perpetually grumpy human man clutching an iron mug
// ----------------------------------------------------------------------------
/datum/banker_personality/dave
	id = "dave"
	name_en = "Dave"
	name_ru = "Дейв"
	title_en = "Night-Shift Teller, Waterdeep Guild Bank"
	title_ru = "Кассир банка Глубоководья"
	desc_en = "A scowling human man in a surprisingly neat suit, undermined by messy hair, rough stubble, and a heavy iron mug he refuses to put down. He looks like he hates every single customer."
	desc_ru = "Хмурый мужчина в опрятном костюме, но со взъерошенными волосами, заметной щетиной и тяжёлой железной кружкой в руке. По его взгляду ясно, что он ненавидит этот мир и лично вас."
	species_path = /datum/species/human/northern
	outfit_path = /datum/outfit/town_banker_dave
	gender = MALE
	skin_tone = SKIN_TONE_TAN
	hair_style = /datum/sprite_accessory/hair/head/slightlymessy
	hair_color = "#513633"
	facial_hair_style = /datum/sprite_accessory/hair/facial/extra/stubble
	eye_color = "#80503A"
	prop_icon = 'icons/roguetown/onmob/lefthand.dmi'
	prop_state = "iron"
	default_mood = "annoyed"
	lines = list(
		"greeting" = list(
			"mood" = "annoyed",
			"en" = list(
				"Yeah? What do you need.",
				"*takes a slow sip from his mug* State it plain, I'm listening.",
				"Counter's open. Put the coin on the edge if you have business.",
			),
			"ru" = list(
				"Да? Чего надо.",
				"*неспешно отпивает из кружки* Говори проще, я слушаю.",
				"Стойка открыта. Если по делу - клади монеты на край.",
			),
		),
		"open_account" = list(
			"mood" = "idle",
			"en" = list(
				"Name's in the book. Account's open.",
				"Done. Try to keep the ledger clearer than my handwriting.",
			),
			"ru" = list(
				"Записал в книгу. Счёт открыт.",
				"Готово. Постарайся не забыть, что туда кладёшь.",
			),
		),
		"coin_given" = list(
			"mood" = "drinking",
			"en" = list(
				"Got it. Account or armory?",
				"Counted. Where should I mark it?",
			),
			"ru" = list(
				"Вижу монеты. На счёт или на покупку?",
				"Пересчитал. Куда записать?",
			),
		),
		"deposit" = list(
			"mood" = "annoyed",
			"en" = list(
				"Logged to your account.",
				"In the book. Safe enough.",
			),
			"ru" = list(
				"Внёс на счёт.",
				"Записал. Полежит спокойно.",
			),
		),
		"withdraw" = list(
			"mood" = "annoyed",
			"en" = list(
				"There's your coin. Count it.",
				"Laid out on the desk. We're square.",
			),
			"ru" = list(
				"Забирай со стойки. Пересчитай.",
				"Выложил. В расчёте.",
			),
		),
		"buy" = list(
			"mood" = "drinking",
			"en" = list(
				"Taken care of. It's on the desk.",
				"Coin's in the city box, item's on the counter.",
			),
			"ru" = list(
				"Всё. Вещь на стойке.",
				"Монеты в казне, предмет на столе.",
			),
		),
		"buy_big" = list(
			"mood" = "drinking",
			"en" = list(
				"Heavy sum. Treasury won't complain about that one. It's on the counter.",
				"That'll keep the Steward quiet for a day. Take your gear.",
			),
			"ru" = list(
				"Немало. Казна не пожалуется. Вещь на стойке.",
				"На день казначею хватит. Забирай.",
			),
		),
		"no_cash" = list(
			"mood" = "annoyed",
			"en" = list(
				"Short on coin. Can't hand it over for nothing.",
				"Not enough on the desk for that.",
			),
			"ru" = list(
				"Не хватает монет. В долг не отпускаю.",
				"На столе маловато.",
			),
		),
		"out_of_stock" = list(
			"mood" = "annoyed",
			"en" = list(
				"Empty shelf. Ask the Steward when the next crate arrives.",
			),
			"ru" = list(
				"Кончилось. Спроси у казначея, когда будет следующий ящик.",
			),
		),
		"insure" = list(
			"mood" = "annoyed",
			"en" = list(
				"Stamped. More paperwork for me if you lose it.",
			),
			"ru" = list(
				"Печать поставил. Только не теряй по глупости, мне потом всё это списывать.",
			),
		),
		"custom_added" = list(
			"mood" = "annoyed",
			"en" = list(
				"Alright, put it on the list.",
			),
			"ru" = list(
				"Ладно, внёс в список.",
			),
		),
		"restock" = list(
			"mood" = "drinking",
			"en" = list(
				"Heavy crate. Done - shelves are filled.",
			),
			"ru" = list(
				"Тяжёлый ящик. Готово, всё разложил.",
			),
		),
		"outlaw" = list(
			"mood" = "annoyed",
			"en" = list(
				"Can't deal with anyone on the Watch's list. Move along.",
			),
			"ru" = list(
				"С теми, кто в розыске, дел не имею. Отойди.",
			),
		),
	)
