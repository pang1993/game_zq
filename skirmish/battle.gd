extends RefCounted

# Formation coordinates are the front rank's midpoint on the XZ plane.
const Field=preload("res://skirmish/field_orders.gd")
var field=Field.new()
const Pass=preload("res://skirmish/pass.gd")
var gate
const Maneuvers=preload("res://skirmish/maneuvers.gd")
var tactics
const Siege=preload("res://skirmish/siege.gd")
var siege
const STEP=0.05
const LIMIT=75.0
const CHARGE=0
const BRACE=1
const VOLLEY=2
const ORDERS=["突击","坚守","齐射"]
const WINGS=["北翼","中军","南翼"]
var clash
var player
var ranks=[]
var shots=[]
var clock=0.0
var carry=0.0
var drum_until=0.0
var drum_ready=0.0
var result={}
var ai_turn=0
var waves=[]
var joined=0
var reserve_lane=-1
var officer_ready={}

# One formation of each type. Orders change equipment, not training.
const ARCHER=0
const GUARD=1
const HORSE=2
const TROOPS=["弓手","枪盾","轻骑","刀盾"]
const GUAN=0
const ZHANG=2
const ZHAO=3
const ZHOU=4
const CHENG=6
const RALLY=-2
# The data after the cooldown is morale, attack multiplier, damage taken,
# duration and whether nearby friendly wings receive the morale boost.
const SKILLS={
	1:["仁德聚众","全军士气 +16，本阵减伤两成",20.,16,1.,.80,4.,true],
	5:["苦战","士气 +12，短时强攻，伤害 +48%",18.,12,1.48,1.,4.,false],
	7:["横江","稳住侧翼，士气 +18，减伤三成",18.,18,1.,.70,4.,false],
	8:["坚城","本阵减伤四成，士气 +20",21.,20,1.,.60,4.5,false],
	9:["号令三军","全军士气 +12，本阵伤害 +30%",20.,12,1.30,1.,4.,true],
	10:["拔矢奋战","本阵士气 +18，伤害 +35%",19.,18,1.35,1.,4.,false],
	11:["恶来护阵","士气 +10，短时减伤五成",20.,10,1.,.50,3.5,false],
	12:["安军","全军士气 +20",21.,20,1.,1.,3.,true],
	13:["镇江","士气 +18，减伤 35%",19.,18,1.,.65,4.,false],
	14:["连营","全军士气 +10，本阵攻守兼备",19.,10,1.2,.82,5.,true],
	15:["突营","本阵伤害 +60%，持续三秒",17.,0,1.6,1.,3.,false],
	16:["济军","全军士气 +14，本阵减伤 15%",18.,14,1.,.85,5.,true],
	17:["长驱","士气 +15，持续五秒强攻",19.,15,1.3,1.,5.,false],
	18:["奇策","全军士气 +8，本阵伤害 +40%",20.,8,1.4,1.,4.,true],
	19:["破围","本阵士气 +25，伤害 +25%",19.,25,1.25,1.,4.,false],
	20:["八阵奇谋","全军士气 +17，本阵攻 +25% 减伤 0% · 4.7 秒",20.0,17,1.25,1,4.7,true],
	21:["百步穿杨","士气 +13，本阵攻 +53% 减伤 0% · 4.7 秒",18.0,13,1.53,1,4.7,false],
	22:["西凉铁骑","士气 +12，本阵攻 +35% 减伤 13% · 4.6 秒",18.0,12,1.35,0.87,4.6,false],
	23:["识阵","全军士气 +17，本阵攻 +23% 减伤 0% · 4.5 秒",19.0,17,1.23,1,4.5,true],
	24:["险计","全军士气 +17，本阵攻 +23% 减伤 0% · 4.4 秒",16.0,17,1.23,1,4.4,true],
	25:["潜骑","士气 +13，本阵攻 +35% 减伤 13% · 4.6 秒",18.0,13,1.35,0.87,4.6,false],
	26:["机巧连弩","士气 +17，本阵攻 +0% 减伤 41% · 4.6 秒",21.0,17,1,0.59,4.6,false],
	27:["护旗","士气 +13，本阵攻 +0% 减伤 41% · 4.6 秒",17.0,13,1,0.59,4.6,false],
	28:["久战","士气 +14，本阵攻 +0% 减伤 42% · 4.7 秒",21.0,14,1,0.58,4.7,false],
	29:["据险","全军士气 +16，本阵攻 +21% 减伤 0% · 4.2 秒",20.0,16,1.21,1,4.2,true],
	30:["从容说军","全军士气 +16，本阵攻 +21% 减伤 0% · 4.1 秒",20.0,16,1.21,1,4.1,true],
	31:["怀柔","全军士气 +16，本阵攻 +22% 减伤 0% · 4.2 秒",17.0,16,1.22,1,4.2,true],
	32:["江东先锋","士气 +15，本阵攻 +53% 减伤 0% · 4.6 秒",16.0,15,1.53,1,4.6,false],
	33:["联营济师","全军士气 +17，本阵攻 +24% 减伤 0% · 4.6 秒",19.0,17,1.24,1,4.6,true],
	34:["白衣潜渡","士气 +16，本阵攻 +0% 减伤 46% · 4.8 秒",17.0,16,1,0.54,4.8,false],
	35:["双戟疾驰","士气 +13，本阵攻 +35% 减伤 13% · 4.7 秒",19.0,13,1.35,0.87,4.7,false],
	36:["陷锋","士气 +13，本阵攻 +50% 减伤 0% · 4.6 秒",21.0,13,1.5,1,4.6,false],
	37:["舍身护卫","士气 +12，本阵攻 +0% 减伤 45% · 4.8 秒",20.0,12,1,0.55,4.8,false],
	38:["定策安军","全军士气 +17，本阵攻 +24% 减伤 0% · 4.3 秒",21.0,17,1.24,1,4.3,true],
	39:["江上劲弩","士气 +14，本阵攻 +47% 减伤 0% · 4.6 秒",18.0,14,1.47,1,4.6,false],
	40:["疑城","士气 +14，本阵攻 +0% 减伤 45% · 4.8 秒",20.0,14,1,0.55,4.8,false],
	41:["雪中短兵","士气 +13，本阵攻 +49% 减伤 0% · 4.7 秒",18.0,13,1.49,1,4.7,false],
	42:["逍遥津威震","士气 +15，本阵攻 +35% 减伤 13% · 4.8 秒",19.0,15,1.35,0.87,4.8,false],
	43:["虎卫","士气 +11，本阵攻 +0% 减伤 43% · 4.7 秒",19.0,11,1,0.57,4.7,false],
	44:["料敌","全军士气 +17，本阵攻 +23% 减伤 0% · 4.4 秒",20.0,17,1.23,1,4.4,true],
	45:["王佐","全军士气 +17，本阵攻 +25% 减伤 0% · 4.4 秒",17.0,17,1.25,1,4.4,true],
	46:["深垒","士气 +17，本阵攻 +0% 减伤 47% · 4.9 秒",19.0,17,1,0.53,4.9,false],
	47:["疾行破军","士气 +14，本阵攻 +35% 减伤 13% · 4.6 秒",16.0,14,1.35,0.87,4.6,false],
	48:["巧变","士气 +14，本阵攻 +35% 减伤 13% · 4.8 秒",21.0,14,1.35,0.87,4.8,false],
	49:["严整","士气 +14，本阵攻 +0% 减伤 45% · 4.8 秒",21.0,14,1,0.55,4.8,false],
	50:["突围救主","士气 +13，本阵攻 +48% 减伤 0% · 4.6 秒",19.0,13,1.48,1,4.6,false],
	51:["白马决死","士气 +13，本阵攻 +52% 减伤 0% · 4.7 秒",20.0,13,1.52,1,4.7,false],
	52:["反间奇策","全军士气 +17，本阵攻 +24% 减伤 0% · 4.6 秒",20.0,17,1.24,1,4.6,true],
	53:["飞将无前","士气 +10，本阵攻 +35% 减伤 13% · 4.5 秒",19.0,10,1.35,0.87,4.5,false],
	54:["孤城奇谋","全军士气 +16，本阵攻 +22% 减伤 0% · 4.6 秒",18.0,16,1.22,1,4.6,true],
	55:["关前搦战","士气 +11，本阵攻 +52% 减伤 0% · 4.5 秒",21.0,11,1.52,1,4.5,false],
	56:["伏弩","士气 +14，本阵攻 +0% 减伤 46% · 4.8 秒",16.0,14,1,0.54,4.8,false],
	57:["老将持城","士气 +14，本阵攻 +0% 减伤 45% · 4.8 秒",21.0,14,1,0.55,4.8,false],
	58:["荆襄士望","全军士气 +16，本阵攻 +22% 减伤 0% · 4.5 秒",16.0,16,1.22,1,4.5,true],
	59:["横锁江流","士气 +13，本阵攻 +0% 减伤 41% · 4.6 秒",17.0,13,1,0.59,4.6,false],
	60:["江东承业","全军士气 +17，本阵减伤 43% · 4 秒",21.0,17,1.0,0.57,4.0,true],
	61:["河北雄威","本阵士气 +16，本阵减伤 40% · 4 秒",18.0,16,1.0,0.6,4.0,false],
	62:["麒麟突进","本阵士气 +16，本阵攻击 + 46% · 4 秒",18.0,16,1.46,1.0,4.0,false],
	63:["列营不乱","本阵士气 +15，本阵减伤 46% · 4 秒",18.0,15,1.0,0.54,4.0,false],
	64:["通好","全军士气 +17，本阵减伤 37% · 4 秒",21.0,17,1.0,0.63,4.0,true],
	65:["永安固守","本阵士气 +16，本阵减伤 43% · 4 秒",18.0,16,1.0,0.57,4.0,false],
	66:["水陆筹谋","全军士气 +17，本阵减伤 42% · 4 秒",21.0,17,1.0,0.58,4.0,true],
	67:["伏关","本阵士气 +15，本阵减伤 43% · 4 秒",18.0,15,1.0,0.57,4.0,false],
	68:["督部","本阵士气 +15，本阵减伤 42% · 4 秒",18.0,15,1.0,0.58,4.0,false],
	69:["龙骧","本阵士气 +15，本阵攻击 + 44% · 4 秒",18.0,15,1.44,1.0,4.0,false],
	70:["燕锋","本阵士气 +14，本阵攻击 + 45% · 4 秒",18.0,14,1.45,1.0,4.0,false],
	71:["持节","全军士气 +17，本阵减伤 37% · 4 秒",21.0,17,1.0,0.63,4.0,true],
	72:["正谏","全军士气 +17，本阵减伤 39% · 4 秒",21.0,17,1.0,0.61,4.0,true],
	73:["平南","本阵士气 +16，本阵减伤 41% · 4 秒",18.0,16,1.0,0.59,4.0,false],
	74:["抚夷","本阵士气 +16，本阵减伤 39% · 4 秒",18.0,16,1.0,0.61,4.0,false],
	75:["白毦","本阵士气 +15，本阵减伤 45% · 4 秒",18.0,15,1.0,0.55,4.0,false],
	76:["益州安民","本阵士气 +16，本阵减伤 34% · 4 秒",18.0,16,1.0,0.66,4.0,false],
	77:["奇行","本阵士气 +16，本阵攻击 + 39% · 4 秒",18.0,16,1.39,1.0,4.0,false],
	78:["五斗","本阵士气 +16，本阵减伤 36% · 4 秒",18.0,16,1.0,0.64,4.0,false],
	79:["江东猛虎","本阵士气 +16，本阵攻击 + 46% · 4 秒",18.0,16,1.46,1.0,4.0,false],
	80:["枭姬","本阵士气 +15，本阵攻击 + 43% · 4 秒",18.0,15,1.43,1.0,4.0,false],
	81:["西陵拒守","全军士气 +17，本阵减伤 47% · 4 秒",21.0,17,1.0,0.53,4.0,true],
	82:["和议","全军士气 +17，本阵减伤 38% · 4 秒",21.0,17,1.0,0.62,4.0,true],
	83:["断津","本阵士气 +15，本阵减伤 44% · 4 秒",18.0,15,1.0,0.56,4.0,false],
	84:["濡须防线","本阵士气 +15，本阵攻击 + 43% · 4 秒",18.0,15,1.43,1.0,4.0,false],
	85:["越岭","本阵士气 +15，本阵攻击 + 42% · 4 秒",18.0,15,1.42,1.0,4.0,false],
	86:["截流","本阵士气 +13，本阵攻击 + 40% · 4 秒",18.0,13,1.4,1.0,4.0,false],
	87:["安众","本阵士气 +16，本阵减伤 41% · 4 秒",18.0,16,1.0,0.59,4.0,false],
	88:["吴郡清议","全军士气 +17，本阵减伤 37% · 4 秒",21.0,17,1.0,0.63,4.0,true],
	89:["经略江表","全军士气 +17，本阵减伤 36% · 4 秒",21.0,17,1.0,0.64,4.0,true],
	90:["镇南","全军士气 +17，本阵减伤 42% · 4 秒",21.0,17,1.0,0.58,4.0,true],
	91:["占断","全军士气 +17，本阵减伤 33% · 4 秒",21.0,17,1.0,0.67,4.0,true],
	92:["监军","本阵士气 +16，本阵减伤 40% · 4 秒",18.0,16,1.0,0.6,4.0,false],
	93:["轻舟先登","本阵士气 +13，本阵攻击 + 41% · 4 秒",18.0,13,1.41,1.0,4.0,false],
	94:["破索","本阵士气 +14，本阵攻击 + 41% · 4 秒",18.0,14,1.41,1.0,4.0,false],
	95:["受禅","全军士气 +17，本阵减伤 39% · 4 秒",21.0,17,1.0,0.61,4.0,true],
	96:["黄须铁骑","本阵士气 +13，本阵攻击 + 45% · 4 秒",18.0,13,1.45,1.0,4.0,false],
	97:["陈仓防线","本阵士气 +16，本阵减伤 43% · 4 秒",18.0,16,1.0,0.57,4.0,false],
	98:["千里驹","本阵士气 +16，本阵攻击 + 40% · 4 秒",18.0,16,1.4,1.0,4.0,false],
	99:["断后","本阵士气 +14，本阵攻击 + 42% · 4 秒",18.0,14,1.42,1.0,4.0,false],
	100:["奋勇先登","本阵士气 +14，本阵攻击 + 43% · 4 秒",18.0,14,1.43,1.0,4.0,false],
	101:["明达","本阵士气 +16，本阵减伤 43% · 4 秒",18.0,16,1.0,0.57,4.0,false],
	102:["铁壁拒敌","全军士气 +17，本阵减伤 45% · 4 秒",21.0,17,1.0,0.55,4.0,true],
	103:["镇边","本阵士气 +16，本阵减伤 42% · 4 秒",18.0,16,1.0,0.58,4.0,false],
	104:["十二奇策","全军士气 +17，本阵减伤 37% · 4 秒",21.0,17,1.0,0.63,4.0,true],
	105:["品评","全军士气 +17，本阵减伤 34% · 4 秒",21.0,17,1.0,0.66,4.0,true],
	106:["十面伏兵","全军士气 +17，本阵减伤 41% · 4 秒",21.0,17,1.0,0.59,4.0,true],
	107:["督关中","全军士气 +17，本阵减伤 36% · 4 秒",21.0,17,1.0,0.64,4.0,true],
	108:["偷渡阴平","全军士气 +17，本阵减伤 46% · 4 秒",21.0,17,1.0,0.54,4.0,true],
	109:["伐谋","全军士气 +17，本阵减伤 40% · 4 秒",21.0,17,1.0,0.6,4.0,true],
	110:["七步","本阵士气 +16，本阵减伤 32% · 4 秒",18.0,16,1.0,0.68,4.0,false],
	111:["奇袭乌巢","本阵士气 +16，本阵减伤 34% · 4 秒",18.0,16,1.0,0.66,4.0,false],
	112:["直谏","全军士气 +17，本阵减伤 39% · 4 秒",21.0,17,1.0,0.61,4.0,true],
	113:["持久之计","全军士气 +17，本阵减伤 44% · 4 秒",21.0,17,1.0,0.56,4.0,true],
	114:["河北先锋","本阵士气 +13，本阵攻击 + 47% · 4 秒",18.0,13,1.47,1.0,4.0,false],
	115:["追风","本阵士气 +13，本阵攻击 + 46% · 4 秒",18.0,13,1.46,1.0,4.0,false],
	116:["死守","本阵士气 +16，本阵减伤 45% · 4 秒",18.0,16,1.0,0.55,4.0,false],
	117:["青州劲卒","本阵士气 +15，本阵攻击 + 38% · 4 秒",18.0,15,1.38,1.0,4.0,false],
	118:["引弓","本阵士气 +15，本阵攻击 + 36% · 4 秒",18.0,15,1.36,1.0,4.0,false],
	119:["军粮宿卫","本阵士气 +14，本阵攻击 + 40% · 4 秒",18.0,14,1.4,1.0,4.0,false],
	120:["献计","本阵士气 +16，本阵减伤 36% · 4 秒",18.0,16,1.0,0.64,4.0,false],
	121:["离间","本阵士气 +16，本阵减伤 35% · 4 秒",18.0,16,1.0,0.65,4.0,false],
	122:["先登强弩","本阵士气 +14，本阵攻击 + 43% · 4 秒",18.0,14,1.43,1.0,4.0,false],
	123:["节钺","本阵士气 +17，本阵减伤 39% · 4 秒",18.0,17,1.0,0.61,4.0,false],
	124:["陷阵营","本阵士气 +14，本阵减伤 46% · 4 秒",18.0,14,1.0,0.54,4.0,false],
	125:["泰山健儿","本阵士气 +15，本阵攻击 + 42% · 4 秒",18.0,15,1.42,1.0,4.0,false],
	126:["北地枪王","本阵士气 +15，本阵攻击 + 43% · 4 秒",18.0,15,1.43,1.0,4.0,false],
	127:["广陵奇谋","全军士气 +17，本阵减伤 40% · 4 秒",21.0,17,1.0,0.6,4.0,true],
	128:["设局","本阵士气 +16，本阵减伤 36% · 4 秒",18.0,16,1.0,0.64,4.0,false],
	129:["突围","本阵士气 +14，本阵攻击 + 39% · 4 秒",18.0,14,1.39,1.0,4.0,false],
	130:["刀锋","本阵士气 +13，本阵攻击 + 38% · 4 秒",18.0,13,1.38,1.0,4.0,false],
	131:["夹击","本阵士气 +13，本阵攻击 + 38% · 4 秒",18.0,13,1.38,1.0,4.0,false],
	132:["冷箭","本阵士气 +13，本阵攻击 + 39% · 4 秒",18.0,13,1.39,1.0,4.0,false],
	133:["淮南号令","本阵士气 +15，本阵减伤 35% · 4 秒",18.0,15,1.0,0.65,4.0,false],
	134:["三尖刀","本阵士气 +14，本阵攻击 + 43% · 4 秒",18.0,14,1.43,1.0,4.0,false],
	135:["霹雳","全军士气 +17，本阵减伤 38% · 4 秒",21.0,17,1.0,0.62,4.0,true],
	136:["屯田守备","全军士气 +17，本阵减伤 43% · 4 秒",21.0,17,1.0,0.57,4.0,true],
	137:["荆州水军","本阵士气 +16，本阵减伤 40% · 4 秒",18.0,16,1.0,0.6,4.0,false],
	138:["设栅","本阵士气 +14，本阵减伤 38% · 4 秒",18.0,14,1.0,0.62,4.0,false],
	139:["深谋","全军士气 +17，本阵减伤 37% · 4 秒",21.0,17,1.0,0.63,4.0,true],
	140:["抚众","全军士气 +17，本阵减伤 39% · 4 秒",21.0,17,1.0,0.61,4.0,true],
	141:["援江","本阵士气 +16，本阵减伤 36% · 4 秒",18.0,16,1.0,0.64,4.0,false],
	142:["长沙守军","本阵士气 +15，本阵减伤 35% · 4 秒",18.0,15,1.0,0.65,4.0,false],
	143:["夹岸","本阵士气 +15，本阵减伤 36% · 4 秒",18.0,15,1.0,0.64,4.0,false],
	144:["守郡","本阵士气 +15，本阵减伤 35% · 4 秒",18.0,15,1.0,0.65,4.0,false],
	145:["备粮","本阵士气 +15，本阵减伤 35% · 4 秒",18.0,15,1.0,0.65,4.0,false],
	146:["开山斧","本阵士气 +12，本阵攻击 + 41% · 4 秒",18.0,12,1.41,1.0,4.0,false],
	147:["机枢","全军士气 +17，本阵减伤 34% · 4 秒",21.0,17,1.0,0.66,4.0,true],
	148:["清肃","全军士气 +17，本阵减伤 42% · 4 秒",21.0,17,1.0,0.58,4.0,true],
	149:["抚境","本阵士气 +17，本阵减伤 37% · 4 秒",18.0,17,1.0,0.63,4.0,false],
	GUAN:["青龙破阵","蓄力后突击，破齐射，避开坚守",17.0],
	CHENG:["铁壁坚守","锁定坚守 3.5 秒，反制突阵，惧齐射",18.0],
	ZHANG:["怒喝震军","震慑近敌，削减士气并延迟攻击",16.0],
	ZHAO:["龙骑突袭","迅速突进，跨翼追击时威力更强",15.0],
	ZHOU:["火攻","火箭打击目标，波及邻近敌军",19.0],
	RALLY:["重整旗鼓","稳住一路，恢复士气并短时减伤",20.0],
	-1:["守备军","无主将，无法施放将技",0.0]
}
var generals=[]
var cooldown=[0.0,0.0]
var last_cast=[-100.0,-100.0]
var led=[1,1]
var events=[]
var next_read=0.35
var first_break=""
var special_log=[]

