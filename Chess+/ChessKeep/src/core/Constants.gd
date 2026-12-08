extends RefCounted
class_name Constants

## Default dimensions; BoardModel can construct other W x H boards.
const DEFAULT_BOARD_WIDTH: int = 8
const DEFAULT_BOARD_HEIGHT: int = 8
const BOARD_SIZE: int = 8
const HALF_BOARD_ROWS: int = 4

## Default 8x8 row ranges retained for compatibility.
## Runtime movement limits are resolved through BoardModel zone tags.
const WHITE_ALLOWED_ROWS: Array[int] = [0, 1, 2, 3]
const BLACK_ALLOWED_ROWS: Array[int] = [4, 5, 6, 7]
const WHITE_SETUP_ZONE: String = "WHITE_SETUP_ZONE"
const BLACK_SETUP_ZONE: String = "BLACK_SETUP_ZONE"

const MIN_HANDICAP_MOVES: int = 4
const MAX_COMPETITIVE_MOVES: int = 36
const MAX_SANDBOX_MOVES: int = 54

## Compatibility aliases for existing gameplay code.
const MIN_MOVES_LIMIT: int = MIN_HANDICAP_MOVES
const MAX_MOVES_LIMIT: int = MAX_COMPETITIVE_MOVES
const SANDBOX_MAX_MOVES: int = MAX_SANDBOX_MOVES

const PARADOX_BLITZ_SECONDS: float = 15.0
const SYNC_BASE_TIMER_SECONDS: float = 15.0
const SYNC_BONUS_PER_8_MOVES: float = 10.0

## Canonical lookup used by UI and progression code.
const GOLDEN_PLATEAUS: Dictionary = {
	4: "Застава",
	8: "Редут",
	16: "Бастион",
	24: "Форт",
	28: "Крепость",
	36: "Цитадель"
}

## Source math from GDD / GAME_BALANCE. Keep the table in sync with the
## canonical move thresholds above; runtime validation must not alter it.
const GOLDEN_PLATEAU_DETAILS: Array[Dictionary] = [
	{
		"moves": 4,
		"name": "Застава",
		"base_pawn_moves": 2,
		"freedom_index": 0.25,
		"active_piece_moves": 2
	},
	{
		"moves": 8,
		"name": "Редут",
		"base_pawn_moves": 4,
		"freedom_index": 0.5,
		"active_piece_moves": 4
	},
	{
		"moves": 16,
		"name": "Бастион",
		"base_pawn_moves": 8,
		"freedom_index": 1.0,
		"active_piece_moves": 8
	},
	{
		"moves": 24,
		"name": "Форт",
		"base_pawn_moves": 8,
		"freedom_index": 2.0,
		"active_piece_moves": 16
	},
	{
		"moves": 28,
		"name": "Крепость",
		"base_pawn_moves": 12,
		"freedom_index": 2.0,
		"active_piece_moves": 16
	},
	{
		"moves": 36,
		"name": "Цитадель",
		"base_pawn_moves": 12,
		"freedom_index": 3.0,
		"active_piece_moves": 24
	}
]
