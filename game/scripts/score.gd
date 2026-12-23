extends Node
var buffers={}
var pool=[]
var cursor=0
var music:AudioStreamPlayer
var enabled=true
var haptic=true
var ambience=true

func _ready():
    for file in ["cut0","cut1","cut2","cut3","cut4","cut5","switch","return","settle","touch","nova","accord","dawn","dusk","fracture","fold","glide","strike"]:
        buffers[file]=load("res://sound/"+file+".wav")
    for i in 12:
        var player=AudioStreamPlayer.new()
        add_child(player)
        pool.append(player)
    music=AudioStreamPlayer.new()
    add_child(music)
    music.stream=load("res://sound/orbit.ogg")
    music.stream.loop=true
    music.volume_db=-18
    music.play()
    update_mix()

func update_mix():
    if music:music.stream_paused=not enabled or not ambience

func sound(key:String,pitch:float=1.0,db:float=0):
    if not enabled:return
    var p=pool[cursor]
    cursor=(cursor+1)%pool.size()
    p.stream=buffers[key]
    p.pitch_scale=pitch
    p.volume_db=db
    p.play()

func pulse(duration=13):
    if haptic and OS.has_feature("android"):Input.vibrate_handheld(duration)

func wave(e,previous):
    var colors=[]
    for i in e.hit:
        var c=previous.tiles[i]%10
        if c>=0 and c<6 and not colors.has(c):colors.append(c)
    var scale=[0,2,4,7,9,12]
    var pitch=pow(2.0,scale[mini(e.depth,5)]/12.0)
    for j in mini(colors.size(),3):
        sound("cut"+str(colors[j]),pitch,-1.7-j*3)
    if e.lines.size():
        sound("nova",minf(1.3,pitch),-3)
        pulse(26)
    elif e.depth==0:pulse()
    if e.create.size() or e.hit.size()>=8:sound("accord",pitch,-6)
    if e.damage.size():sound("fracture",pitch,-4)

func silence():
    music.stop()
    for p in pool:p.stop()

func _exit_tree():
    silence()