# Fixed armies and power isolate the effects of ground, doors and formation.
static func exercise(side,field):
	var data={"exercise":field,"player":side,"kind":[3,1,0][field],"at":[5,4,8][field],
		"contest":[78,91],"title":["江汉平原","南津关","当阳城下"][field]+" · 三将演武",
		"men":[290,230],"power":[342,311],"heroes":[4,10],"sides":[1,2],
		"lines":[[{"hero":6,"men":80,"troop":0,"morale":100},{"hero":4,"men":120,"troop":1,"morale":100},
			{"hero":5,"men":90,"troop":2,"morale":100}],[]],
		"order":{"cargo":20},"other":null,"hungry":false}
	if field==2:
		data.merge({"wall":1,"stock":100,"ram":false,"repair":false})
	return data

func commander(side,choice):
	return ranks[side*3+focus_lane(side,choice)].hero

func ready_at(side,choice):
	var h=commander(side,choice)
	return cooldown[side] if h==generals[side] else officer_ready.get(h,0.0)

func skill(side,choice=-1):
	var hero=commander(side,choice)
	return hero if SKILLS.has(hero) else RALLY

func focus_lane(side,choice):
	if choice>=0:
		return choice
	for n in [1,0,2]:
		if not ranks[side*3+n].routed:
			return n
	return 1

