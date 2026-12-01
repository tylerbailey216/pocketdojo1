extends RefCounted
## Checkpoints contain completed encounters, never a partially resolved fight.
const REWARD = 40
const LINKS = {"entry":["junction"], "junction":["entry","service","loading"], "service":["junction","boss"], "loading":["junction","boss"], "boss":["junction"]}
var room := "entry"
var health := 100
var cleared: Array = []
var route := ""
var pickup := false
var complete := false
var paid := false

func restore(data: Dictionary) -> void:
	room = str(data.get("room","entry"))
	if not LINKS.has(room): room="entry"
	health=clampi(int(data.get("health",100)),1,100)
	cleared=[]
	for value in data.get("cleared",[]):
		if value in ["entry","loading","boss"] and not value in cleared: cleared.append(value)
	route=str(data.get("route",""))
	pickup=bool(data.get("pickup",false))
	complete=bool(data.get("complete",false)) and "boss" in cleared
	paid=bool(data.get("paid",false)) and complete

func snapshot() -> Dictionary:
	return {"room":room,"health":health,"cleared":cleared.duplicate(),"route":route,"pickup":pickup,"complete":complete,"paid":paid}

func enemy() -> String:
	if room in cleared: return ""
	return {"entry":"Office","loading":"Pink","boss":"Panther"}.get(room,"")

func travel(destination: String) -> bool:
	if not enemy().is_empty() or not destination in LINKS[room] or complete: return false
	if room=="junction" and destination in ["service","loading"]: route=destination
	room=destination
	return true

func recover() -> bool:
	if room!="loading" or not enemy().is_empty() or pickup: return false
	pickup=true
	health=mini(100,health+35)
	return true

func win(remaining_health: int) -> void:
	health=clampi(remaining_health,1,100)
	if not room in cleared: cleared.append(room)
	if room=="boss": complete=true

func claim() -> int:
	if not complete or paid: return 0
	paid=true
	return REWARD
