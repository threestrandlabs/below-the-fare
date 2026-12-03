class_name CardText
extends RefCounted
## Short in-hand effect text and lock reasons for encounter cards.


static func effect_short(rules: EncounterRules, card: CardData) -> String:
	var prev := rules.preview_card(card)
	var txt: String = prev.summary
	match card.effect_type:
		&"fight":
			txt = "Hits Guard" if prev.resolve_delta == 0 else "%d Resolve" % prev.resolve_delta
			if prev.block_delta > 0:
				txt += "\n+%d Block" % prev.block_delta
		&"talk":
			txt = "+%d Talk" % prev.talk_delta
			if prev.block_delta > 0:
				txt += "\n+%d Block" % prev.block_delta
		&"block":
			txt = "+%d Block" % prev.block_delta
		&"distract":
			txt = "Skip move"
			if prev.talk_delta > 0:
				txt += "\n+%d Talk" % prev.talk_delta
		&"sneak":
			txt = "Escape"
		&"focus":
			txt = "+%d AP" % card.effect_amount
	return txt


static func lock_reason(rules: EncounterRules, card: CardData) -> String:
	if rules.state.ap < card.ap_cost:
		return "Need %d AP" % card.ap_cost
	if card.effect_type == &"sneak" and not rules.state.opponent_distracted:
		return "Distract\nfirst"
	return "Locked"


## Short effect text for an enemy card, e.g. "-3 Composure".
static func enemy_effect(card: CardData) -> String:
	match card.effect_type:
		&"attack":
			return "-%d Composure" % card.effect_amount
		&"guard":
			return "+%d Guard" % card.effect_amount
		&"haggle_back":
			return "-%d Talk" % card.effect_amount
	return ""


## Effect text from the card's data alone (no encounter state), for reward picks.
static func data_effect(card: CardData) -> String:
	match card.effect_type:
		&"fight":
			var txt := "-%d Resolve" % card.effect_amount
			if card.secondary_amount > 0:
				txt += "\n+%d Block" % card.secondary_amount
			return txt
		&"talk":
			var txt := "+%d Talk" % card.effect_amount
			if card.secondary_amount > 0:
				txt += "\n+%d Block" % card.secondary_amount
			return txt
		&"block":
			return "+%d Block" % card.effect_amount
		&"distract":
			return "Skip move" if card.secondary_amount <= 0 else "Skip move\n+%d Talk" % (
				card.secondary_amount
			)
		&"sneak":
			return "Escape"
		&"focus":
			return "+%d AP" % card.effect_amount
	return ""