func active(r):
	return not r.routed and r.until>clock

func locked(r):
	return active(r) and r.skill in [GUAN,ZHAO,CHENG,ZHOU]

func log_action(r,message):
	var text="%s%s · %s"%["我方" if r.side==player else "对方",WINGS[r.lane],message]
	events.append({"time":clock,"text":text,"side":r.side})
	special_log.append("%02d秒  %s"%[floori(clock),text])

func blocked(side,choice,column=null):
	if siege and siege.hp:
		return "破城后可用"
	var id=column.hero if column!=null else skill(side,choice)
	if id==-1 or result:
		return "无主将"
	var r=column if column!=null else ranks[side*3+focus_lane(side,choice)]
	if r.routed:
		return "已经溃退"
	var ready=officer_ready.get(r.hero,0.) if column!=null else ready_at(side,choice)
	if clock<ready:
		return "冷却 %d 秒"%ceili(ready-clock)
	var target=pick_target(r)
	if target<0:
		return "无目标"
	if id==ZHANG and r.position.distance_to(ranks[target].position)>8:
		return "需近敌"
	return ""

func cast(side,choice,column=null):
	if not blocked(side,choice,column).is_empty():
		return false
	var id=column.hero if column!=null else skill(side,choice)
	var lane=focus_lane(side,choice)
	var r=column if column!=null else ranks[side*3+lane]
	last_cast[side]=clock
	led[side]=lane
	if r.hero==generals[side]:
		cooldown[side]=clock+SKILLS[id][2]
	else:
		officer_ready[r.hero]=clock+SKILLS[id][2]
	r.skill=id
	r.called=clock
	r.until=clock+3.5
	log_action(r,SKILLS[id][0])
	match id:
		GUAN,ZHAO:
			r.mode=CHARGE
			r.until=clock+6.0
			r.ready=clock+(0.85 if id==GUAN else 0.4)
		CHENG:
			r.mode=BRACE
		ZHANG:
			var foe=ranks[pick_target(r)]
			foe.ready=maxf(foe.ready,clock+2.1)
			shake(foe,24 if foe.mode!=BRACE else 12)
			r.until=clock+1.1
		ZHOU:
			r.mode=VOLLEY
			r.ready=clock+0.61
		RALLY:
			r.morale=minf(100,r.morale+26)
		_:
			var spec=SKILLS[id]
			r.until=clock+spec[6]
			for ally in ranks:
				if ally.side==side and not ally.routed and (ally==r or spec[7]):
					ally.morale=minf(100,ally.morale+spec[3])
	return true

