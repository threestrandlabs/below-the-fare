class_name EncounterBeats
extends RefCounted
## Feedback choreography for card plays and the opponent's move (numbers, flashes, shakes).

const COLOR_DAMAGE := Color("#ff6b4a")
const COLOR_TALK := Color("#8fd3ff")
const COLOR_BLOCK := Color("#f5c56b")
const COLOR_MUTED := Color("#c9c3b8")


static func card_played(enc: Variant, card: CardData, prev: Dictionary) -> void:
	match card.effect_type:
		&"fight":
			if prev.resolve_delta != 0:
				enc.fx.float_text(enc.opp_panel, "%d RESOLVE" % prev.resolve_delta, COLOR_DAMAGE)
				enc.fx.flash(enc.opp_portrait, Color(1.8, 0.7, 0.6))
				enc.fx.shake(enc.opp_panel, 12.0)
				AudioManager.play_alert()
			else:
				enc.fx.float_text(enc.opp_panel, "GUARDED", COLOR_MUTED)
				enc.fx.shake(enc.opp_panel, 5.0)
			if prev.block_delta > 0:
				enc.fx.float_text(enc.ren_panel, "+%d BLOCK" % prev.block_delta, COLOR_BLOCK)
		&"talk":
			enc.fx.float_text(enc.opp_panel, "+%d TALK" % prev.talk_delta, COLOR_TALK)
			enc.fx.flash(enc.opp_portrait, Color(0.8, 1.1, 1.5))
			enc.fx.bob(enc.opp_panel)
			if prev.block_delta > 0:
				enc.fx.float_text(enc.ren_panel, "+%d BLOCK" % prev.block_delta, COLOR_BLOCK)
		&"block":
			enc.fx.float_text(enc.ren_panel, "+%d BLOCK" % prev.block_delta, COLOR_BLOCK)
			enc.fx.flash(enc.ren_portrait, Color(1.4, 1.25, 0.8))
			enc.fx.bob(enc.ren_panel)
		&"distract":
			enc.fx.float_text(enc.opp_panel, "DISTRACTED!", COLOR_BLOCK)
			enc.fx.pop(enc.intent_banner)
			enc.fx.shake(enc.opp_panel, 6.0)
		&"sneak":
			enc.fx.float_text(enc.ren_panel, "SLIPPING AWAY", COLOR_TALK)
		&"focus":
			enc.fx.float_text(enc.ren_panel, "+%d AP" % card.effect_amount, COLOR_TALK)
			enc.fx.flash(enc.ren_portrait, Color(0.9, 1.3, 1.5))
			enc.fx.bob(enc.ren_panel)


static func turn_ended(enc: Variant, intent: Dictionary, before: Dictionary) -> void:
	var st: EncounterState = enc.rules.state
	if bool(intent.get("skipped", false)):
		enc.fx.float_text(enc.opp_panel, "SKIPS A MOVE", COLOR_MUTED)
		return
	var amount := int(intent.amount)
	match intent.kind:
		&"attack":
			var blocked := mini(int(before.block), amount)
			var loss: int = int(before.composure) - st.ren_composure
			AudioManager.play_alert()
			if blocked > 0:
				enc.fx.float_text(enc.ren_panel, "BLOCKED %d" % blocked, COLOR_BLOCK, 1)
			if loss > 0:
				enc.fx.float_text(enc.ren_panel, "-%d COMPOSURE" % loss, COLOR_DAMAGE)
				enc.fx.flash(enc.ren_portrait, Color(1.8, 0.6, 0.5))
				enc.fx.shake(enc.ren_panel, 16.0)
				enc.fx.screen_flash(Color(0.9, 0.15, 0.1, 0.28))
			else:
				enc.fx.float_text(enc.ren_panel, "NO DAMAGE", COLOR_BLOCK)
				enc.fx.shake(enc.ren_panel, 6.0)
		&"guard":
			enc.fx.float_text(enc.opp_panel, "+%d GUARD" % amount, COLOR_MUTED)
			enc.fx.pop(enc.opp_panel)
		&"haggle_back":
			var lost_talk: int = int(before.talk) - st.opp_talk
			enc.fx.float_text(enc.opp_panel, "-%d TALK" % lost_talk, COLOR_DAMAGE)
			enc.fx.shake(enc.opp_panel, 6.0)
		_:
			enc.fx.float_text(enc.opp_panel, "WATCHING...", COLOR_MUTED)
