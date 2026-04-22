extends RefCounted
class_name SolitaireRules


static func can_place_on_tableau(moving_card: Card, target_card: Card) -> bool:
	if target_card == null:
		return moving_card.rank == 13

	if moving_card.is_red() == target_card.is_red():
		return false

	return moving_card.rank == target_card.rank - 1


static func can_place_on_foundation(moving_card: Card, target_card: Card) -> bool:
	if target_card == null:
		return moving_card.rank == 1

	if moving_card.suit != target_card.suit:
		return false

	return moving_card.rank == target_card.rank + 1


static func is_valid_tableau_sequence(cards: Array[Card]) -> bool:
	if cards.is_empty():
		return false

	for card in cards:
		if not card.is_face_up:
			return false

	for i in range(cards.size() - 1):
		if not can_stack_in_sequence(cards[i], cards[i + 1]):
			return false

	return true


static func can_stack_in_sequence(top_card: Card, next_card: Card) -> bool:
	if top_card.is_red() == next_card.is_red():
		return false

	return top_card.rank == next_card.rank + 1


static func find_foundation_target(card: Card, foundation_piles: Array[Pile]) -> Pile:
	for pile in foundation_piles:
		if can_place_on_foundation(card, pile.get_top_card()):
			return pile

	return null