func observe():
	# Read only visible orders, distance, morale and announced attacks.
	var side=1-player
	if clock<next_read or generals[side]==-1:
		return
	next_read=clock+0.35
	for idx in range(6,ranks.size()):
		var wing=ranks[idx]
		if wing.side==side and wing.morale<68 and cast(side,wing.lane,wing):return
	var best=-1
	var priority=0.0
	for lane in [1,0,2]:
		var r=ranks[3*side+lane]
		var idx=pick_target(r)
		if r.routed or r.hook in [1,2,3] or idx<0 or clock<ready_at(side,lane):
			continue
		var foe=ranks[idx]
		var gap=r.position.distance_to(foe.position)
		var score=0.0
		match skill(side,lane):
			CHENG:
				if foe.mode==CHARGE:
					if active(foe) and gap<15.8:
						score=6.0
					elif lane==1 and gap<12.5:
						score=2.0
					elif gap<3.9:
						score=1.0
			GUAN,ZHAO:
				if gap<15 and foe.mode!=BRACE and not active(foe):
					score=3.0 if foe.mode==VOLLEY else 1.0
			ZHANG:
				if gap<=7.5: score=110-foe.morale
			ZHOU:
				if gap<21 and gap>5: score=foe.men
			_:
				if r.morale<64: score=100-r.morale
		if score>priority:
			priority=score
			best=lane
	if best>=0:
		cast(side,best)

