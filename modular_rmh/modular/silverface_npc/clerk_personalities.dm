// ============================================================================
// GUILD CLERK PERSONALITIES (5 Distinct NPC Shopkeepers) - BILINGUAL RU / EN
// 1. Albrecht Winter (Human, M) - Traditionalist honest merchant
// 2. Mirella Thistlewick (Halfling, F) - Warm, gossipy Amnian baker/trader
// 3. Dorgar Stonejug (Dwarf, M) - Grumpy practical Neverwinter dwarf
// 4. Seraphina Vale (Half-Elf, F) - Calm, mysterious Cormyr traveler
// 5. Skrix Copperfang (Kobold, M) - Shiny-obsessed, swift guild kobold
// ============================================================================

/datum/asset/simple/namespaced/clerk_portraits
	assets = list(
		"albrecht_idle.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/albrecht_idle.png',
		"albrecht_happy.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/albrecht_happy.png',
		"albrecht_annoyed.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/albrecht_annoyed.png',
		"mirella_idle.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/mirella_idle.png',
		"mirella_happy.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/mirella_happy.png',
		"mirella_annoyed.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/mirella_annoyed.png',
		"dorgar_idle.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/dorgar_idle.png',
		"dorgar_happy.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/dorgar_happy.png',
		"dorgar_annoyed.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/dorgar_annoyed.png',
		"seraphina_idle.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/seraphina_idle.png',
		"seraphina_happy.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/seraphina_happy.png',
		"seraphina_annoyed.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/seraphina_annoyed.png',
		"skrix_idle.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/skrix_idle.png',
		"skrix_happy.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/skrix_happy.png',
		"skrix_annoyed.png" = 'modular_rmh/modular/silverface_npc/sprites/portraits/skrix_annoyed.png',
	)

// These outfits use the same clothing items and racial cuts as player characters.
/datum/outfit/silverface_clerk/albrecht
	name = "Guild Clerk - Albrecht Winter"
	head = null
	neck = null
	armor = null
	shirt = /obj/item/clothing/shirt/undershirt/fancy
	cloak = /obj/item/clothing/cloak/apron/brown
	belt = /obj/item/storage/belt/leather/plaquegold

/datum/outfit/silverface_clerk/mirella
	name = "Guild Clerk - Mirella Thistlewick"
	head = null
	neck = /obj/item/clothing/neck/roseamulet
	armor = /obj/item/clothing/shirt/dress
	shirt = null
	belt = null

/datum/outfit/silverface_clerk/dorgar
	name = "Guild Clerk - Dorgar Stonejug"
	head = null
	neck = null
	armor = /obj/item/clothing/armor/leather/vest
	shirt = /obj/item/clothing/shirt/undershirt/colored/blue
	belt = /obj/item/storage/belt/leather/plaquesilver

/datum/outfit/silverface_clerk/seraphina
	name = "Guild Clerk - Seraphina Vale"
	head = null
	neck = /obj/item/clothing/neck/psycross/silver/selune
	armor = null
	shirt = /obj/item/clothing/shirt/tunic/colored/green
	cloak = /obj/item/clothing/cloak/raincloak/colored/green
	gloves = /obj/item/clothing/gloves/leather
	belt = /obj/item/storage/belt/leather

/datum/outfit/silverface_clerk/skrix
	name = "Guild Clerk - Skrix Copperfang"
	head = null
	mask = /obj/item/clothing/face/spectacles/monocle
	neck = /obj/item/clothing/neck/mercator
	armor = /obj/item/clothing/shirt/robe/merchant
	shirt = /obj/item/clothing/shirt/undershirt/fancy
	belt = /obj/item/storage/belt/leather/plaquegold

