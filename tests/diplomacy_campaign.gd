extends "res://tests/jingxiang.gd"

# Same legal field orders as the original campaign. Liu first signs with
# Wu. The other two runs leave the negotiations to the AI and let offers lapse.
func run():
	var routes=Network.new(Network.offline("jingxiang"))
	for side in 3:campaign(routes,side,true)
	print("Diplomatic campaigns ",checks," failed ",errors)
	quit(errors)
