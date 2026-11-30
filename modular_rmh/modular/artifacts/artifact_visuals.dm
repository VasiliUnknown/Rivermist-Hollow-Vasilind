/proc/artifact_normalize_mask(raw)
	var/mode = artifact_number(raw, ARTIFACT_MASK_NONE, ARTIFACT_MASK_NONE, ARTIFACT_MASK_MAX)
	if(mode in list(ARTIFACT_MASK_OLD_BEAT, ARTIFACT_MASK_OLD_SEAL, ARTIFACT_MASK_OLD_PRISM))
		return ARTIFACT_MASK_NONE
	return mode

/proc/artifact_normalize_activation(raw)
	var/mode = artifact_number(raw, ARTIFACT_ACT_AUTO, ARTIFACT_ACT_NONE, ARTIFACT_ACT_MAX)
	return mode == ARTIFACT_ACT_OLD_FIRE ? ARTIFACT_ACT_NONE : mode

/proc/artifact_resolve_mask(mode, pool, hint)
	if(mode != ARTIFACT_MASK_AUTO)
		return mode
	if(hint)
		return hint
	switch(pool)
		if(ARTIFACT_POOL_COMBAT)
			return ARTIFACT_MASK_GLOW
		if(ARTIFACT_POOL_CHAOS)
			return ARTIFACT_MASK_DISTORT
		if(ARTIFACT_POOL_ERP)
			return ARTIFACT_MASK_RUNE
	return ARTIFACT_MASK_OBJECT_AURA

/proc/artifact_resolve_activation(mode, pool, hint)
	if(mode == ARTIFACT_ACT_RANDOM)
		// Both spark styles are reserved for explicit selection.
		return pick(ARTIFACT_ACT_FLASH, ARTIFACT_ACT_RING, ARTIFACT_ACT_SIGIL, ARTIFACT_ACT_ECLIPSE, ARTIFACT_ACT_IVY, ARTIFACT_ACT_MISSILE, ARTIFACT_ACT_SHIELD, ARTIFACT_ACT_MIST, ARTIFACT_ACT_HEX, ARTIFACT_ACT_BLESS, ARTIFACT_ACT_COUNTER)
	if(mode != ARTIFACT_ACT_AUTO)
		return mode
	if(hint)
		return hint
	switch(pool)
		if(ARTIFACT_POOL_COMBAT)
			return ARTIFACT_ACT_MISSILE
		if(ARTIFACT_POOL_CHAOS)
			return ARTIFACT_ACT_ECLIPSE
		if(ARTIFACT_POOL_ERP)
			return ARTIFACT_ACT_SIGIL
	return ARTIFACT_ACT_BLESS

/// Icon, state, duration in deciseconds. The original preset numbers stay stable.
/proc/artifact_activation_pattern(mode)
	var/static/list/patterns = list(
		"2" = list(ARTIFACT_VFX_ICON, "activation_flash", 7),
		"3" = list(ARTIFACT_VFX_ICON, "activation_ring", 7),
		"4" = list(ARTIFACT_VFX_ICON, "activation_sigil", 7),
		"5" = list(ARTIFACT_VFX_ICON, "activation_eclipse", 7),
		"6" = list(ARTIFACT_VFX_ICON, "activation_ivy", 7),
		"7" = list(ARTIFACT_VFX_ICON, "activation_sparks", 7),
		"9" = list('icons/obj/projectiles.dmi', "magicmd", 5),
		"10" = list(ARTIFACT_VFX_ICON, "activation_shield_gas", 5),
		"12" = list('icons/effects/96x96.dmi', "void_blink_in", 7),
		"13" = list('icons/effects/spell_cast.dmi', "rune", 16),
		"14" = list('icons/effects/effects.dmi', "blessed", 12),
		"15" = list('icons/effects/effects.dmi', "emppulse", 8),
		"16" = list('icons/effects/effects.dmi', "shieldsparkles", 6),
	)
	return patterns["[mode]"]

/proc/artifact_visual_intensity(revealed)
	return revealed ? 218 : 48

/// Center the glyph in one map cell even on a large item or an enlarged wearer.
/proc/artifact_visual_appearance(icon_file, state, atom/anchor, opacity, tint, layer = FLOAT_LAYER)
	var/list/sprite = get_icon_dimensions(icon_file)
	var/width = sprite["width"]
	var/height = sprite["height"]
	var/mutable_appearance/appearance = mutable_appearance(icon_file, state, layer = layer, alpha = opacity, color = tint, appearance_flags = RESET_TRANSFORM)
	if(isitem(anchor) && anchor.icon)
		var/list/offsets = anchor.get_oversized_icon_offsets()
		appearance.pixel_x = offsets["x"]
		appearance.pixel_y = offsets["y"]
	appearance.pixel_x -= (width - world.icon_size) * 0.5
	appearance.pixel_y -= (height - world.icon_size) * 0.5
	var/fit = min(1, world.icon_size / max(width, height))
	if(fit < 1)
		var/matrix/scaled = matrix()
		scaled.Scale(fit, fit)
		appearance.transform = scaled
	return appearance

