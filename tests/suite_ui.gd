extends SceneTree
var board
var errors=0
var count=0

func _initialize():
	run.call_deferred()

func check(ok,message):
	count+=1
	if not ok:
		errors+=1
		push_error(message)

func snap(name):
	await process_frame
	await process_frame
	# A covered macOS window can skip normal draws. Request the frame explicitly
	# so this coroutine cannot get stuck waiting for a skipped post-draw signal.
	RenderingServer.force_draw()
	var screen=root.get_texture().get_image()
	if screen==null or screen.is_empty() or screen.save_png("/private/tmp/jz-"+name+".png")!=OK:
		check(false,"capture failed: "+name)

func click(x,y):
	for down in [true,false]:
		var ev=InputEventMouseButton.new()
		ev.position=Vector2(x,y)
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.pressed=down
		root.push_input(ev,true)
	await process_frame
	await process_frame

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	await process_frame
	await process_frame

func action(x,y):
	if board.compact and y>162:
		x+=350
		y-=165
	await click(board.card.position.x+x,board.card.position.y+y)

func tap(i):
	var pos=board.marker_rects[i].get_center()
	await click(pos.x,pos.y)

func start_march():
	if not board.opened:
		await tap(board.chosen_site)
	await action(260,352)

func run():
	push_error("Missing test body")
	quit(1)
