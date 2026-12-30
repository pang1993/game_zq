extends SceneTree

const War=preload("res://jingzhou/war.gd")
var checks=0
var errors=0

func _initialize():
	run.call_deferred()

func check(ok,message):
	checks+=1
	if not ok:
		errors+=1
		push_error(message)

func run():
	push_error("Missing test body")
	quit(1)