/// Use the sprite's own alpha as the stencil. The filter never draws onto the wearer or the floor.
/proc/artifact_inset_mask(state, target_icon, tint)
	if(!target_icon)
		return
	var/static/list/textures = list()
	var/list/dimensions = get_icon_dimensions(target_icon)
	var/width = dimensions["width"]
	var/height = dimensions["height"]
	var/key = "[state]:[width]x[height]"
	var/texture = textures[key]
	if(!texture)
		var/icon/tile = icon(ARTIFACT_VFX_ICON, state, frame = 1)
		tile.Scale(width, height)
		texture = fcopy_rsc(tile)
		textures[key] = texture
	return layering_filter(icon = texture, color = tint, blend_mode = BLEND_INSET_OVERLAY)

/proc/artifact_mask_filter(mode, tint, revealed, target_icon)
	switch(mode)
		if(ARTIFACT_MASK_DIRTY)
			var/shade = revealed ? 0.53 : 0.88
			return color_matrix_filter(list(shade, 0, 0, 0, 0, shade, 0, 0, 0, 0, shade, 0, 0, 0, 0, 1, 0, 0, 0, 0))
		if(ARTIFACT_MASK_BRIGHT)
			var/gain = revealed ? 1.65 : 1.12
			return color_matrix_filter(list(gain, 0, 0, 0, 0, gain, 0, 0, 0, 0, gain, 0, 0, 0, 0, 1, 0, 0, 0, 0))
		if(ARTIFACT_MASK_GLOW)
			return outline_filter(1, "[tint][revealed ? "76" : "14"]")
		if(ARTIFACT_MASK_LEGACY_PULSE)
			return outline_filter(1, "[tint][revealed ? "C6" : "20"]")
		if(ARTIFACT_MASK_DISTORT)
			return wave_filter(0.5, 0.5, revealed ? 0.78 : 0.14, 0)
		if(ARTIFACT_MASK_OBJECT_AURA)
			return drop_shadow_filter(0, 0, 2, 1, "[tint][revealed ? "8A" : "16"]")
		if(ARTIFACT_MASK_EMBER)
			return drop_shadow_filter(0, 1, 0.6, 0.4, revealed ? "#F88339C8" : "#C239343A")
		if(ARTIFACT_MASK_RUNE)
			return artifact_inset_mask("mask_glagolitic", target_icon, "[tint][revealed ? "F2" : "39"]")
		if(ARTIFACT_MASK_SPARKS)
			return artifact_inset_mask("mask_item_sparks", target_icon, "[tint][revealed ? "F2" : "33"]")

/proc/artifact_animate_mask(visual_filter, mode, tint, revealed)
	switch(mode)
		if(ARTIFACT_MASK_DISTORT)
			animate(visual_filter, offset = 1, time = 2.5 SECONDS, loop = -1)
		if(ARTIFACT_MASK_LEGACY_PULSE)
			animate(visual_filter, color = "[tint][revealed ? "32" : "06"]", time = 1.2 SECONDS, loop = -1, easing = SINE_EASING)
			animate(color = "[tint][revealed ? "C6" : "20"]", time = 1.2 SECONDS, easing = SINE_EASING)
		if(ARTIFACT_MASK_EMBER)
			animate(visual_filter, y = 1.5, color = revealed ? "#F05026AD" : "#A2293028", time = 3, loop = -1)
			animate(y = 1, color = revealed ? "#F88339C8" : "#C239343A", time = 3)
		if(ARTIFACT_MASK_SPARKS)
			animate(visual_filter, color = "[tint][revealed ? "45" : "0B"]", time = 3, loop = -1)
			animate(color = "[tint][revealed ? "F2" : "33"]", time = 2)

/datum/component/artifact/proc/apply_item_visual_mask(tint)
	var/obj/item/item = parent
	if(QDELETED(item))
		return
	var/datum/artifact_effect/primary = effects[1]
	resolved_mask = artifact_resolve_mask(visual_mask, primary.pool_flag, primary.mask_hint)
	item.remove_filter("artifact_mask")
	var/list/filter_data = artifact_mask_filter(resolved_mask, tint, identified, item.icon)
	if(filter_data)
		item.add_filter("artifact_mask", 2, filter_data)
		artifact_animate_mask(item.get_filter("artifact_mask"), resolved_mask, tint, identified)
	update_held_ember()
	if(wear_slot == ITEM_SLOT_HANDS)
		wearer?.update_inv_hands()
	wearer?.update_appearance(UPDATE_OVERLAYS)

/datum/component/artifact/proc/clear_item_visual_mask()
	var/obj/item/item = parent
	if(!QDELETED(item))
		item.remove_filter("artifact_mask")

/datum/component/artifact/proc/update_held_ember()
	if(wearer && resolved_mask == ARTIFACT_MASK_EMBER && wear_slot == ITEM_SLOT_HANDS)
		wearer.add_filter("artifact_ember_[REF(src)]", 2, outline_filter(1, identified ? "#CC29277A" : "#B529302F"))

/datum/component/artifact/proc/on_inhand_appearances(obj/item/item, mutable_appearance/front, mutable_appearance/back)
	SIGNAL_HANDLER
	if(!resolved_mask || resolved_mask == ARTIFACT_MASK_EMBER)
		return
	for(var/mutable_appearance/held as anything in list(front, back))
		if(!held)
			continue
		var/list/mask = artifact_mask_filter(resolved_mask, mask_color, identified, held.icon)
		if(mask)
			held.filters += filter(arglist(mask))