/datum/clerk_personality
	var/id = "generic"
	var/name_en = "Guild Clerk"
	var/name_ru = "Приказчик Гильдии"
	var/title_en = "Waterdeep Guild Clerk"
	var/title_ru = "Приказчик Гильдии Глубоководья"
	var/desc_en = "A licensed clerk of the Waterdeep Merchant's Guild."
	var/desc_ru = "Лицензированный приказчик Торговой Гильдии Глубоководья."
	var/species_path = /datum/species/human
	var/gender = MALE
	var/skin_tone = SKIN_TONE_WHITE3
	/// Only the appearance dummy uses this override. Haggling still uses species_path.
	var/appearance_species_path
	var/hair_style
	var/facial_hair_style
	var/facial_hair_color
	var/hair_color = "#513633"
	var/eye_color = "#5C4033"
	var/outfit_path = /datum/outfit/silverface_clerk
	var/clerk_charisma_min = 10
	var/clerk_charisma_max = 14
	var/step_delay = SILVERFACE_STEP_DELAY

	/// Base buyback multiplier applied to item value when buying goods from the counter table.
	var/buyback_mult = 0.65
	/// Whether the player may use the "Apologize" option to clear a haggle penalty.
	var/can_apologize = TRUE
	/// Racial attitude lists (typepaths).
	var/list/favored_species = list()
	var/list/disliked_species = list()
	var/list/refused_species = list()
	/// Species that may unlock trade temporarily through a Charisma check (e.g. Dorgar vs Elves).
	var/list/charisma_unlock_trade_species = list()
	/// Hidden extra markup (%) applied to outlaws.
	var/outlaw_markup_pct = 0
	/// True if this clerk dislikes noble titles during Charm checks.
	var/dislikes_nobles = FALSE
	/// True if this clerk dislikes heavily intoxicated customers.
	var/dislikes_drunks = FALSE
	/// Discount (%) for young adventurers.
	var/young_adventurer_discount_pct = 0
	/// Extra buyback multiplier for specific categories.
	var/tool_buyback_mult = 1.0
	var/alcohol_buyback_mult = 1.0
	var/book_flat_min = 0
	var/book_flat_max = 0
	var/shiny_buyback_mult = 1.0
	var/instrument_buyback_mult = 1.0
	var/exotic_buyback_mult = 1.0
	var/awful_quality_mult = 1.0
	var/no_quality_mult = 1.0
	var/towner_buyback_mult = 1.0
	var/adventurer_buyback_mult = 1.0
	/// Optional cookie gift chance (Mirella).
	var/gives_cookies = FALSE
	/// Dossier text shown at the bottom of the storefront UI.
	var/strengths_en = "Steady at the counter."
	var/strengths_ru = "Надёжен за прилавком."
	var/weaknesses_en = "Dislikes wasting time."
	var/weaknesses_ru = "Не любит тратить время впустую."
	var/likes_en = "Polite customers."
	var/likes_ru = "Вежливые покупатели."
	var/dislikes_en = "Loud bargaining."
	var/dislikes_ru = "Шумный торг."
	var/favored_text_en = "Townsfolk"
	var/favored_text_ru = "Горожане"
	var/disliked_text_en = "None noted"
	var/disliked_text_ru = "Нет"
	var/gift_hint_en = "A small thoughtful gift helps charm checks."
	var/gift_hint_ru = "Небольшой подарок повышает шанс успеха лести."
	/// Charisma bonus granted to charm haggle checks after receiving a loved gift.
	var/gift_bonus = 3
	/// Optional bilingual line overrides keyed by event_key -> list("en" = list(...), "ru" = list(...), "mood" = "...").
	var/list/lines = list()

/datum/clerk_personality/proc/is_loved_gift(obj/item/I)
	return FALSE

/datum/clerk_personality/proc/get_dossier(lang = "en")
	var/ru = (lang == "ru")
	return list(
		"desc" = ru ? desc_ru : desc_en,
		"strengths" = ru ? strengths_ru : strengths_en,
		"weaknesses" = ru ? weaknesses_ru : weaknesses_en,
		"likes" = ru ? likes_ru : likes_en,
		"dislikes" = ru ? dislikes_ru : dislikes_en,
		"favored" = ru ? favored_text_ru : favored_text_en,
		"disliked" = ru ? disliked_text_ru : disliked_text_en,
		"gift_hint" = ru ? gift_hint_ru : gift_hint_en,
		"can_apologize" = can_apologize ? TRUE : FALSE,
		"outlaw_markup_pct" = outlaw_markup_pct,
	)

/datum/clerk_personality/proc/get_name(lang = "en")
	return (lang == "ru") ? name_ru : name_en

/datum/clerk_personality/proc/get_title(lang = "en")
	return (lang == "ru") ? title_ru : title_en

/datum/clerk_personality/proc/get_desc(lang = "en")
	return (lang == "ru") ? desc_ru : desc_en

/datum/clerk_personality/proc/get_line(event_key, index = 1, lang = "en")
	var/list/entry = lines[event_key]
	if(!islist(entry))
		return null
	var/list/pool = entry[lang] || entry["en"]
	if(!islist(pool) || !length(pool))
		return null
	var/safe_idx = ((max(1, index) - 1) % length(pool)) + 1
	return pool[safe_idx]

/datum/clerk_personality/proc/get_event_mood(event_key)
	var/list/entry = lines[event_key]
	if(islist(entry) && entry["mood"])
		return entry["mood"]
	switch(event_key)
		if("order_delivered", "haggle_crit", "haggle_apology_win", "payout")
			return "happy"
		if("no_cash", "haggle_refused", "haggle_apology_fail", "outlaw")
			return "annoyed"
	return "idle"