func shake(r,amount):
	if r.routed:
		return
	r.morale=maxf(0,r.morale-amount)
	if r.men<=0 or r.morale<=0:
		r.routed=true
		r.morale=0
		r.speed=0
		tactics.rout(self,r)
		if first_break.is_empty():
			first_break="%02d秒  %s%s率先溃退"%[floori(clock),"我方" if r.side==player else "对方",WINGS[r.lane]]

func breakthrough(r,foe,damage):
	r.until=clock
	r.impact=clock
	var wall=active(foe) and foe.skill==CHENG
	r.recover=clock+(2.7 if wall else 1.75)
	if wall or foe.mode==BRACE:
		log_action(r,"突阵被铁壁反制" if wall else "突阵遭坚守阻截")
		shake(r,18 if wall else 8)
		return damage*(0.34 if wall else 0.71)
	var bonus=2.55 if r.skill==GUAN else (3.0 if r.lane!=foe.lane else 2.0)
	log_action(r,"突阵击穿箭阵" if foe.mode==VOLLEY else "突阵得手")
	foe.ready=maxf(foe.ready,clock+1.4)
	foe.shock=clock
	return damage*bonus

func land(shot):
	var foe=ranks[shot.target]
	hurt(foe,shot.damage)
	if shot.fire:
		for other in ranks:
			if other.side==foe.side and not other.routed and other.position.distance_to(shot.end)<11.5:
				other.burn=clock
				if other!=foe:
					hurt(other,shot.damage*0.34)