/datum/component/artifact/proc/show_activation_visual(mob/living/user, visible_to_others, datum/artifact_effect/fired)
	var/datum/artifact_effect/theme = fired || effects[1]
	var/style = artifact_resolve_activation(settings["activation_style"], theme.pool_flag, theme.activation_hint)
	project_activation(user, user, style, visible_to_others)
	for(var/atom/recipient as anything in activation_recipients)
		if(recipient != user)
			project_activation(recipient, user, style)
	for(var/atom/recipient as anything in private_activation_recipients)
		if(recipient != user && !(recipient in activation_recipients))
			project_activation(recipient, user, style, publicly = FALSE)

/datum/component/artifact/proc/project_activation(atom/anchor, mob/living/caster, style, publicly = TRUE, tint)
	var/list/pattern = artifact_activation_pattern(style)
	if(!pattern || QDELETED(anchor))
		return
	var/list/readers = list()
	if(!publicly)
		if(caster.client)
			readers += caster.client
	else if(!identified)
		for(var/mob/living/reader in viewers(ARTIFACT_USE_RANGE, anchor))
			if(reader.client && reader.see_invisible >= anchor.invisibility && artifact_insight_skill(reader) >= 3)
				readers += reader.client
	if(!publicly && !length(readers))
		return
	var/datum/artifact_visual_pulse/pulse = new(anchor, pattern[3], src)
	if(publicly)
		pulse.show_public(pattern[1], pattern[2], artifact_visual_intensity(identified))
	if(length(readers))
		var/image/bright = pulse.make_image(pattern[1], pattern[2], artifact_visual_intensity(publicly || identified || artifact_insight_skill(caster) >= 3), tint)
		pulse.show_private(bright, readers)
	return pulse

/datum/component/artifact/proc/clear_visual_pulses()
	var/list/old_pulses = visual_pulses
	visual_pulses = null
	QDEL_LIST(old_pulses)

/// Owns one timed visual and the clients viewing its private appearance.
/datum/artifact_visual_pulse
	var/datum/weakref/anchor_ref
	var/datum/weakref/artifact_ref
	var/datum/weakref/public_visual_ref
	var/image/private_visual
	var/list/readers
	var/expiry
	var/datum/weakref/preview_item_ref

/datum/artifact_visual_pulse/New(atom/new_anchor, duration, datum/component/artifact/source, obj/item/previewed, use_world_time = FALSE)
	anchor_ref = WEAKREF(new_anchor)
	if(source)
		artifact_ref = WEAKREF(source)
		LAZYADD(source.visual_pulses, src)
	RegisterSignal(new_anchor, COMSIG_PARENT_QDELETING, PROC_REF(anchor_lost))
	if(previewed)
		preview_item_ref = WEAKREF(previewed)
		RegisterSignal(previewed, COMSIG_MOVABLE_MOVED, PROC_REF(anchor_lost))
		if(previewed != new_anchor)
			RegisterSignal(previewed, COMSIG_PARENT_QDELETING, PROC_REF(anchor_lost))
	var/timer_flags = TIMER_STOPPABLE | (use_world_time ? 0 : TIMER_CLIENT_TIME)
	expiry = addtimer(CALLBACK(src, PROC_REF(expire)), duration, timer_flags)

/datum/artifact_visual_pulse/proc/show_public(icon_file, state, opacity)
	var/atom/anchor = anchor_ref.resolve()
	var/atom/movable/flick_visual/public_visual = mount_public(artifact_visual_appearance(icon_file, state, anchor, opacity, null, ABOVE_ALL_MOB_LAYER))
	if(public_visual)
		flick(state, public_visual)

/datum/artifact_visual_pulse/proc/mount_public(mutable_appearance/display)
	var/atom/anchor = anchor_ref.resolve()
	if(!anchor)
		return null
	var/atom/movable/flick_visual/public_visual = new(isturf(anchor) ? anchor : null)
	public_visual_ref = WEAKREF(public_visual)
	public_visual.appearance = display
	public_visual.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	if(ismovable(anchor))
		var/atom/movable/holder = anchor
		holder.vis_contents += public_visual
		public_visual.vis_flags = VIS_INHERIT_ID | VIS_INHERIT_PLANE
	return public_visual

/datum/artifact_visual_pulse/proc/make_image(icon_file, state, opacity, tint)
	var/atom/anchor = anchor_ref.resolve()
	var/image/glyph = image(loc = anchor)
	glyph.appearance = artifact_visual_appearance(icon_file, state, anchor, opacity, tint, ABOVE_ALL_MOB_LAYER)
	return glyph

/datum/artifact_visual_pulse/proc/show_private(image/glyph, list/client/viewing)
	private_visual = glyph
	readers = list()
	for(var/client/reader as anything in viewing)
		var/mob/observer = reader.mob
		var/datum/weakref/observer_ref = WEAKREF(observer)
		if(!observer_ref || readers[observer_ref])
			continue
		readers[observer_ref] = WEAKREF(reader)
		RegisterSignal(observer, COMSIG_MOB_LOGOUT, PROC_REF(reader_lost))
		if(observer_ref != anchor_ref)
			RegisterSignal(observer, COMSIG_PARENT_QDELETING, PROC_REF(reader_lost))
		reader.images += private_visual

/datum/artifact_visual_pulse/proc/reader_lost(mob/observer)
	SIGNAL_HANDLER
	var/datum/weakref/observer_ref = observer.weak_reference
	var/datum/weakref/reader_ref = readers?[observer_ref]
	if(!reader_ref)
		return
	var/client/reader = reader_ref.resolve()
	reader?.images.Remove(private_visual)
	readers -= observer_ref
	UnregisterSignal(observer, COMSIG_MOB_LOGOUT)
	if(observer_ref != anchor_ref)
		UnregisterSignal(observer, COMSIG_PARENT_QDELETING)
	if(!length(readers) && !public_visual_ref?.resolve())
		qdel(src)

