extends SceneTree
# Automated input and interaction regression. Use a disposable XDG_DATA_HOME.
var scene
var failed=0
var count=0
func test(x,what):
    count+=1
    if not x:
        failed+=1
        push_error("failed "+what)

func _initialize():
    call_deferred("go")
func finger(pos,pressed):
    var f=InputEventScreenTouch.new()
    f.index=3
    f.position=pos
    f.pressed=pressed
    scene._input(f)
func tap(pos):
    finger(pos,true)
    finger(pos,false)
func drag(a,b):
    finger(a,true)
    var m=InputEventScreenDrag.new()
    m.position=b
    m.index=3
    scene._input(m)
    finger(b,false)
func pump():
    var steps=0
    while scene.event and steps<1200:
        scene._process(.05)
        steps+=1
    test(steps<1200,"animation ends")

func go():
    scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.begin(1)
    scene.set_process(false)
    scene.intro=1
    await process_frame
    var b=scene.model
    var m=Vector2i(34,48)
    var before=b.turns
    drag(scene.point(m.x),scene.point(m.y))
    pump()
    test(b.turns==before-1,"swipe cost")
    test(scene.state==b.snapshot(),"presentation reconciles")
    test(b.board[19]==12 and b.goals[2]==7,"four creates comet")
    m=Vector2i(19,33)
    tap(scene.point(m.x))
    tap(scene.point(m.y))
    pump()
    test(b.turns==before-2,"tap pair")
    test(b.board[50]==12 and b.goals[2]==1,"line triggers cascade")
    var saved=b.save_state()
    b.generate(9)
    test(scene.restore() and saved==b.save_state(),"disk save & deterministic RNG")
    scene.begin(3)
    for i in 4:
        scene.press("tool"+str(i))
        tap(scene.point(18))
        pump()
        test(b.charges[i]==0 and scene.state==b.snapshot(),"artifact "+str(i))
    scene.press("pause")
    test(scene.modal=="pause","pause")
    scene.press("reset")
    scene.press("retry")
    test(b.turns==b.total and b.stage==3 and scene.modal=="","restart")
    scene.begin(1)
    b.turns=1
    m=b.moves()[0]
    drag(scene.point(m.x),scene.point(m.y))
    pump()
    test(scene.modal=="loss","defeat")
    scene.press("retry")
    for pair in [[45,46],[88,89],[29,43]]:
        drag(scene.point(pair[0]),scene.point(pair[1]))
        pump()
    test(scene.modal=="win","victory")
    scene.press("next")
    test(scene.modal=="" and b.stage==2,"progress")
    var before_training=FileAccess.get_file_as_bytes(scene.SAVE)
    scene.practice=true
    scene.begin(1)
    test(scene.tutorial_step==0,"training starts on the square")
    drag(scene.point(36),scene.point(50))
    pump()
    test(scene.tutorial_step==1 and scene.state.tiles[64]==50,"swipe folds ruby plane")
    tap(scene.point(64))
    tap(scene.point(50))
    pump()
    test(scene.tutorial_step==2 and b.turns==20 and b.goals[0]==9 and scene.state==b.snapshot(),"taps launch, hit and settle")
    test(FileAccess.get_file_as_bytes(scene.SAVE)==before_training,"training never overwrites disk save")
    scene.practice=false
    test(scene.restore() and b.stage==2,"return to existing progress")
    print("Touch/flow ",count," assertions, ",failed," failures")
    scene.score.silence()
    await create_timer(.48).timeout
    scene.queue_free()
    await process_frame
    await process_frame
    quit(failed)