func _init(data):
	if Pass.applies(data):
		gate=Pass.new()
	if data.has("wall"):
		siege=Siege.new(data)
	generals=data.get("heroes",[-1,-1])
	clash=data.duplicate()
	clash.men=data.men.duplicate()
	clash.power=data.power.duplicate()
	waves=data.get("waves",[])
	player=data.player
	tactics=Maneuvers.new(data)
	for side in 2:
		var direction=1 if side==player else -1
		var wing=roundi(data.men[side]*0.3)
		for lane in 3:
			var count=wing if lane!=1 else data.men[side]-2*wing
			var stance=[VOLLEY,CHARGE if side==player else BRACE,CHARGE][lane]
			var detail=data.get("lines",[[],[]])[side]
			var troop=lane
			var h=generals[side]
			var morale=data.get("morale",[100.0,100.0])[side]
			if detail:
				var row=detail[lane]
				troop=row.troop
				h=row.hero
				count=row.men
				morale=row.morale
				stance=[VOLLEY,CHARGE if side==player else BRACE,CHARGE,CHARGE][troop]
			ranks.append({"side":side,"lane":lane,"troop":troop,"hero":h,
				"hook":0,"delegate":false,"shaken":0.0,"skill":-1,"called":-100.0,"until":0.0,"recover":0.0,
				"shock":-100.0,"burn":-100.0,"impact":-100.0,"start":count,"men":count,
				"position":Vector2(-direction*(10 if lane==1 else 12),(lane-1)*9.2),
				"facing":Vector2(direction,0),"speed":0.0,"mode":stance,
				"morale":morale*1.0,"last_loss":0,"routed":count==0,"loss":0.0,"hit":-2.0,"swing":-2.0,
				"ready":0.4+0.26*lane,"target":(1-side)*3+lane})
			if gate and lane==1:
				ranks.back().mode=CHARGE if side==0 else BRACE
		tactics.arrange(self,side)

func formation(index):
	if clock or result or index not in [0,1,2]:
		return false
	for r in ranks:
		if r.side==player:r.erase("concealed")
	tactics.forms[player]=index
	tactics.arrange(self,player)
	return true

func exchange(a,b):
	if clock or result or a not in [0,1,2] or b not in [0,1,2] or a==b:
		return false
	var first=player*3+a
	var second=player*3+b
	var tmp=ranks[first]
	ranks[first]=ranks[second]
	ranks[second]=tmp
	tactics.arrange(self,player)
	return true

func flank(lane):
	if clock or result or lane not in [0,2]:
		return false
	var r=ranks[3*player+lane]
	if not tactics.can_hook(r):
		return false
	r.hook=1 if not r.hook else 0
	r.mode=CHARGE
	r.delegate=false
	return true

func delegate(lane):
	if result or lane not in [0,1,2]:
		return
	var r=ranks[3*player+lane]
	if r.hero<0 or r.routed: return
	r.delegate=not r.delegate
	r.hook=0

# Preview a fresh contact without advancing campaign orders or consuming stores.
func predict():
	if clock or result:
		return {}
	var copy=get_script().new(clash)
	copy.ranks=ranks.duplicate(true)
	copy.waves=waves
	copy.reserve_lane=reserve_lane
	copy.field.detached=field.detached
	copy.field.duel=field.duel
	copy.field.landing=field.landing
	copy.tactics.forms=tactics.forms.duplicate()
	copy.tactics.pursue=tactics.pursue.duplicate()
	if siege:
		copy.siege.select(siege.ram,siege.repair)
		if siege.stone:copy.siege.bombard(true)
		copy.siege.posture(siege.cover,siege.focus)
	copy.advance(LIMIT)
	return copy.result

func deployed(r):
	return r.men-r.get("reserve",0)

func reserve_count(side):
	var n=0
	for r in ranks:
		if r.side==side and not r.routed:
			n+=r.get("reserve",0)
	return n

func replacements(choice,commit=false):
	var n=0
	if gate and not result:
		for r in ranks:
			if r.side==player and choice in [-1,r.lane]:
				n+=gate.replace(r,clock) if commit else gate.available(r,clock)
	return n

func rotate(choice):
	var n=replacements(choice,true)
	if n:
		events.append({"time":clock,"text":"我方预备队补入 %d 人"%n,"side":player})
	return n

func strength(side,active_only=false):
	var n=0
	for r in ranks:
		if r.side==side and not (active_only and r.routed):
			n+=deployed(r) if active_only else r.men
	return n

func order(lane,mode):
	if result or mode not in [CHARGE,BRACE,VOLLEY]:
		return
	for r in ranks:
		if r.side==player and not r.routed and lane in [-1,r.lane] and not locked(r):
			r.mode=mode
			r.erase("waypoint")
			r.erase("aim")
			r.erase("guard_dir")
			r.delegate=false
			r.hook=0

func drum():
	if clock<drum_ready or result or (siege and siege.hp):
		return
	drum_ready=clock+24
	drum_until=clock+6
	for r in ranks:
		if r.side==player and not r.routed:
			r.morale=minf(100,r.morale+19)

