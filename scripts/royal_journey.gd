extends RefCounted
class_name RoyalJourney
## Deterministic offline practice progression. Unique validated puzzle IDs are
## the ledger, not a mutable total. No historic dates or hint bonuses invented.
const XP_PER_PUZZLE:=25
const RANKS:=[{"id":"page","name":"Court Page","solves":0,"color":"#b7cbb4","crest":"pawn"},
	{"id":"scout","name":"Royal Scout","solves":1,"color":"#d8c38c","crest":"knight"},
	{"id":"guard","name":"Palace Guard","solves":5,"color":"#a8d2c5","crest":"rook"},
	{"id":"knight","name":"Court Knight","solves":12,"color":"#e2c17b","crest":"knight"},
	{"id":"strategist","name":"Royal Strategist","solves":25,"color":"#d9a665","crest":"bishop"},
	{"id":"master","name":"Court Master","solves":50,"color":"#e5cd93","crest":"queen"},
	{"id":"champion","name":"Royal Champion","solves":100,"color":"#f2d37e","crest":"rook"},
	{"id":"grandmaster","name":"Crown Strategist","solves":200,"color":"#ffe8a4","crest":"queen"},
	{"id":"legend","name":"Legend of the Court","solves":400,"color":"#fff1bb","crest":"king"},
	{"id":"sovereign","name":"Royal Sovereign","solves":600,"color":"#fff2a0","crest":"king"}]
const THEMES:={"mateIn1":"Mate in 1","mateIn2":"Mate in 2","fork":"Fork","pin":"Pin","skewer":"Skewer"}
const MILESTONES:=[{"name":"First step","solves":1},{"name":"Practice five","solves":5},{"name":"Twelve tactics","solves":12},{"name":"Court tactician","solves":25},{"name":"Fifty solved","solves":50},{"name":"Century of tactics","solves":100},{"name":"Crown challenge","solves":200},{"name":"Legendary practice","solves":400},{"name":"Complete collection","solves":600}]

static func valid_catalog(pack:Array)->Dictionary:
	var valid:Dictionary={}
	for row in pack:
		if not row is Dictionary:continue
		var id:Variant=row.get("id")
		var theme:Variant=row.get("theme")
		if id is String and not id.is_empty() and id.length()<=64 and theme in THEMES and not valid.has(id):
			valid[id]=theme
	return valid

static func summary(pack:Array,solved:Dictionary)->Dictionary:
	var catalog:=valid_catalog(pack)
	var unique:int=0
	var theme_counts:Dictionary={}
	var theme_totals:Dictionary={}
	for theme in THEMES:theme_counts[theme]=0;theme_totals[theme]=0
	for id in catalog:
		var theme:Variant=catalog[id]
		theme_totals[theme]+=1
		# Older valid solves count once. Arbitrary values and IDs do not.
		if solved.get(id,false) is bool and solved.get(id,false)==true:
			unique+=1;theme_counts[theme]+=1
	var rank_index:=0
	var unlocked:Array=[]
	for i in range(RANKS.size()):
		if unique>=int(RANKS[i].solves):
			rank_index=i;unlocked.append(RANKS[i].duplicate())
	var rank:Dictionary=RANKS[rank_index].duplicate()
	var next:Dictionary=RANKS[rank_index+1].duplicate() if rank_index+1<RANKS.size() else {}
	var badges:Array=[]
	for entry in MILESTONES:
		badges.append({"name":entry.name,"label":"%d / %d puzzles"%[mini(unique,int(entry.solves)),entry.solves],"earned":unique>=int(entry.solves)})
	var distinct:=0
	for theme in THEMES:
		if theme_counts[theme]>0:distinct+=1
		badges.append({"name":THEMES[theme]+" specialist","label":"%d / %d solved"%[theme_counts[theme],theme_totals[theme]],"earned":theme_totals[theme]>0 and theme_counts[theme]==theme_totals[theme]})
	badges.push_front({"name":"Versatile tactician","label":"%d / 5 themes"%distinct,"earned":distinct==5})
	return {"solved":unique,"total":catalog.size(),"xp":unique*XP_PER_PUZZLE,"rank":rank,"next":next,"unlocked":unlocked,"badges":badges,"theme_counts":theme_counts,"theme_totals":theme_totals}

static func selected_crest(data:Dictionary,requested:String)->Dictionary:
	for rank:Dictionary in data.get("unlocked",[]):
		if rank.id==requested:return rank
	# Default follows the highest earned rank; invalid stored choices cannot
	# grant an unearned title.
	return data.get("rank",RANKS[0]).duplicate()

static func next_unsolved(pack:Array,solved:Dictionary)->int:
	var catalog:=valid_catalog(pack)
	for i in range(pack.size()):
		var row:Variant=pack[i]
		if row is Dictionary and catalog.has(row.get("id")):
			var flag:Variant=solved.get(row.get("id"),false)
			if not (flag is bool and flag):return i
	return 0