// ----------------------------------------------------------------------------
// 1. ALBRECHT WINTER - Human, M, Middle-Aged, Waterdeep suburbs
// ----------------------------------------------------------------------------
/datum/clerk_personality/albrecht
	id = "albrecht"
	name_en = "Albrecht Winter"
	name_ru = "Альбрехт Винтер"
	title_en = "Guild Factor, Waterdeep"
	title_ru = "Приказчик Гильдии"
	desc_en = "A sturdy middle-aged man with a graying beard, short brown hair, and a sturdy leather apron over plain, well-kept clothes. He values reputation and honest coin above quick profit."
	desc_ru = "Крепкий мужчина средних лет с седеющей бородой и короткими каштановыми волосами в кожаном фартуке поверх добротной одежды. Выше любой прибыли он ценит честную репутацию."
	species_path = /datum/species/human
	gender = MALE
	skin_tone = SKIN_TONE_WHITE3
	hair_color = "#5E4332"
	eye_color = "#4B5D67"
	appearance_species_path = /datum/species/human/northern
	hair_style = /datum/sprite_accessory/hair/head/azur/swept
	facial_hair_style = /datum/sprite_accessory/hair/facial/fullbeard
	facial_hair_color = "#856458"
	outfit_path = /datum/outfit/silverface_clerk/albrecht
	clerk_charisma_min = 11
	clerk_charisma_max = 14
	buyback_mult = 0.70
	outlaw_markup_pct = 15
	strengths_en = "Fair appraisal, steady ledger, values regulars."
	strengths_ru = "Честная оценка, аккуратный учёт, ценит постоянных клиентов."
	weaknesses_en = "Soft spot for good beer and a hearty meal."
	weaknesses_ru = "Слаб к хорошему пиву и сытной домашней еде."
	likes_en = "Honest folk, beer, hearty food, quiet talk."
	likes_ru = "Честные люди, пиво, сытная еда, спокойный разговор."
	dislikes_en = "Thieves, outlaws (+15% markup), dirty hands, pushy beggars."
	dislikes_ru = "Воры, преступники (+15% к цене), грязь, навязчивые попрошайки."
	favored_text_en = "Humans, dwarves, halflings, aasimar."
	favored_text_ru = "Люди, дварфы, полурослики, аасимары."
	disliked_text_en = "Drow, half-drow, tieberians, half-orcs, rakshari."
	disliked_text_ru = "Дроу, полудроу, тифлинги, полуорки, ракшари."
	gift_hint_en = "Beer or hearty food boosts charm checks (+3)."
	gift_hint_ru = "Пиво или еда повышают шанс лести (+3)."
	gift_bonus = 3
	// Likes humans, dwarves, halflings (filled in: aasimar, triton as lawful/predictable)
	favored_species = list(
		/datum/species/human,
		/datum/species/dwarf,
		/datum/species/halfling,
		/datum/species/aasimar,
	)
	// Dislikes drow, halfdrow, tieberian, halforc (filled in: lizardfolk, rakshari kept wary)
	disliked_species = list(
		/datum/species/elf/dark,
		/datum/species/human/halfdrow,
		/datum/species/tieberian,
		/datum/species/halforc,
		/datum/species/rakshari,
	)
	lines = list(
		"greeting" = list(
			"mood" = "idle",
			"en" = list(
				"Good day. Looking for something in particular?",
				"Come on in. Take your time, I'm just sorting the morning ledger.",
				"Evening. Mind the ink by the edge of the desk.",
			),
			"ru" = list(
				"Добрый день. Ищете что-то конкретное?",
				"Заходите. Не спешите, я пока разбираю утренние записи.",
				"Добрый. Осторожнее с краем стола, чернила ещё сырые.",
			),
		),
		"buy" = list(
			"mood" = "happy",
			"en" = list(
				"Alright, that's yours. Everything's weighed and marked.",
				"Here you go. Should hold up well enough.",
			),
			"ru" = list(
				"Хорошо, это ваше. Всё взвешено и записано.",
				"Держите. Вещь добротная, прослужит.",
			),
		),
		"buyback_accept" = list(
			"mood" = "idle",
			"en" = list("Leave it on the counter. I'll put it away and bring your coin."),
			"ru" = list("Оставляйте на стойке. Сейчас уберу и принесу расчёт."),
		),
		"buyback_done" = list(
			"mood" = "happy",
			"en" = list(
				"Stored in the crate. Here's your coin, you can count it if you like.",
				"All settled. Check the count before you head out.",
			),
			"ru" = list(
				"Убрал в ящик. Вот расчёт, можете пересчитать.",
				"Всё на месте. Проверьте счёт, прежде чем уйти.",
			),
		),
		"haggle_win" = list(
			"mood" = "happy",
			"en" = list(
				"Fair enough. I can knock a little off for you.",
				"You're not wrong about the going rate. Let's call it that.",
			),
			"ru" = list(
				"Что ж, резонно. Могу немного уступить.",
				"По рынку оно примерно так и идёт. Ладно, пусть будет так.",
			),
		),
		"haggle_fail" = list(
			"mood" = "annoyed",
			"en" = list(
				"No, I can't go lower than that. Keep pushing and I'll have to raise it.",
				"That's below what I paid to get it here. Let's stick to a higher figure.",
			),
			"ru" = list(
				"Нет, ниже я опустить не могу. Начнёте давить - придётся накинуть сверху.",
				"Мне самому это обходится дороже. Давайте без таких скидок, теперь цена выше.",
			),
		),
		"ambient_counter" = list(
			"mood" = "idle",
			"en" = list(
				"*checks a brass weight on the scales*",
				"*blots a line in the ledger*",
				"*flips back a page and frowns quietly*",
			),
			"ru" = list(
				"*проверяет латунную гирьку на весах*",
				"*промокает строчку в книге*",
				"*отлистывает страницу назад и негромко хмыкает*",
				"М-да... хм-м-м...",
				"Пу-пу-пу...",
			),
		),
		"ambient_rest" = list(
			"mood" = "idle",
			"en" = list(
				"*rubs an ink stain off his thumb*",
				"Roads must be muddy after that last rain.",
				"Hmm... well now...",
			),
			"ru" = list(
				"*оттирает чернила с большого пальца*",
				"Дорогу после дождя, наверное, опять развезло.",
				"М-да... тихо сегодня.",
			),
		),
		"ambient_sleep" = list(
			"mood" = "idle",
			"en" = list(
				"*breathes heavily in his sleep*",
				"...carry the two...",
				"*turns over quietly*",
			),
			"ru" = list(
				"*тихо посапывает во сне*",
				"...и два в уме...",
				"*переворачивается на другой бок*",
			),
		),
	)