/datum/artifact_visual_pulse/proc/anchor_lost()
	SIGNAL_HANDLER
	qdel(src)

/datum/artifact_visual_pulse/proc/expire()
	expiry = null
	qdel(src)

/datum/artifact_visual_pulse/Destroy()
	deltimer(expiry)
	var/atom/anchor = anchor_ref?.resolve()
	var/obj/item/preview_item = preview_item_ref?.resolve()
	if(anchor)
		UnregisterSignal(anchor, COMSIG_PARENT_QDELETING)
	if(preview_item)
		UnregisterSignal(preview_item, list(COMSIG_MOVABLE_MOVED, COMSIG_PARENT_QDELETING))
	var/atom/movable/flick_visual/public_visual = public_visual_ref?.resolve()
	if(public_visual)
		var/atom/movable/holder = anchor
		if(istype(holder))
			holder.vis_contents -= public_visual
		qdel(public_visual)
	if(private_visual)
		for(var/datum/weakref/observer_ref as anything in readers)
			var/datum/weakref/reader_ref = readers[observer_ref]
			var/mob/observer = observer_ref.resolve()
			var/client/reader = reader_ref.resolve()
			if(observer)
				UnregisterSignal(observer, list(COMSIG_MOB_LOGOUT, COMSIG_PARENT_QDELETING))
			reader?.images.Remove(private_visual)
	var/datum/component/artifact/artifact = artifact_ref?.resolve()
	if(artifact)
		LAZYREMOVE(artifact.visual_pulses, src)
	anchor_ref = null
	preview_item_ref = null
	public_visual_ref = null
	private_visual = null
	readers = null
	artifact_ref = null
	return ..()

/// Shared sprite and animation parameters for a spell or one of its secondary glyphs.
/datum/artifact_spell_profile
	var/shape
	var/icon_file
	var/icon_state
	var/tint
	/// Base lifetime in deciseconds.
	var/lifetime
	var/knowledge_only

/datum/artifact_spell_profile/New(shape, icon_file, icon_state, tint, lifetime, knowledge_only = FALSE)
	src.shape = shape
	src.icon_file = icon_file
	src.icon_state = icon_state
	src.tint = tint
	src.lifetime = lifetime
	src.knowledge_only = knowledge_only