func pick_target(r):
	if r.hook==4 and not ranks[(1-r.side)*3+1].routed:
		return (1-r.side)*3+1
	var best=-1
	var cost=INF
	for id in ranks.size():
		var enemy=ranks[id]
		if enemy.side==r.side or enemy.routed:
			continue
		var d=r.position.distance_squared_to(enemy.position)
		if enemy.lane==r.lane:
			if ranks.size()==6 and not r.has("aim"):return id
			d*=.78
		if r.get("aim",-1)==id:return id
		if d<cost:
			best=id
			cost=d
	return best

func think():
	var level=clash.get("ai_level",1)
	if clock<(siege.breached if siege else 0.0)+[8.,6.,4.][level]+ai_turn*[8.,6.5,5.][level]:
		return
	ai_turn+=1
	for r in ranks:
		if r.side==player or r.routed or locked(r) or r.hook:
			continue
		var idx=pick_target(r)
		if idx<0: continue
		var foe=ranks[idx]
		if gate and gate.hp and r.side==0 and r.lane==1:
			r.mode=CHARGE
			continue
		var far=foe.position.distance_to(r.position)>4
		if active(foe) and foe.skill==CHENG:
			r.mode=VOLLEY
		elif level==2 and not (gate and gate.hp):
			# Respond to the last visible order, with a full five seconds
			# between decisions so a player can bait the counter.
			if foe.mode==CHARGE:r.mode=VOLLEY if r.troop==ARCHER and r.position.distance_to(foe.position)>9 else BRACE
			elif foe.mode==BRACE:r.mode=VOLLEY
			else:r.mode=CHARGE
		elif far and (foe.mode!=CHARGE or ai_turn%2==0):
			r.mode=CHARGE
		elif (ai_turn+r.lane)%3==0:
			r.mode=(foe.mode+1)%3
		else:
			r.mode=(ai_turn+r.lane)%3

func strike(r,target,distance):
	var foe=ranks[target]
	var ratio=float(clash.power[r.side])/clash.men[r.side]
	if r.has("ratio"):ratio=r.ratio
	var damage=pow(deployed(r),0.88)*0.135*ratio
	if active(r) and SKILLS[r.skill].size()>3:damage*=SKILLS[r.skill][4]
	if r.side==player and clock<drum_until:
		damage*=1.38
	if r.mode==(foe.mode+1)%3:
		damage*=1.48
	elif foe.mode==(r.mode+1)%3:
		damage*=0.68
	damage*=Field.factor(self,r,foe)
	damage=tactics.modify(self,r,foe,damage)
	r.swing=clock
	if r.mode==VOLLEY:
		var fire=active(r) and r.skill==ZHOU
		if fire:
			damage*=2.15
			r.until=clock
			r.impact=clock
		damage*=[1.24,0.83,0.88,.72][r.troop]
		var flight=clampf(distance/20,0.44,1.25)
		shots.append({"start":r.position,"end":foe.position,"target":target,
			"fire":fire,"from":clock,"to":clock+flight,"damage":damage*(0.55 if distance<3.5 else 0.84)})
		r.ready=clock+(2.08 if r.troop==ARCHER else 2.45)
	else:
		damage*=[0.82,1.0,1.14,1.08][r.troop]
		if r.troop==GUARD and r.mode==BRACE and foe.troop==HORSE:
			damage*=1.32
		if gate and gate.hp and r.lane==1:
			if r.side==0 and r.mode==CHARGE:
				gate.batter(self,r,foe)
			damage*=0.42 if r.side==0 else 0.85
		if active(r) and r.skill in [GUAN,ZHAO]:
			damage=breakthrough(r,foe,damage)
		hurt(foe,damage*(0.82 if r.mode==BRACE else 1.0),true)
		r.ready=maxf(clock+1.52,r.recover)

func hurt(r,amount,melee=false):
	if r.routed:
		return
	if active(r) and r.skill==CHENG and melee:
		amount*=0.34
	elif active(r) and r.skill==RALLY:
		amount*=0.74
	elif active(r) and SKILLS[r.skill].size()>3:
		amount*=SKILLS[r.skill][5]
	if r.troop==3 and not melee:amount*=.72
	if r.troop==GUARD and r.mode==BRACE and melee:
		amount*=0.79
	r.hit=clock
	r.loss+=amount
	var lost=mini(deployed(r),floori(r.loss))
	r.loss-=floori(r.loss)
	r.last_loss=lost
	r.men-=lost
	if gate:
		gate.reinforce(r,clock)
	shake(r,118.0*lost/r.start+1.4)

func march(r):
	r.speed=0
	if r.routed:
		return
	if r.get("concealed",false) and tactics.ground(r)!=Maneuvers.WOOD:r.concealed=false
	if field.move(self,r):return
	if tactics.detour(self,r):
		return
	var target=pick_target(r)
	if target<0:
		return
	r.target=target
	var foe=ranks[target]
	# Troops cannot cut diagonally through the palisade. A free wing
	# may still give supporting fire. The center can ram an unguarded door.
	if gate and gate.hp and foe.lane!=r.lane and r.mode!=VOLLEY:
		if r.side==0 and r.lane==1 and r.mode==CHARGE:
			var gap=absf(r.position.x)-1.09
			if gap>0.001:
				r.speed=minf(3.55,gap/STEP)
				r.position.x+=signf(-r.position.x)*r.speed*STEP
			elif r.ready<=clock:
				gate.batter(self,r,ranks[4])
				r.swing=clock
				r.ready=clock+1.52
		return
	var delta=foe.position-r.position
	var d=delta.length()
	if r.mode==BRACE and r.has("guard_dir"):
		r.facing=r.guard_dir
	elif d>0.1:
		r.facing=r.facing.slerp(delta/d,0.21).normalized()
	var limit=2.18
	var speed=[3.23,3.55,4.82,3.9][r.troop]
	if active(r) and r.skill in [GUAN,ZHAO]:
		if clock<r.ready:
			return
		speed=6.1 if r.skill==GUAN else 8.2
	elif clock<r.recover:
		return
	if r.mode==VOLLEY:
		limit=(26 if r.troop==ARCHER else 22)+(4 if tactics.ground(r)==Maneuvers.HEIGHT else 0)
		speed=1.95
	elif r.mode==BRACE and ranks[target].lane==r.lane:
		speed=0.0
	if gate and gate.hp and r.lane==1 and r.side==1 and r.mode!=VOLLEY:
		speed=0.0
	speed*=tactics.speed(r)
	if d>limit+0.001:
		r.speed=minf(speed,(d-limit)/STEP)
		r.position+=delta.normalized()*r.speed*STEP
	elif r.ready<=clock:
		strike(r,target,d)