/datum/clerk_personality/albrecht/is_loved_gift(obj/item/I)
	if(!isitem(I))
		return FALSE
	return istype(I, /obj/item/reagent_containers/glass/bottle/beer) || istype(I, /obj/item/reagent_containers/food/snacks)


// ----------------------------------------------------------------------------
// 2. MIRELLA THISTLEWICK - Halfling, F, Middle-Aged, Amn
// ----------------------------------------------------------------------------
/datum/clerk_personality/mirella
	id = "mirella"
	name_en = "Mirella Thistlewick"
	name_ru = "Мирелла Тислвик"
	title_en = "Shopkeeper & Town Gossip"
	title_ru = "Лавочница и знаток слухов"
	desc_en = "A short halfling woman with bouncy auburn curls, kind brown eyes, a red and white dress, and a rose-colored amulet. She smells faintly of warm pastries and cinnamon."
	desc_ru = "Невысокая полурослица с рыжеватыми кудрями и добрыми карими глазами в красно-белом платье с розовым амулетом. От неё приятно пахнет выпечкой и корицей."
	species_path = /datum/species/halfling
	gender = FEMALE
	skin_tone = SKIN_TONE_WHITE2
	hair_color = "#B45832"
	eye_color = "#6E472B"
	hair_style = /datum/sprite_accessory/hair/head/poofycurls
	outfit_path = /datum/outfit/silverface_clerk/mirella
	clerk_charisma_min = 12
	clerk_charisma_max = 15
	buyback_mult = 0.72
	dislikes_nobles = TRUE
	young_adventurer_discount_pct = 2
	exotic_buyback_mult = 1.25
	gives_cookies = TRUE
	strengths_en = "Good buyback on oddities, kind to young travelers (-2%)."
	strengths_ru = "Выгодно берёт редкости, добра к молодым путникам (-2%)."
	weaknesses_en = "Loves flowers and sweet food; easily swayed by warm words."
	weaknesses_ru = "Слаба к цветам и вкусной еде; легко смягчается от доброго слова."
	likes_en = "Young adventurers, flowers, food, quiet town news."
	likes_ru = "Молодые приключенцы, цветы, еда, тихие новости."
	dislikes_en = "Arrogant nobles (charm penalty), rudeness, bad manners."
	dislikes_ru = "Высокомерная знать (штраф к лести), грубость, хамство."
	favored_text_en = "Halflings, humans, elves, tieberians, tabaxi."
	favored_text_ru = "Полурослики, люди, эльфы, тифлинги, табакси."
	disliked_text_en = "Drow, half-drow, half-orcs, lizardfolk."
	disliked_text_ru = "Дроу, полудроу, полуорки, людоящеры."
	gift_hint_en = "Food or flowers boost charm checks (+3)."
	gift_hint_ru = "Еда или цветы повышают шанс лести (+3)."
	gift_bonus = 3
	favored_species = list(
		/datum/species/halfling,
		/datum/species/human,
		/datum/species/elf,
		/datum/species/tieberian,
		/datum/species/tabaxi,
	)
	disliked_species = list(
		/datum/species/elf/dark,
		/datum/species/human/halfdrow,
		/datum/species/halforc,
		/datum/species/lizardfolk,
	)
	lines = list(
		"greeting" = list(
			"mood" = "happy",
			"en" = list(
				"Morning. Come on in out of the draft, take a look around.",
				"Hello there. How are things holding up on your end of town?",
				"Afternoon. If you need something, just point - I've got the book right here.",
			),
			"ru" = list(
				"Доброго дня. Заходи, не стой на сквозняке, посмотри что есть.",
				"Привет. Как там у тебя дела, всё спокойно?",
				"Заходи. Если что нужно - показывай, я всё запишу.",
			),
		),
		"buy" = list(
			"mood" = "happy",
			"en" = list(
				"Here you go. Should serve you well.",
				"All wrapped up for you. Safe walk home.",
			),
			"ru" = list(
				"Держи. Надеюсь, пригодится.",
				"Готово, забирай. Хорошей дороги.",
			),
		),
		"buyback_accept" = list(
			"mood" = "idle",
			"en" = list("Give me a moment, I'll stow these and grab your coin."),
			"ru" = list("Минутку, уберу это в ящик и принесу деньги."),
		),
		"buyback_done" = list(
			"mood" = "happy",
			"en" = list(
				"All tucked away. Here's your coin.",
				"Put it in the crate. Count it up and we're square.",
			),
			"ru" = list(
				"Сложила в ящик. Вот твои монеты.",
				"Убрала всё. Пересчитай, и будем в расчёте.",
			),
		),
		"haggle_win" = list(
			"mood" = "happy",
			"en" = list(
				"Oh, alright. I can spare a little off the top for you.",
				"Fair enough, you've got a good way of asking. A small discount then.",
			),
			"ru" = list(
				"Ладно уж, немного уступлю тебе.",
				"Умеешь ты просить по-доброму. Сделаю небольшую скидку.",
			),
		),
		"haggle_fail" = list(
			"mood" = "annoyed",
			"en" = list(
				"No, I can't let it go for that. Sorry, it'll sit a little higher now.",
				"That's a bit steep of an ask. Price goes up a touch.",
			),
			"ru" = list(
				"Нет, за столько я отдать не могу. Извини, но цена теперь чуть выше.",
				"Уж слишком ты сбиваешь. Придётся немного накинуть.",
			),
		),
		"ambient_counter" = list(
			"mood" = "idle",
			"en" = list(
				"*brushes a stray crumb off her sleeve*",
				"*straightens a small jar on the corner of the desk*",
				"*glances toward the door, listening to the street*",
			),
			"ru" = list(
				"*смахивает крошку с рукава*",
				"*поправляет баночку на краю прилавка*",
				"*прислушивается к шуму на улице*",
				"Пу-пу-пу...",
				"М-да... что-то никого.",
			),
		),
		"ambient_rest" = list(
			"mood" = "idle",
			"en" = list(
				"*adjusts her amulet*",
				"Could do with a warm cup of tea later.",
				"Hmm... quiet hour.",
			),
			"ru" = list(
				"*поправляет амулет*",
				"Надо бы потом заварить себе чаю.",
				"Хм-м-м... затишье.",
			),
		),
		"ambient_sleep" = list(
			"mood" = "idle",
			"en" = list(
				"*breathes softly in her sleep*",
				"...don't forget the salt...",
				"*turns over quietly*",
			),
			"ru" = list(
				"*тихо дышит во сне*",
				"...соль не забыть...",
				"*переворачивается во сне*",
			),
		),
	)