/proc/artifact_spell_visual_profile(visual_type)
	RETURN_TYPE(/datum/artifact_spell_profile)
	var/static/datum/artifact_spell_profile/profiles = list(
		/datum/artifact_effect/arcane/missile = new /datum/artifact_spell_profile("darts", 'icons/obj/projectiles.dmi', "magicmd", "#A197FF", 5),
		/datum/artifact_effect/arcane/shield = new /datum/artifact_spell_profile("ward", ARTIFACT_VFX_ICON, "shield_gas", "#9EDBFF", 8),
		/datum/artifact_effect/arcane/burning_hands = new /datum/artifact_spell_profile("cone", 'icons/effects/fire.dmi', "2", "#FFC177", 7),
		/datum/artifact_effect/arcane/misty_step = new /datum/artifact_spell_profile("shift", 'icons/effects/96x96.dmi', "smoke2", "#C5DCFF", 9),
		/datum/artifact_effect/arcane/hex = new /datum/artifact_spell_profile("sigil", 'icons/effects/effects.dmi', "curse", "#B67BEF", 10),
		/datum/artifact_effect/arcane/bless = new /datum/artifact_spell_profile("blessing", ARTIFACT_VFX_ICON, "activation_ring", "#FFF1A2", 10),
		/datum/artifact_effect/arcane/counterspell = new /datum/artifact_spell_profile("suppression", 'icons/effects/effects.dmi', "emppulse", "#B1E9FF", 8),
		/datum/artifact_effect/arcane/compelled_duel = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "light_beam", "#F8CF65", 9),
		/datum/artifact_effect/ice/armor = new /datum/artifact_spell_profile("ward", 'icons/effects/effects.dmi', "shield1", "#A6F8FF", 8),
		/datum/artifact_effect/soft/cushion = new /datum/artifact_spell_profile("point", 'icons/effects/effects.dmi', "shield-flash", "#FFE3BE", 7),
		/datum/artifact_effect/sound/rally = new /datum/artifact_spell_profile("blessing", 'icons/effects/effects.dmi', "wave1", "#8CDDFF", 10),
		/datum/artifact_effect/light/diagnose = new /datum/artifact_spell_profile("rise", 'icons/effects/effects.dmi', "scanline", "#BFFFE3", 9),
		/datum/artifact_effect/light/flash = new /datum/artifact_spell_profile("ring", 'icons/effects/particles/special_particles.dmi', "32x32circle", "#FFF7D2", 7),
		/datum/artifact_effect/dark/veil = new /datum/artifact_spell_profile("point", ARTIFACT_VFX_ICON, "activation_eclipse", "#896DBB", 8),
		/datum/artifact_effect/dark/lose_target = new /datum/artifact_spell_profile("burst", 'icons/effects/effects.dmi', "ion_fade", "#B0A9C8", 9),
		/datum/artifact_effect/dark/dim = new /datum/artifact_spell_profile("zone", 'icons/effects/effects.dmi', "smoke", "#514474", 10),
		/datum/artifact_effect/poison/cloud = new /datum/artifact_spell_profile("zone", 'icons/effects/effects.dmi', "smoke", "#A9EF71", 10),
		/datum/artifact_effect/plant/grove = new /datum/artifact_spell_profile("zone", 'icons/roguetown/misc/magick.dmi', "dendor_grow", "#A7FF91", 12),
		/datum/artifact_effect/water/wash = new /datum/artifact_spell_profile("ring", 'icons/effects/effects.dmi', "extinguish", "#A8F5FF", 9),
		/datum/artifact_effect/water/quench = new /datum/artifact_spell_profile("point", 'icons/effects/splash.dmi', "splash", "#92EBFF", 9),
		/datum/artifact_effect/water/slip = new /datum/artifact_spell_profile("point", 'icons/effects/water.dmi', "wet_floor", "#8BD7FF", 8),
		/datum/artifact_effect/wind/dash = new /datum/artifact_spell_profile("shift", 'icons/effects/particles/special_particles.dmi', "swoosh", "#C7EEFF", 7),
		/datum/artifact_effect/wind/gust = new /datum/artifact_spell_profile("projectile", 'icons/obj/projectiles.dmi', "blastwave", "#9DEFFF", 8),
		/datum/artifact_effect/wind/tailwind = new /datum/artifact_spell_profile("rise", 'icons/effects/particles/particle.dmi', "curl", "#D8FFEB", 9),
		/datum/artifact_effect/mechanism/bolt = new /datum/artifact_spell_profile("projectile", 'icons/obj/projectiles.dmi', "cbbolt", "#FFD588", 6),
		/datum/artifact_effect/mechanism/overclock = new /datum/artifact_spell_profile("burst", 'icons/effects/effects.dmi', "electricity2", "#F7AD60", 8),
		/datum/artifact_effect/mechanism/jam = new /datum/artifact_spell_profile("sigil", 'icons/effects/particles/special_particles.dmi', "8x8grid", "#D8755F", 10),
		/datum/artifact_effect/magnet/draw = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "purple_lightning", "#C79EFF", 8),
		/datum/artifact_effect/magnet/disarm = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "lightning3", "#FFE49A", 7),
		/datum/artifact_effect/magnet/fetch = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "chain", "#9FF6DF", 8),
		/datum/artifact_effect/sweet/comfort = new /datum/artifact_spell_profile("rise", 'icons/effects/effects.dmi', "heal", "#FFD18E", 10),
		/datum/artifact_effect/sweet/rush = new /datum/artifact_spell_profile("burst", 'icons/effects/particles/special_particles.dmi', "starlarge", "#FF986D", 7),
		/datum/artifact_effect/sweet/distract = new /datum/artifact_spell_profile("sigil", 'icons/effects/particles/particle.dmi', "spiral", "#F2B1FF", 10),
		/datum/artifact_effect/code/echo_anchor = new /datum/artifact_spell_profile("shift", 'icons/effects/96x96.dmi', "phog1", "#ABC5FF", 8),
		/datum/artifact_effect/code/suppress = new /datum/artifact_spell_profile("suppression", 'icons/effects/effects.dmi', "purplecrack", "#E0DCFF", 8),
		/datum/artifact_effect/code/relocate = new /datum/artifact_spell_profile("shift", 'icons/effects/96x96.dmi', "void_blink_in", "#B2BEF8", 9),
		/datum/artifact_effect/code/replay = new /datum/artifact_spell_profile("rise", 'icons/effects/effects.dmi', "ion_trails", "#D3B4FF", 8),
		/datum/artifact_effect/mirror/copy = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "medbeam", "#E7F3FF", 8),
		/datum/artifact_effect/mirror/crack = new /datum/artifact_spell_profile("sigil", 'icons/effects/effects.dmi', "blueshatter", "#B2CAFF", 9),
		/datum/artifact_effect/blast/micro = new /datum/artifact_spell_profile("burst", 'icons/effects/96x96.dmi', "explosionfast", "#FFD39F", 8),
		/datum/artifact_effect/blast/shards = new /datum/artifact_spell_profile("burst", 'icons/effects/effects.dmi', "greenshatter2", "#C7ECFF", 8),
		/datum/artifact_effect/blast/wave = new /datum/artifact_spell_profile("ring", 'icons/effects/effects.dmi', "wave4", "#B2DEFF", 8),
		/datum/artifact_effect/music/chorus = new /datum/artifact_spell_profile("blessing", 'icons/effects/effects.dmi', "barriershimmer", "#87C4FF", 10),
		/datum/artifact_effect/music/lullaby = new /datum/artifact_spell_profile("rise", 'icons/effects/music-note.dmi', "music_note", "#A8C8FF", 12),
		/datum/artifact_effect/bone/servant = new /datum/artifact_spell_profile("summon", 'icons/obj/rune.dmi', "summon", "#D4C0AA", 12),
		/datum/artifact_effect/absurd/echo = new /datum/artifact_spell_profile("ring", 'icons/effects/effects.dmi', "wave2", "#FFCDF4", 8),
		/datum/artifact_effect/absurd/duck = new /datum/artifact_spell_profile("feathers", 'icons/roguetown/items/natural.dmi', "feather", "#FFF6D8", 10),
		/datum/artifact_effect/absurd/chaos = new /datum/artifact_spell_profile("confetti", 'icons/effects/particles/generic_particles.dmi', "square", "#FFD26B", 10),
		/datum/artifact_effect/absurd/court = new /datum/artifact_spell_profile("rise", 'icons/obj/items_and_weapons.dmi', "toyhammer", "#FFC78C", 10),
		/datum/artifact_effect/water/mend = new /datum/artifact_spell_profile("rise", 'icons/effects/miracle-healing.dmi', "heal_pantheon", "#A4F7EC", 9),
		/datum/artifact_effect/light/lantern = new /datum/artifact_spell_profile("ward", ARTIFACT_VFX_ICON, "lantern", "#FFD49B", 9),
		/datum/artifact_effect/charge/heal = new /datum/artifact_spell_profile("point", 'icons/effects/miracle-healing.dmi', "heal_psycross", "#9FFFAB", 8),
		/datum/artifact_effect/charge/cleanse = new /datum/artifact_spell_profile("ring", 'icons/effects/effects.dmi', "purplesparkles", "#E7E2FF", 9),
		/datum/artifact_effect/charge/shield = new /datum/artifact_spell_profile("ward", 'icons/effects/effects.dmi', "m_shield", "#FFE497", 8),
		/datum/artifact_effect/charge/stamina = new /datum/artifact_spell_profile("rise", 'icons/effects/particles/generic_particles.dmi', "up_arrow", "#F8CB63", 8),
		/datum/artifact_effect/charge/mana = new /datum/artifact_spell_profile("rise", 'icons/effects/spell_cast.dmi', "particle_up", "#9FAEFF", 8),
		/datum/artifact_effect/charge/evade = new /datum/artifact_spell_profile("shift", 'icons/effects/effects.dmi', "phaseout", "#C3E4FF", 7),
		/datum/artifact_effect/story = new /datum/artifact_spell_profile("rise", 'icons/effects/effects.dmi', "paper_scatter", "#FFE7A9", 10),
		/datum/artifact_effect/code/swap_position = new /datum/artifact_spell_profile("swap", 'icons/effects/effects.dmi', "phasein", "#BB90FF", 9),
		/datum/artifact_effect/code/pocket_stash = new /datum/artifact_spell_profile("pull", 'icons/effects/particles/special_particles.dmi', "tpbeam", "#96F6DB", 9),
		/datum/artifact_effect/erp/tether = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "n_beam", "#F7AAE9", 8),
		/datum/artifact_effect/erp/clasp = new /datum/artifact_spell_profile("point", ARTIFACT_VFX_ICON, "activation_sparks", "#FFAADD", 7),
		/datum/artifact_effect/erp/empathic_link = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "sendbeam", "#DBADFF", 9),
		"echo_marker" = new /datum/artifact_spell_profile("ward", 'icons/obj/rune.dmi', "shade5", "#A8AEED", 8, TRUE),
	)
	return profiles[visual_type]

