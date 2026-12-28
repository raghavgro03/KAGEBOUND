extends RefCounted

const STORIES = [
	"Kuroha's feather carries a bell's echo. Seek Suzu in the west.",
	"Suzu rang the warning too late. Poison flows south into the bamboo.",
	"Ibara's roots hold a shard of winter. Take it northeast to Kagami.",
	"Kagami shows Hana hanging by a thread. Find the puppeteer to the east.",
	"Nuime cut the strings but the villagers still sleep. Follow their dreams southeast.",
	"Sakuya wakes the valley. A broken sun rises over the southern ruins.",
	"Rengan restores the sun disc. Carry it north to Shion.",
	"The seven seals open. Shion releases the sky and Hana sees dawn."
]
var data = {
	"version":2, "stage":0, "coins":12, "hp":75, "herbs":0, "ore":0,
	"tonic":0, "blade":false, "equipped":false, "checkpoint":8,
	"visited":[8], "taken":[], "medicine":0, "river":0, "hour":8.0
}

func claim(kind,id):
	var key = kind+str(id)
	if key in data.taken:
		return "Already collected."
	data.taken.append(key)
	if kind=="herb":
		data.herbs += 2
		return "Two moon herbs gathered."
	data.ore += 1
	data.coins += 6
	return "Found iron and six coins."

func act(kind,id=8,option=1):
	match kind:
		"boss":
			if id==8 or data.stage!=id:
				return "The seal is silent."
			data.stage += 1
			data.coins += 10
			return STORIES[id]
		"herb","chest":
			return claim(kind,id)
		"shrine":
			data.checkpoint = id
			if id not in data.visited:
				data.visited.append(id)
			data.hp = 100
			return "Checkpoint bound. Open M to travel."
		"merchant":
			if option==2 and data.herbs>0:
				data.herbs -= 1
				data.coins += 3
				return "Sold one herb."
			if option==1 and data.coins>=4:
				data.coins -= 4
				data.tonic += 1
				return "Bought Hana tonic."
		"smith":
			if not data.blade and data.ore>=2 and data.coins>=6:
				data.ore -= 2
				data.coins -= 6
				data.blade = true
				return "Stormfang forged. Press I to equip."
		"healer":
			if data.hp<100 and data.coins>=2:
				data.coins -= 2
				data.hp = 100
				return "Wounds tended."
		"craft":
			if data.herbs>=2:
				data.herbs -= 2
				data.tonic += 1
				return "Brewed Hana tonic."
		"drink":
			if data.tonic>0 and data.hp<100:
				data.hp = mini(100,data.hp+35)
				data.tonic -= 1
				return "Recovered health."
		"equip":
			if data.blade:
				data.equipped = not data.equipped
				return "Stormfang equipped." if data.equipped else "Stormfang stowed."
		"elder":
			if data.medicine==0:
				data.medicine = 1
				return "Bring two moon herbs from the eastern path for the fever."
			if data.medicine==1 and data.herbs>=2:
				data.herbs -= 2
				data.medicine = 2
				if option==1:
					data.coins += 15
					return "The sick recover. Genzo pays fifteen coins."
				data.tonic += 3
				return "Genzo shares three tonics with you."
			return "The fever has passed." if data.medicine==2 else "We still need two herbs."
		"scout":
			if data.river==0:
				data.river = 1
				return "Check the cave east of the forest crossroads. My iron was stolen."
			if data.river==1 and "chest0" in data.taken and data.ore>0:
				data.ore -= 1
				data.river = 2
				data.coins += 18
				return "Tomoe repairs the bridge fittings. Earned eighteen coins."
			return "The crossing is safe." if data.river==2 else "Search the forest cave and return with iron."
	return "Check supplies, equipment and health."

func save_new(folder="user://"):
	var path = folder.path_join("kage_world_%d_%d.json" % [int(Time.get_unix_time_from_system()*1000),Time.get_ticks_usec()])
	if FileAccess.file_exists(path):
		return ""
	var f = FileAccess.open(path,FileAccess.WRITE)
	if not f:
		return ""
	f.store_string(JSON.stringify(data))
	f.flush()
	return path if f.get_error()==OK else ""

func restore(path):
	var raw = FileAccess.get_file_as_string(path)
	var obj = JSON.parse_string(raw)
	if path.get_file()=="eclipse_progress.txt" and raw.strip_edges().is_valid_int():
		obj = {"version":1,"stage":raw.to_int()}
	if not obj is Dictionary or (obj.get("version",0)!=1 and obj.get("version",0)!=2):
		return false
	var next = get_script().new().data
	for k in next:
		if not obj.has(k):
			if obj.version==2 or k=="stage":
				return false
			continue
		var value = obj[k]
		match typeof(next[k]):
			TYPE_INT,TYPE_FLOAT:
				if typeof(value) not in [TYPE_FLOAT,TYPE_INT] or value<0 or value>100000000 or not is_finite(value):
					return false
				if k!="hour":
					if value!=floor(value):
						return false
					value = int(value)
			TYPE_ARRAY:
				if not value is Array:
					return false
				for i in value.size():
					if k=="visited":
						if typeof(value[i]) not in [TYPE_FLOAT,TYPE_INT] or value[i]!=floor(value[i]) or int(value[i]) not in range(9):
							return false
						value[i] = int(value[i])
					elif not value[i] is String:
						return false
			TYPE_BOOL:
				if not value is bool:
					return false
		next[k] = value
	if next.stage>8 or next.hp>100 or next.checkpoint not in next.visited or next.hour>=24 or next.river>2 or next.medicine>2:
		return false
	next.version = 2
	data = next
	return true