/datum/clerk_personality/mirella/is_loved_gift(obj/item/I)
	if(!isitem(I))
		return FALSE
	if(istype(I, /obj/item/reagent_containers/food/snacks))
		return TRUE
	var/low = LOWER_TEXT(I.name)
	return findtext(low, "rose") || findtext(low, "flower") || findtext(low, "роза") || findtext(low, "цвет")


// ----------------------------------------------------------------------------
// 3. DORGAR STONEJUG - Dwarf, M, Middle-Aged, Neverwinter
// ----------------------------------------------------------------------------
/datum/clerk_personality/dorgar
	id = "dorgar"
	name_en = "Dorgar Stonejug"
	name_ru = "Доргар Стоунджаг"
	title_en = "Quartermaster Clerk"
	title_ru = "Приказчик-ворчун"
	desc_en = "A broad-shouldered dwarf with thinning hair, a thick braided dark beard, and calloused hands. His clothes look like he just hauled three cargo wagons by himself."
	desc_ru = "Широкоплечий дворф с залысинами, густой тёмной бородой в косах и мозолистыми руками. Выглядит так, будто только что разгрузил три телеги."
	species_path = /datum/species/dwarf
	gender = MALE
	skin_tone = SKIN_TONE_TAN
	hair_color = "#2E2420"
	eye_color = "#544032"
	appearance_species_path = /datum/species/dwarf/mountain
	hair_style = /datum/sprite_accessory/hair/head/azur/balding
	facial_hair_style = /datum/sprite_accessory/hair/facial/braided
	outfit_path = /datum/outfit/silverface_clerk/dorgar
	clerk_charisma_min = 10
	clerk_charisma_max = 13
	buyback_mult = 0.65
	tool_buyback_mult = 1.2
	alcohol_buyback_mult = 1.2
	awful_quality_mult = 0.6
	no_quality_mult = 0.9
	towner_buyback_mult = 1.1
	adventurer_buyback_mult = 0.85
	strengths_en = "Pays well for tools & beer (1.2x), respects townsfolk (1.1x)."
	strengths_ru = "Дорого берёт инструменты и пиво (1.2x), уважает горожан (1.1x)."
	weaknesses_en = "Fond of good ale and solid craft tools."
	weaknesses_ru = "Слаб к доброму элю и крепкому инструменту."
	likes_en = "Tools, beer, honest workers, artisans."
	likes_ru = "Инструменты, пиво, ремесленники, работящие люди."
	dislikes_en = "Adventurers (lower buyback), poor quality goods, elves."
	dislikes_ru = "Приключенцы (ниже выкуп), плохое качество, эльфы."
	favored_text_en = "Dwarves, halflings, humans, half-orcs."
	favored_text_ru = "Дварфы, полурослики, люди, полуорки."
	disliked_text_en = "Drow, half-drow, tieberians, dragonborn (wary of elves)."
	disliked_text_ru = "Дроу, полудроу, тифлинги, драконорождённые (не любит эльфов)."
	gift_hint_en = "Beer or a sturdy tool boosts charm checks (+3)."
	gift_hint_ru = "Пиво или инструмент повышают шанс лести (+3)."
	gift_bonus = 3
	favored_species = list(
		/datum/species/dwarf,
		/datum/species/halfling,
		/datum/species/human,
		/datum/species/halforc,
	)
	disliked_species = list(
		/datum/species/elf/dark,
		/datum/species/human/halfdrow,
		/datum/species/tieberian,
		/datum/species/dragonborn,
	)
	charisma_unlock_trade_species = list(
		/datum/species/elf,
	)
	lines = list(
		"greeting" = list(
			"mood" = "idle",
			"en" = list(
				"What do you need?",
				"Set it on the right side. The left leg of the table's loose.",
				"Morning. If it's heavy, let me know where to drop it.",
			),
			"ru" = list(
				"Чего надо?",
				"Клади с правой стороны, слева стол шатается.",
				"Доброго. Если заказ тяжёлый - сразу говори всё разом.",
			),
		),
		"buy" = list(
			"mood" = "happy",
			"en" = list(
				"There. Keep it dry and it'll last.",
				"Good choice. Worth what you paid.",
			),
			"ru" = list(
				"Держи. В сырости не бросай - долго прослужит.",
				"Нормальная вещь. Своих денег стоит.",
			),
		),
		"buyback_accept" = list(
			"mood" = "idle",
			"en" = list("I'll put this in the crate. Wait here."),
			"ru" = list("Уберу в ящик. Подожди здесь."),
		),
		"buyback_done" = list(
			"mood" = "idle",
			"en" = list(
				"Stowed away. Here's your coin.",
				"Count it before you leave.",
			),
			"ru" = list(
				"Убрал. Вот твои монеты.",
				"Пересчитай, пока не ушёл.",
			),
		),
		"haggle_win" = list(
			"mood" = "happy",
			"en" = list(
				"Hmph. Fair enough, I'll drop it a bit.",
				"Alright, you know your prices. Fine.",
			),
			"ru" = list(
				"Хм. Ну ладно, сбавлю немного.",
				"Знаешь цену вещам. Хорошо, пусть так.",
			),
		),
		"haggle_fail" = list(
			"mood" = "annoyed",
			"en" = list(
				"No. Price stays up for a while if you're going to push like that.",
				"Not worth the talk. You'll pay a little more.",
			),
			"ru" = list(
				"Нет. Если будешь так давить, цена для тебя поднимется.",
				"Не сойдёмся. Теперь выйдет дороже.",
			),
		),
		"ambient_counter" = list(
			"mood" = "idle",
			"en" = list(
				"*knocks a knuckle on the counter edge*",
				"*checks a frayed knot in his beard*",
				"*shifts his weight off a bad knee*",
			),
			"ru" = list(
				"*тихо постукивает костяшкой по краю стола*",
				"*поправляет косу на бороде*",
				"*переминается с ноги на ногу*",
				"М-да... хм-м-м...",
				"Пу-пу-пу...",
			),
		),
		"ambient_rest" = list(
			"mood" = "idle",
			"en" = list(
				"*rolls a stiff shoulder*",
				"Could do with a dark ale after this shift.",
				"Hmm... slow day.",
			),
			"ru" = list(
				"*разминает затёкшее плечо*",
				"После смены бы кружку тёмного.",
				"М-да... скучно.",
			),
		),
		"ambient_sleep" = list(
			"mood" = "idle",
			"en" = list(
				"*snores quietly*",
				"...bad axle...",
				"*grunts in his sleep*",
			),
			"ru" = list(
				"*негромко храпит*",
				"...ось скрипит...",
				"*ворчит во сне*",
			),
		),
	)