/datum/component/artifact/proc/remember_spell_reader(mob/observer)
	var/datum/identity = observer.mind || observer
	if(QDELETED(identity))
		return
	for(var/datum/weakref/reader_ref as anything in recognized_readers)
		if(!reader_ref.resolve())
			LAZYREMOVE(recognized_readers, reader_ref)
	LAZYOR(recognized_readers, WEAKREF(identity))

/datum/component/artifact/proc/spell_visual_is_public(knowledge_only)
	var/mode = settings["spell_visibility"]
	return mode == ARTIFACT_SPELL_ALWAYS_VISIBLE || (mode != ARTIFACT_SPELL_ALWAYS_HIDDEN && identified && !knowledge_only)

/datum/component/artifact/proc/can_see_spell_visual(mob/observer, knowledge_only)
	if(!observer?.client || settings["spell_visibility"] == ARTIFACT_SPELL_ALWAYS_HIDDEN)
		return FALSE
	if(spell_visual_is_public(knowledge_only))
		return TRUE
	var/datum/identity = observer.mind || observer
	if(identity.weak_reference && (identity.weak_reference in recognized_readers))
		return TRUE
	if(knowledge_only || !isliving(observer))
		return FALSE
	var/datum/action/cooldown/artifact_appraise/assessment = locate() in observer.actions
	return (assessment?.owner == observer && assessment.appraise_flags) || artifact_insight_skill(observer) >= 3

