extends RefCounted
class_name Constants

## Core board and army dimensions from the GDD.
const BOARD_SIZE: int = 8
const HALF_BOARD_SIZE: int = 4
const PAWNS_PER_SIDE: int = 8
const ACTIVE_PIECES_PER_SIDE: int = 8
const PIECES_PER_SIDE: int = 16

## Competitive setup limits. Players progress from 4 to 36 moves.
const MIN_MOVES_LIMIT: int = 4
const MAX_MOVES_LIMIT: int = 36

## Sandbox-only ceiling; competitive play must not exceed MAX_MOVES_LIMIT.
const SANDBOX_MAX_MOVES: int = 54

## Time allowed to resolve a mutual-check paradox.
const PARADOX_BLITZ_SECONDS: float = 15.0

## Golden Plateau thresholds and their exact mathematical composition.
## active_piece_moves = 8 * freedom_index; total_moves = base_pawn_moves + active_piece_moves.
const GOLDEN_PLATEAUS: Array[Dictionary] = [
	{
		"id": "OUTPOST",
		"name": "Застава",
		"name_en": "Outpost",
		"base_pawn_moves": 2,
		"freedom_index": 0.25,
		"active_piece_moves": 2,
		"total_moves": 4
	},
	{
		"id": "REDOUBT",
		"name": "Редут",
		"name_en": "Redoubt",
		"base_pawn_moves": 4,
		"freedom_index": 0.5,
		"active_piece_moves": 4,
		"total_moves": 8
	},
	{
		"id": "BASTION",
		"name": "Бастион",
		"name_en": "Bastion",
		"base_pawn_moves": 8,
		"freedom_index": 1.0,
		"active_piece_moves": 8,
		"total_moves": 16
	},
	{
		"id": "FORT",
		"name": "Форт",
		"name_en": "Fort",
		"base_pawn_moves": 8,
		"freedom_index": 2.0,
		"active_piece_moves": 16,
		"total_moves": 24
	},
	{
		"id": "FORTRESS",
		"name": "Крепость",
		"name_en": "Fortress",
		"base_pawn_moves": 12,
		"freedom_index": 2.0,
		"active_piece_moves": 16,
		"total_moves": 28
	},
	{
		"id": "CITADEL",
		"name": "Цитадель",
		"name_en": "Citadel",
		"base_pawn_moves": 12,
		"freedom_index": 3.0,
		"active_piece_moves": 24,
		"total_moves": 36
	}
]

## Ordered thresholds used to identify the named Golden Plateaus.
const GOLDEN_PLATEAU_MOVE_LIMITS: Array[int] = [4, 8, 16, 24, 28, 36]
