extends RefCounted
class_name Constants

## Default dimensions for a standard Chess Keep match.
## BoardModel accepts custom W x H dimensions through MatchConfig.
const DEFAULT_BOARD_WIDTH: int = 8
const DEFAULT_BOARD_HEIGHT: int = 8

## Setup-zone tags are attached to BoardCell instances.
const WHITE_SETUP_ZONE: String = "WHITE_SETUP_ZONE"
const BLACK_SETUP_ZONE: String = "BLACK_SETUP_ZONE"

## Move-pool limits.
const MIN_HANDICAP_MOVES: int = 4
const MAX_COMPETITIVE_MOVES: int = 36
const MAX_SANDBOX_MOVES: int = 54

## Match timers.
const PARADOX_BLITZ_SECONDS: float = 15.0
const SYNC_BASE_TIMER_SECONDS: float = 15.0
const SYNC_BONUS_PER_8_MOVES: float = 10.0

## Canonical named thresholds; progression can also use every integer 4..36.
const GOLDEN_PLATEAUS: Dictionary = {
	4: "Застава",
	8: "Редут",
	16: "Бастион",
	24: "Форт",
	28: "Крепость",
	36: "Цитадель"
}