/// Each pulse owns its timer and audience. Hidden casts never mount a public appearance.
/datum/artifact_effect/proc/spawn_spell_fx(list/rendered, datum/artifact_spell_profile/profile, atom/anchor, mob/living/partner, color_override, lifetime, turf/travel_from, delay = 0, rise = 0, expansion = 0, pixel_x_offset = 0, pixel_y_offset = 0, matrix/geometry, opacity = 205)
	if(QDELETED(anchor) || !get_turf(anchor) || QDELETED(holder) || !holder.wearer || holder.settings["spell_visibility"] == ARTIFACT_SPELL_ALWAYS_HIDDEN)
		return
	var/private_cast = pool_flag == ARTIFACT_POOL_ERP
	var/mob/living/caster = holder.wearer
	if(private_cast && !artifact_erp_allowed(caster, partner || caster))
		return
	var/publicly = !private_cast && holder.spell_visual_is_public(profile.knowledge_only)
	var/list/audience
	if(!publicly)
		for(var/mob/observer in viewers(7, anchor))
			if(observer.see_invisible < anchor.invisibility || (private_cast && observer != caster && observer != partner))
				continue
			if(holder.can_see_spell_visual(observer, profile.knowledge_only))
				LAZYADD(audience, observer.client)
		if(!length(audience))
			return

	var/duration = lifetime || profile.lifetime
	var/tint = color_override || profile.tint
	var/mutable_appearance/display = artifact_visual_appearance(profile.icon_file, profile.icon_state, anchor, opacity, tint, ABOVE_ALL_MOB_LAYER)
	if(geometry)
		display.transform = geometry
	var/end_x = display.pixel_x + pixel_x_offset
	var/end_y = display.pixel_y + pixel_y_offset
	display.pixel_x = end_x
	display.pixel_y = end_y
	if(travel_from)
		display.dir = get_dir(travel_from, anchor) || display.dir
		display.pixel_x += (travel_from.x - anchor.x) * world.icon_size
		display.pixel_y += (travel_from.y - anchor.y) * world.icon_size
	if(delay)
		display.alpha = 0
	if(expansion)
		display.transform = matrix(display.transform).Scale(0.25)

	var/datum/artifact_visual_pulse/pulse = new(anchor, delay + duration, holder, use_world_time = !!lifetime)
	// Consent changes may unequip an effect while its artifact stays equipped.
	if(private_cast)
		track_temporary_visual(pulse)
	rendered += WEAKREF(pulse)
	var/datum/glyph
	if(publicly)
		glyph = pulse.mount_public(display)
	else
		var/image/private_glyph = image(loc = anchor)
		private_glyph.appearance = display
		pulse.show_private(private_glyph, audience)
		glyph = private_glyph
	if(!glyph)
		qdel(pulse)
		return
	if(lifetime && !delay && !expansion && !travel_from && !rise)
		return
	animate(glyph, alpha = display.alpha, time = delay)
	if(delay)
		animate(alpha = opacity, time = 0)
	if(expansion)
		var/matrix/expanded = matrix(display.transform).Scale(expansion * 4)
		animate(transform = expanded, alpha = 0, time = duration)
	else if(travel_from || rise)
		animate(pixel_x = end_x, pixel_y = end_y + rise, time = max(1, duration - 2))
		animate(alpha = 0, time = 2)
	else if(!lifetime)
		animate(alpha = 0, time = duration)

/// Returns weak handles so sustained conditions may remove their glyphs early.
/datum/artifact_effect/proc/play_spell_visual(visual_type, atom/origin, atom/target, color_override = null, radius = 1, lifetime, mob/living/partner, count = 1)
	var/datum/artifact_spell_profile/profile = artifact_spell_visual_profile(visual_type)
	return render_spell_visual(profile, origin, target, color_override, radius, lifetime, partner, count)

/datum/artifact_effect/proc/render_spell_visual(datum/artifact_spell_profile/profile, atom/origin, atom/target, color_override, radius = 1, lifetime, mob/living/partner, count = 1, list/recipients)
	if(!profile || QDELETED(holder) || !holder.wearer || holder.settings["spell_visibility"] == ARTIFACT_SPELL_ALWAYS_HIDDEN)
		return null
	var/turf/from = get_turf(origin)
	var/turf/center = get_turf(target) || from
	if(!center)
		return null
	var/atom/anchor = QDELETED(target) ? center : target
	if(from?.z != center.z)
		from = center
	var/list/rendered = list()
	var/tint = color_override || profile.tint
	var/extent = clamp(radius || 1, 1, 5)
	switch(profile.shape)
		if("darts")
			var/static/datum/artifact_spell_profile/impact = new /datum/artifact_spell_profile("point", 'icons/effects/effects.dmi', "impact_laser_purple", "#D3B8FF", 4)
			for(var/index in 1 to clamp(count, 1, 8))
				var/delay = (index - 1) * 2
				spawn_spell_fx(rendered, profile, center, partner, tint, travel_from = from, delay = delay, pixel_y_offset = (index % 3 - 1) * 3)
				spawn_spell_fx(rendered, impact, center, partner, tint, delay = delay + profile.lifetime - 2)
		if("cone")
			var/static/datum/artifact_spell_profile/sparks = new /datum/artifact_spell_profile("point", 'icons/effects/particles/generic_particles.dmi', "spark", "#FFBC6D", 6)
			var/facing = origin.dir
			for(var/direction in list(turn(facing, -45), facing, turn(facing, 45)))
				var/turf/tip = get_step(from, direction)
				if(tip && !tip.density)
					spawn_spell_fx(rendered, profile, tip, partner, tint, travel_from = from)
					spawn_spell_fx(rendered, sparks, tip, partner, null, delay = 3, rise = 8)
		if("shift", "swap")
			spawn_spell_fx(rendered, profile, from, partner, tint)
			if(center != from)
				spawn_spell_fx(rendered, profile, center, partner, tint, delay = 2)
			if(profile.shape == "swap" && center != from)
				var/static/datum/artifact_spell_profile/trace = new /datum/artifact_spell_profile("beam", 'icons/effects/beam.dmi', "purple_lightning", "#BB90FF", 7)
				draw_spell_beam(rendered, trace, from, center, partner, tint)
		if("beam")
			draw_spell_beam(rendered, profile, from, center, partner, tint)
		if("projectile")
			spawn_spell_fx(rendered, profile, center, partner, tint, travel_from = from)
		if("pull")
			var/static/datum/artifact_spell_profile/portal = new /datum/artifact_spell_profile("point", ARTIFACT_VFX_ICON, "activation_eclipse", "#A3FFDE", 9)
			spawn_spell_fx(rendered, portal, from, partner, tint)
			if(center != from)
				spawn_spell_fx(rendered, profile, from, partner, tint, travel_from = center)
		if("ring", "blessing", "suppression")
			var/ring_extent = profile.shape == "suppression" ? 2 : 2 * extent + 1
			spawn_spell_fx(rendered, profile, center, partner, tint, expansion = ring_extent)
			if(profile.shape == "blessing")
				var/static/datum/artifact_spell_profile/column = new /datum/artifact_spell_profile("rise", 'icons/effects/spell_cast.dmi', "particle_up", "#EDDC83", 8)
				for(var/atom/recipient as anything in recipients)
					spawn_spell_fx(rendered, column, recipient, partner, tint, rise = 12)
			else if(profile.shape == "suppression")
				var/static/datum/artifact_spell_profile/fracture = new /datum/artifact_spell_profile("point", 'icons/effects/effects.dmi', "purplecrack", "#CFEEFF", 8)
				spawn_spell_fx(rendered, fracture, anchor, partner, tint, delay = 2)
		if("zone")
			draw_spell_zone(rendered, profile, center, partner, tint, extent, lifetime)
		if("burst", "confetti", "feathers")
			draw_spell_burst(rendered, profile, center, partner, tint, profile.shape)
		if("summon")
			var/static/datum/artifact_spell_profile/dust = new /datum/artifact_spell_profile("point", 'icons/effects/effects.dmi', "paperwiz_poof", "#D8CAAF", 8)
			spawn_spell_fx(rendered, profile, center, partner, tint)
			spawn_spell_fx(rendered, dust, center, partner, null, delay = 2, rise = 8)
		if("rise")
			spawn_spell_fx(rendered, profile, anchor, partner, tint, rise = 16)
		if("sigil")
			spawn_spell_fx(rendered, profile, anchor, partner, tint, pixel_y_offset = 9)
		if("ward")
			spawn_spell_fx(rendered, profile, anchor, partner, tint, lifetime, opacity = profile.knowledge_only ? 72 : 142)
		else
			spawn_spell_fx(rendered, profile, anchor, partner, tint, lifetime)
	return rendered

