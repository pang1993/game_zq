extends RefCounted

const M=preload("res://skirmish/maneuvers.gd")
const BANDS=[
	[M.HEIGHT,M.PLAIN,M.WOOD],
	[M.HEIGHT,M.NARROW,M.NARROW],
	[M.FORD,M.FORD,M.WOOD]
]
const CITY=0
const PASS=1
const PORT=2
# Name, type, geographic anchor, label offset at overview, interpretation.
# Anchor on the river is distinct from the model centre on the bank.
const SITES=[
	["夔门",PASS,Vector2(109.59,31.04),Vector2(-25,-80),"瞿塘峡西口","两岸山崖在这里收紧，白帝城就在北岸。"],
	["巫山港",PORT,Vector2(109.88,31.07),Vector2(-8,67),"巫峡西段","沿江设一处泊地，往东便是巫峡。"],
	["巴东港",PORT,Vector2(110.33,31.04),Vector2(-15,-80),"巴东江岸","两峡之间的中途泊地，船队在此补给。"],
	["秭归",CITY,Vector2(110.69,31.0),Vector2(-28,82),"西陵峡上游","城依山临江，沿水路向东可到西陵峡。"],
	["南津关",PASS,Vector2(111.23,30.74),Vector2(-74,-75),"西陵峡东口","长江从这里出峡，向东逐渐进入平原。"],
	["夷陵",CITY,Vector2(111.29,30.70),Vector2(-41,78),"峡口江城","水陆在这里相接，北通当阳，东连江陵。"],
	["枝江港",PORT,Vector2(111.77,30.42),Vector2(-24,76),"荆江上游","在江湾设港，衔接夷陵和江陵两座城。"],
	["江陵",CITY,Vector2(112.195,30.35),Vector2(38,-83),"江汉平原","城南临江，城北沿平原陆路可通当阳。"],
	["当阳",CITY,Vector2(111.79,30.82),Vector2(28,-84),"荆西陆路","位于长江以北，经陆路连接夷陵和江陵。"],
	["荆门",PASS,Vector2(112.19,31.04),Vector2(-68,33),"荆襄驿道","据险守住通往当阳和江陵的两条陆路。"],
	["钟祥渡",PORT,Vector2(112.58,31.17),Vector2(72,-33),"汉水中游","控制东岸渡口，联络绿林和沙洋。"],
	["宜城",CITY,Vector2(112.27,31.72),Vector2(80,26),"汉水西岸","北援襄阳，南下可走水陆两路。"],
	["襄阳",CITY,Vector2(112.13,32.04),Vector2(-80,17),"汉水南岸","西接荆山，北隔汉水与樊城相望。"],
	["樊城",CITY,Vector2(112.16,32.07),Vector2(88,0),"汉水北岸","控制渡河要道，连通新野与武当。"],
	["新野",CITY,Vector2(112.36,32.52),Vector2(72,12),"南阳盆地南部","北护宛城，南扼樊城粮道。"],
	["宛城",CITY,Vector2(112.54,32.99),Vector2(-66,16),"南阳盆地","北线人口与兵粮中心。"],
	["武当港",PORT,Vector2(111.59,32.47),Vector2(-80,-25),"汉水上游","由上庸出山，乘船东进樊城。"],
	["上庸",CITY,Vector2(110.23,32.22),Vector2(-56,-42),"秦巴山地","西路山城，为荆山和武当提供后援。"],
	["荆山寨",PASS,Vector2(111.18,31.62),Vector2(-67,-32),"荆山西麓","峡江至襄阳的山道要塞。"],
	["绿林寨",PASS,Vector2(113.12,31.56),Vector2(54,-35),"大洪山","据山设寨，沟通南阳与钟祥。"],
	["沙洋港",PORT,Vector2(112.60,30.70),Vector2(70,17),"汉水下游","连接江陵陆路与汉水航线。"],
	["湖阳",CITY,Vector2(112.96,32.48),Vector2(50,36),"南阳东道","东路村镇，为绿林山道储粮。"]
]
const CLASSIC="jingzhou"
const NORTH="jingxiang"
const TITLES={CLASSIC:"荆州风云",NORTH:"荆襄争夺"}
# Stable site indices are shared. Each scenario owns its active prefix, links,
# placements and targets. Water legs are recorded in downstream order.
const BASE={
	"owners":[0,0,0,0,1,1,1,2,2],
	"men":[80,90,130,420,140,430,160,490,230],
	"people":[500,1300,1500,5400,700,6200,2000,7200,4800],
	"grain":[48,82,90,160,64,165,95,175,140],
	"money":[30,55,50,150,40,145,70,150,100],
	"station":[3,3,2,1,5,5,4,6,7,7,8,8],
	"talent":[3,3,5,5,7,7,8,8],
	"home":[3,5,7],"first":[4,8,6],"priority":[[4,5,8],[6,8,7],[8,6,5]],
	"land":[[8,5],[8,6],[8,7]],"water":[[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,7]]
}
const CAPITAL={"tax":10,"recruits":10}
const STOCKADE={"wall":12}
const FRONT={
	"bonuses":{12:CAPITAL,15:CAPITAL,18:STOCKADE,19:STOCKADE,21:{"food":18}},
	"owners":[0,0,0,0,1,1,1,1,1,1,2,0,0,2,2,2,2,0,0,2,1,2],
	"men":[70,80,120,320,140,320,145,390,190,130,120,180,410,320,230,420,100,160,110,110,140,90],
	"people":[500,1300,1500,5400,700,6200,2000,7200,4800,1100,1500,4300,8200,5200,5100,8700,1600,3700,850,900,2100,2400],
	"grain":[48,82,90,160,64,165,95,210,130,85,94,133,230,160,145,235,84,135,100,85,110,123],
	"money":[30,55,50,150,40,145,70,165,100,55,65,118,190,142,137,200,64,95,48,48,76,100],
	"station":[12,3,17,11,7,5,9,20,13,15,14,10],
	"talent":[3,12,5,7,11,15,8,14],
	"home":[12,7,15],"first":[13,10,13],
	"priority":[[13,9,16],[10,11,3],[12,20,17]],
	"land":[[8,9],[7,9],[7,20],[9,20],[9,11],[13,14],[14,15],[14,21],[15,21],[16,17],[17,18],[18,12],[18,2],[18,8],[19,10],[19,21]],
	"water":[[16,13],[12,11],[11,10],[10,20]],"ferry":[[13,12]]
}
const SETBACK=[5.75,3.2,3.2,8.97,7.3,8.96,3.2,8.26,0.,0.,1.94,8.,9.,8.4,0.,0.,1.94,0.,0.,0.,1.94,0.]
const SOUTH_BANK=[0,2,4,11,12,16,20]
const ROLES={9:"关隘",10:"渡口",12:"大城",15:"大城",18:"军寨",19:"军寨",21:"村镇"}

static func profile(id):
	assert(id in TITLES)
	var config=(FRONT if id==NORTH else BASE).duplicate(true)
	if id==NORTH:
		config.land=BASE.land+config.land
		config.water=BASE.water+config.water
	else:
		config.ferry=[]
		config.bonuses={}
	config.field=[M.HEIGHT,M.PLAIN,M.PLAIN]
	config.id=id
	config.sites=SITES.slice(0,config.owners.size())
	config.terrain=config.sites.map(func(site):return BANDS[site[1]])
	# Dangyang uses the siege approach on both maps.
	config.terrain[8]=[M.WOOD,M.NARROW,M.HEIGHT]
	return config
