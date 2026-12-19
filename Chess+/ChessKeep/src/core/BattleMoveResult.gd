extends RefCounted
class_name BattleMoveResult

## Outcome of one attempted Phase 2 move.
## The live BattleEngine remains the owner of the position and chess-rule state.
var accepted: bool = false
var animated_moves: Array[Dictionary] = []