/datum/artifact_effect/proc/draw_spell_beam(list/rendered, datum/artifact_spell_profile/profile, turf/from, turf/destination, mob/living/partner, tint)
	if(!from || from == destination)
		spawn_spell_fx(rendered, profile, destination, partner, tint)
		return
	var/dx = destination.x - from.x
	var/dy = destination.y - from.y
	var/matrix/geometry = matrix()
	// Beam sprites run north to south. Rotate the stretched segment towards the target.
	geometry.Scale(0.7, sqrt(dx ** 2 + dy ** 2) / 2)
	geometry.Turn(delta_to_angle(dx, dy))
	var/pixel_x_offset = dx * world.icon_size / 4
	var/pixel_y_offset = dy * world.icon_size / 4
	spawn_spell_fx(rendered, profile, from, partner, tint, pixel_x_offset = pixel_x_offset, pixel_y_offset = pixel_y_offset, geometry = geometry)
	spawn_spell_fx(rendered, profile, destination, partner, tint, pixel_x_offset = -pixel_x_offset, pixel_y_offset = -pixel_y_offset, geometry = geometry)

/datum/artifact_effect/proc/draw_spell_zone(list/rendered, datum/artifact_spell_profile/profile, turf/center, mob/living/partner, tint, radius, lifetime)
	var/list/clear_tiles = view(radius, center)
	var/list/covered_tiles = list(center)
	for(var/direction in GLOB.alldirs)
		for(var/distance in list(ceil(radius / 2), radius))
			var/turf/tile = get_ranged_target_turf(center, direction, distance)
			if(tile && !tile.density && (tile in clear_tiles))
				covered_tiles |= tile
	for(var/turf/tile as anything in covered_tiles)
		spawn_spell_fx(rendered, profile, tile, partner, tint, lifetime, delay = lifetime ? 0 : get_dist(tile, center), opacity = 138)

/datum/artifact_effect/proc/draw_spell_burst(list/rendered, datum/artifact_spell_profile/profile, turf/center, mob/living/partner, tint, shape)
	var/static/datum/artifact_spell_profile/fragments = new /datum/artifact_spell_profile("point", 'icons/effects/particles/generic_particles.dmi', "glass", "#FFFFFF", 6)
	spawn_spell_fx(rendered, profile, center, partner, tint)
	var/part_index = 0
	var/static/list/confetti_colors = list("#F278BD", "#7DEBF4", "#FFD977", "#BCAAFF")
	for(var/direction in GLOB.alldirs)
		var/turf/edge = get_step(center, direction)
		if(edge && !edge.density)
			part_index++
			var/particle_tint = shape == "confetti" ? confetti_colors[(part_index - 1) % length(confetti_colors) + 1] : tint
			spawn_spell_fx(rendered, shape == "burst" ? fragments : profile, edge, partner, particle_tint, travel_from = center, delay = 1, rise = 4)

/proc/clear_artifact_spell_visuals(list/datum/weakref/pulse_refs)
	for(var/datum/weakref/pulse_ref as anything in pulse_refs)
		var/datum/artifact_visual_pulse/pulse = pulse_ref.resolve()
		if(pulse)
			qdel(pulse)
