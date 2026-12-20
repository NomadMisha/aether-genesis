extends SceneTree
var root_scene
var count=0
var delay=0.95
func _initialize():
    call_deferred("open")
func open():
    root_scene=load("res://main.tscn").instantiate()
    root.add_child(root_scene)
    root_scene.begin(1)
func _process(dt):
    var s=root_scene
    if s==null or s.event.size():return false
    delay-=dt
    if delay>0:return false
    delay=.42
    match count:
        0,2,4:
            touch(s.point([34,19,47][int(count/2)]))
            delay=.31
        1,3,5:
            touch(s.point([48,33,61][int(count/2)]))
            delay=.65
        6:
            touch(s.tool_pos[3])
            delay=.85
        7:
            touch(s.point(50))
            delay=.8
        8:
            if s.modal=="win":touch(s.actions.next.get_center())
            else:touch(s.tool_pos[2])
            delay=.8
        9:
            if s.picked==2:
                var j=s.model.board.find(0)
                if j!=-1:touch(s.point(j))
            delay=1.3
        10:
            if s.modal=="win":touch(s.actions.next.get_center())
            delay=1.35
        11:
            s.score.silence()
            delay=.36
        12:
            return true
    print("Capture action ",count," · level ",s.model.stage," · ",s.modal," ",s.model.goals)
    count+=1
    return false
func touch(p):
    root_scene.down(p,1)
    root_scene.up(p,1)