/datum/clerk_personality/dorgar/is_loved_gift(obj/item/I)
	if(!isitem(I))
		return FALSE
	return istype(I, /obj/item/reagent_containers/glass/bottle/beer) || istype(I, /obj/item/weapon/pick) || istype(I, /obj/item/weapon/chisel) || istype(I, /obj/item/weapon/shovel) || istype(I, /obj/item/weapon/hoe) || istype(I, /obj/item/weapon/sickle) || istype(I, /obj/item/weapon/pitchfork)


// ----------------------------------------------------------------------------
// 4. SERAPHINA VALE - Half-Elf, F, Adult, Cormyr
// ----------------------------------------------------------------------------
/datum/clerk_personality/seraphina
	id = "seraphina"
	name_en = "Seraphina Vale"
	name_ru = "Серафина Вэйл"
	title_en = "Curator & Traveler"
	title_ru = "Хранительница редкостей"
	desc_en = "A slender half-elf woman with pale skin, long silver-blonde hair, dark green traveling attire, and a small silver crescent pendant of Selune."
	desc_ru = "Стройная полуэльфийка с бледной кожей и серебристо-русыми волосами в тёмно-зелёной дорожной одежде. На шее поблёскивает серебряный кулон-полумесяц."
	species_path = /datum/species/human/halfelf
	gender = FEMALE
	skin_tone = SKIN_TONE_WHITE1
	hair_color = "#C8C6B8"
	eye_color = "#5E7B8A"
	hair_style = /datum/sprite_accessory/hair/head/wavylong
	outfit_path = /datum/outfit/silverface_clerk/seraphina
	clerk_charisma_min = 12
	clerk_charisma_max = 15
	buyback_mult = 0.68
	can_apologize = FALSE
	dislikes_drunks = TRUE
	book_flat_min = 20
	book_flat_max = 34
	instrument_buyback_mult = 1.25
	exotic_buyback_mult = 1.3
	strengths_en = "Pays well for books (20-34a), music (1.25x), and enchanted items (1.3x)."
	strengths_ru = "Хорошо берёт книги (20-34а), инструменты (1.25x) и зачарованное (1.3x)."
	weaknesses_en = "Drawn to books, notes, and musical instruments."
	weaknesses_ru = "Слаба к книгам, запискам и музыкальным инструментам."
	likes_en = "Books, maps, music, quiet polite buyers."
	likes_ru = "Книги, карты, музыка, вежливые тихие покупатели."
	dislikes_en = "Pushy people (cannot apologize), drunks, loud crowds."
	dislikes_ru = "Навязчивость (нельзя извиниться), пьяные, шумные компании."
	favored_text_en = "Half-elves, elves, drow, half-drow, tieberians."
	favored_text_ru = "Полуэльфы, эльфы, дроу, полудроу, тифлинги."
	disliked_text_en = "Half-orcs, lizardfolk."
	disliked_text_ru = "Полуорки, людоящеры."
	gift_hint_en = "A book or musical instrument boosts charm checks (+3)."
	gift_hint_ru = "Книга или муз. инструмент повышают шанс лести (+3)."
	gift_bonus = 3
	favored_species = list(
		/datum/species/human/halfelf,
		/datum/species/elf,
		/datum/species/elf/dark,
		/datum/species/human/halfdrow,
		/datum/species/tieberian,
	)
	disliked_species = list(
		/datum/species/halforc,
		/datum/species/lizardfolk,
	)
	lines = list(
		"greeting" = list(
			"mood" = "idle",
			"en" = list(
				"Good day. Take your time looking over the list.",
				"Welcome. Let me know if you're buying or leaving books to appraise.",
				"Hello. Quiet day so far.",
			),
			"ru" = list(
				"Добрый день. Не торопитесь, посмотрите список.",
				"Добро пожаловать. Если ищете что-то или принесли книги - говорите.",
				"Здравствуйте. Сегодня на удивление тихо.",
			),
		),
		"buy" = list(
			"mood" = "happy",
			"en" = list(
				"Safe travels.",
				"Here you go, all packed.",
			),
			"ru" = list(
				"Доброй вам дороги.",
				"Держите, всё упаковано.",
			),
		),
		"buyback_accept" = list(
			"mood" = "idle",
			"en" = list("I'll put this in storage and bring your coin."),
			"ru" = list("Уберу в ящик и принесу плату."),
		),
		"buyback_done" = list(
			"mood" = "happy",
			"en" = list(
				"All put away. Here is your payment.",
				"Here you are. Thank you for bringing it by.",
			),
			"ru" = list(
				"Всё уложено. Вот ваша плата.",
				"Держите. Спасибо, что занесли.",
			),
		),
		"haggle_win" = list(
			"mood" = "happy",
			"en" = list(
				"You have a fair argument. I can lower it slightly.",
				"Agreed, then. I'll adjust the figure.",
			),
			"ru" = list(
				"В ваших словах есть резон. Снижу немного.",
				"Хорошо, договорились. Поправлю сумму.",
			),
		),
		"haggle_fail" = list(
			"mood" = "annoyed",
			"en" = list(
				"Please don't push the matter. I'd rather raise the price than argue.",
				"I'm afraid that won't work. My terms stand higher now.",
			),
			"ru" = list(
				"Прошу, не настаивайте. Мне проще поднять цену, чем спорить.",
				"Боюсь, так не выйдет. Теперь мои условия строже.",
			),
		),
		"ambient_counter" = list(
			"mood" = "idle",
			"en" = list(
				"*touches the silver crescent at her throat*",
				"*smooths a folded page corner*",
				"*looks briefly toward the window*",
			),
			"ru" = list(
				"*касается серебряного полумесяца на шее*",
				"*разглаживает загнутый уголок страницы*",
				"*коротко смотрит в окно*",
				"Хм-м-м...",
				"М-да... тихо.",
			),
		),
		"ambient_rest" = list(
			"mood" = "idle",
			"en" = list(
				"*hums quietly under her breath*",
				"It should be clear tonight.",
				"Hmm...",
			),
			"ru" = list(
				"*тихо напевает себе под нос*",
				"К вечеру должно проясниться.",
				"Пу-пу-пу... тихий день.",
			),
		),
		"ambient_sleep" = list(
			"mood" = "idle",
			"en" = list(
				"*breathes quietly*",
				"...past the river...",
				"*turns over silently*",
			),
			"ru" = list(
				"*ровно дышит во сне*",
				"...за рекой...",
				"*тихо переворачивается*",
			),
		),
	)

