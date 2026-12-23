extends SceneTree
# Exercise real gestures on Genesis 001 and capture the resulting two turns.
var scene
var step=0
var timer=0.0
func _initialize():
    call_deferred("start_capture")
func start_capture():
    scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.begin(1)
func swipe(a,b):
    scene.down(scene.point(a),2)
    scene.motion(scene.point(b),2)
    scene.up(scene.point(b),2)
func _process(dt):
    if not scene or scene.event.size():return false
    timer+=dt
    if timer<[1.95,1.53,1.18,.2][step]:return false
    match step:
        0:swipe(36,50)
        1:
            assert(scene.model.board[64]==50)
            swipe(64,50)
        2:
            assert(scene.model.turns==20)
            scene.score.silence()
        3:return true
    step+=1
    timer=0.
    return false
