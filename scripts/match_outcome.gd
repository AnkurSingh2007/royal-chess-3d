extends RefCounted
## Stable result identifiers. The board replay and clocks, not persisted
## display strings, determine the outcome. winner: +1 Ivory, -1 Bronze,
## 0 no winner (draw or explicitly unknown historical outcome).
static func clock_outcome(position:RoyalPosition,clocks:Array,limit:int)->Dictionary:
	if limit<=0 or clocks.size()!=2:return {}
	var ivory_expired:bool=clocks[0]<=0;var bronze_expired:bool=clocks[1]<=0
	if not ivory_expired and not bronze_expired:return {}
	if ivory_expired and bronze_expired:return {"reason":"unknown_timeout","winner":0}
	var expired_side:=1 if ivory_expired else -1
	# Only the active player's clock can expire in a valid match.
	if expired_side!=position.side:return {"reason":"unknown_timeout","winner":0}
	if not position.could_mate(-expired_side):return {"reason":"time_draw","winner":0}
	return {"reason":"timeout","winner":-expired_side}
static func restore(position:RoyalPosition,clocks:Array,limit:int,saved:Dictionary,version:int)->Dictionary:
	var terminal:=position.terminal_outcome()
	if not terminal.is_empty():return terminal
	var expired:=clock_outcome(position,clocks,limit)
	if not expired.is_empty():return expired
	# A claimed draw is the only supported administrative outcome that is
	# not forced by the position or clock. Validate that it was claimable.
	var claimed:=false
	if version<3:
		claimed=saved.get("result")=="Draw · claimed"
	else:
		var record:Variant=saved.get("outcome")
		if record is Dictionary:
			var side:Variant=record.get("winner")
			claimed=record.get("reason")=="claimed_draw" and (side is int or side is float) and side==0
	if claimed and position.claimable():return {"reason":"claimed_draw","winner":0}
	return {}
static func label(outcome:Dictionary)->String:
	var side:int=int(outcome.get("winner",0))
	var name_:="Ivory" if side==1 else "Bronze"
	match str(outcome.get("reason","")):
		"checkmate":return name_+" wins by checkmate" if side in [-1,1] else "Match ended"
		"timeout":return name_+" wins on time" if side in [-1,1] else "Match ended on time · result unavailable"
		"time_draw":return "Draw · time (insufficient material)"
		"stalemate":return "Draw · stalemate"
		"insufficient_material":return "Draw · insufficient material"
		"seventy_five_moves":return "Draw · 75-move rule"
		"fivefold_repetition":return "Draw · fivefold repetition"
		"claimed_draw":return "Draw · claimed"
		"unknown_timeout":return "Match ended on time · result unavailable"
		_:return ""