/datum/clerk_personality/seraphina/is_loved_gift(obj/item/I)
	if(!isitem(I))
		return FALSE
	return istype(I, /obj/item/book) || istype(I, /obj/item/instrument)


// ----------------------------------------------------------------------------
// 5. SKRIX COPPERFANG - Kobold, M, Adult, Energetic shiny-loving clerk
// ----------------------------------------------------------------------------
/datum/clerk_personality/skrix
	id = "skrix"
	name_en = "Skrix Copperfang"
	name_ru = "Скрикс Медный Клык"
	title_en = "Guild Shiny-Counter"
	title_ru = "Гильдейский счетовод-кобольд"
	desc_en = "An energetic copper-scaled kobold wearing a slightly oversized guild jacket, a monocle, and a jingling coin pouch. He darts to the stockroom at impressive speed."
	desc_ru = "Юркий медно-рыжий кобольд в чуть великоватом гильдейском камзоле, с моноклем и звенящим кошелем. Носится на склад быстрее любого человека."
	species_path = /datum/species/kobold
	gender = MALE
	skin_tone = SKIN_COLOR_COPPER
	hair_color = "#B86028"
	eye_color = "#E0B830"
	outfit_path = /datum/outfit/silverface_clerk/skrix
	clerk_charisma_min = 9
	clerk_charisma_max = 13
	step_delay = 0.28 SECONDS
	buyback_mult = 0.62
	shiny_buyback_mult = 1.25
	tool_buyback_mult = 0.90
	strengths_en = "Fastest runner on the counter; pays extra for jewelry (1.25x)."
	strengths_ru = "Самый быстрый на складе; дороже берёт украшения (1.25x)."
	weaknesses_en = "Easily charmed by rings, amulets, and polished brass."
	weaknesses_ru = "Слаб к кольцам, амулетам и начищенной латуни."
	likes_en = "Clean coins, rings, amulets, fair counts."
	likes_ru = "Чистые монеты, кольца, амулеты, точный счёт."
	dislikes_en = "Arrogant nobles (charm penalty), heavy plain tools."
	dislikes_ru = "Высокомерная знать (штраф к лести), грубые инструменты."
	favored_text_en = "Kobolds, dragonborn, halflings, lizardfolk."
	favored_text_ru = "Кобольды, драконорождённые, полурослики, людоящеры."
	disliked_text_en = "Elves, harpies."
	disliked_text_ru = "Эльфы, гарпии."
	gift_hint_en = "A ring or amulet boosts charm checks (+4)."
	gift_hint_ru = "Кольцо или амулет повышают шанс лести (+4)."
	gift_bonus = 4
	favored_species = list(
		/datum/species/kobold,
		/datum/species/dragonborn,
		/datum/species/halfling,
		/datum/species/lizardfolk,
	)
	disliked_species = list(
		/datum/species/elf,
		/datum/species/harpy,
	)
	dislikes_nobles = TRUE
	lines = list(
		"greeting" = list(
			"mood" = "happy",
			"en" = list(
				"Good day. Point at what you need, I'm quick with the crates.",
				"Hello. Coin on the desk first, please - easier to keep count.",
				"Oh, a customer. Give me a second to adjust the monocle.",
			),
			"ru" = list(
				"Добрый день. Показывай в списке, я быстро сбегаю.",
				"Здравствуй. Монеты лучше сразу на край стола, так удобнее считать.",
				"А, посетитель. Секунду, монокль поправлю.",
			),
		),
		"buy" = list(
			"mood" = "happy",
			"en" = list(
				"All counted and packed. Here you go.",
				"Good coin. Anything else before I close the book?",
			),
			"ru" = list(
				"Всё сошлось, забирай.",
				"Хорошие монеты. Ещё что-нибудь нужно?",
			),
		),
		"buyback_accept" = list(
			"mood" = "idle",
			"en" = list("I'll carry this to the crate and bring your coin right back."),
			"ru" = list("Сейчас отнесу это в ящик и сразу вернусь с оплатой."),
		),
		"buyback_done" = list(
			"mood" = "happy",
			"en" = list(
				"Packed away. Here's your coin, counted twice.",
				"Done. That should be exact.",
			),
			"ru" = list(
				"Убрал. Вот монеты, пересчитал дважды.",
				"Готово. Всё должно быть ровно.",
			),
		),
		"haggle_win" = list(
			"mood" = "happy",
			"en" = list(
				"Alright, you make sense. A little less then.",
				"Fine, fine. I can lower it a bit.",
			),
			"ru" = list(
				"Ладно, в этом есть смысл. Чуть скину.",
				"Хорошо. Могу немного уступить.",
			),
		),
		"haggle_fail" = list(
			"mood" = "annoyed",
			"en" = list(
				"No, the numbers don't work like that. Price goes up.",
				"I counted twice. That's too low - price is higher now.",
			),
			"ru" = list(
				"Нет, так счёт не сходится. Теперь дороже.",
				"Я пересчитал дважды. Это мало - придётся накинуть сверху.",
			),
		),
		"ambient_counter" = list(
			"mood" = "idle",
			"en" = list(
				"*wipes his monocle with his cuff*",
				"*stacks two coins neatly by edge*",
				"*checks a loose button on his jacket*",
			),
			"ru" = list(
				"*протирает монокль манжетой*",
				"*ровняет две монеты ребром к ребру*",
				"*проверяет пуговицу на камзоле*",
				"Пу-пу-пу...",
				"М-да... хм-м...",
			),
		),
		"ambient_rest" = list(
			"mood" = "idle",
			"en" = list(
				"*taps his coin pouch absentmindedly*",
				"Clean brass almost passes for gold in bad light.",
				"Hmm... slow shift.",
			),
			"ru" = list(
				"*рассеянно похлопывает по кошелю*",
				"В полумраке чистая латунь почти как золото.",
				"М-да... пока тихо.",
			),
		),
		"ambient_sleep" = list(
			"mood" = "idle",
			"en" = list(
				"*mutters softly in his sleep*",
				"...three coppers short...",
				"*curls up quietly*",
			),
			"ru" = list(
				"*тихо бормочет во сне*",
				"...трёх медяков не хватает...",
				"*сворачивается поудобнее*",
			),
		),
	)

/datum/clerk_personality/skrix/is_loved_gift(obj/item/I)
	if(!isitem(I))
		return FALSE
	return istype(I, /obj/item/clothing/ring) || istype(I, /obj/item/clothing/neck)