func reinforce(wave):
	var side=wave.side
	if field.detached and not gate and not siege and wave.has("hero") and ranks.size()<12:
		for r in ranks:
			if r.side==side and not r.has("ratio"):r.ratio=float(clash.power[side])/clash.men[side]
	clash.men[side]+=wave.men
	clash.power[side]+=wave.power
	if field.join(self,wave):return
	var wing=roundi(wave.men*0.3)
	for lane in 3:
		var r=ranks[side*3+lane]
		var n=wing if lane!=1 else wave.men-2*wing
		var morale=100
		if wave.lines:
			n=wave.lines[lane].men
			morale=wave.lines[lane].morale
		# Redirect only fresh allied troops. Preserve the incoming army's total
		# numbers and average morale even if its original ranks differ in size.
		if side==player and reserve_lane>=0:
			var flank=wave.men/5
			n=wave.men-2*flank if lane==reserve_lane else flank
			if wave.lines:
				morale=0.0
				for row in wave.lines:morale+=float(row.morale*row.men)/wave.men
		if not n:
			continue
		r.morale=(r.morale*r.men+morale*n)/(r.men+n)
		r.start+=n
		r.men+=n
		if r.routed:
			r.routed=false
			r.morale=maxf(45,r.morale)
			r.position=Vector2(-13 if side==player else 13,(lane-1)*9.2)
			r.ready=clock+0.5
		if gate:
			r.reserve=maxi(0,r.men-gate.width(lane))
	log_action(ranks[side*3+1],"%s援军 %d 人入阵"%[wave.name,wave.men])
	joined+=1

func step():
	if result:
		return
	if clock==0:field.opening(self)
	clock=snappedf(clock+STEP,STEP)
	while joined<waves.size() and clock>=waves[joined].time:
		reinforce(waves[joined])
	if siege and siege.hp:
		siege.advance(self)
		return
	observe()
	think()
	tactics.command(self)
	for shot in shots.duplicate():
		if clock>=shot.to:
			land(shot)
			shots.erase(shot)
	# Alternate initiative for orders that land during the same step.
	for i in 6:
		march(ranks[(i+3*(roundi(clock/STEP)%2))%6])
	for j in range(6,ranks.size()):march(ranks[j])
	if gate:
		for r in ranks:
			gate.reinforce(r,clock)
	var a=strength(0,true)
	var b=strength(1,true)
	if a==0 or b==0 or clock>=LIMIT:
		if gate and gate.hp and a>0 and b>0:
			finish(1,"时限已到，外关门仍在")
			return
		var winner=0 if a>b else 1
		finish(winner,"军心溃散" if mini(a,b)==0 else "时限已到，按在阵兵力判定")

func finish(winner,reason):
	if result:
		return
	var left=[strength(0),strength(1)]
	left[winner]=maxi(1,left[winner])
	result={"winner":winner,"left":left,"reason":reason,"elapsed":clock,
		"forms":tactics.forms.duplicate(),"flanks":tactics.flanks.duplicate(),"rear":tactics.rear.duplicate(),
		"chased":tactics.chased.duplicate(),"orders":tactics.directed.duplicate(),"first_break":first_break,
		"lanes":ranks.map(func(r):return r.start-r.men)}
	if field.duel_result:result.duel=field.duel_result.duplicate()
	if waves:
		result.joined=joined
		result.elapsed=clock
	if clash.get("kind")==3:
		result.survivors=[{},{}]
		for r in ranks:
			var group=result.survivors[r.side]
			group[r.hero]=group.get(r.hero,0)+r.men
	if siege:
		siege.record(result)
		result.elapsed=clock
		if clock==0:
			result.ram=false
			result.stone=false
	if gate:
		result.gate_hp=gate.hp
		result.breached=gate.breached
		result.committed=gate.committed.duplicate()
		result.elapsed=clock

func withdraw():
	if result:
		return
	var left=strength(player)
	var remaining=left-floori(left*withdraw_rate())
	tactics.route_loss[player]=remaining
	for r in ranks:
		if r.side==player and r.men and remaining:
			var loss=roundi(float(remaining)*r.men/left)
			left-=r.men
			remaining-=loss
			r.men-=loss
			if gate: r.reserve=mini(r.men,r.reserve)
	finish(1-player,"主动撤军")

func withdraw_rate():
	if not tactics.pursue[player]:
		for r in ranks:
			if r.side==player and clock>0 and not r.routed and r.mode==BRACE and r.morale>=45 and r.troop==GUARD:
				return 0.90
	return 0.78

func advance(delta):
	carry+=delta
	while carry>=STEP-0.000001 and not result:
		carry=maxf(0,carry-STEP)
		step()
