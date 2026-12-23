extends Node2D
const Board=preload("res://scripts/board.gd")
const Score=preload("res://scripts/score.gd")
const CUTS=preload("res://art/cuts.png")
const PLANES=preload("res://art/planes.png")
const TOOLS=preload("res://art/tools.png")
const MARK=preload("res://art/foreground.png")
const SKY=preload("res://art/dome.jpg")
const SHADOW=preload("res://art/shade.png")
const FACE=preload("res://fonts/Manrope_400Regular.ttf")
const FG=Color("#efeee9")
const GOLD=Color("#d7bc94")
const MUTED=Color("#b7bdc8")
const PALETTE=[Color("#ff5365"),Color("#3dd6a7"),Color("#54b4ff"),Color("#ffc25c"),Color("#bf87ff"),Color("#eaf5ff"),Color("#a6bacf"),Color("#c1edff")]
const TOOLTITLES=["Комета","Сверхновая","Сингулярность","Призма"]
const TOOLINFO=["Уберёт строку и столбец","Разрушит область вокруг цели","Соберёт все камни выбранного цвета","Пустит лучи в восьми направлениях"]
const SAVE="user://genesis-02.dat"
var model=Board.new()
var score=Score.new()
var state:Dictionary
var view:Vector2
var safe:Rect2
var center:Vector2
var field:Rect2
var left:float
var right:float
var top:float
var side:float
var cell:float
var tool_pos=[]
var goal_pos={}
var actions={}
var idle=0.0
var intro=0.0
var hint=Vector2i(-1,-1)
var selection=-1
var pointer=-1
var start=-1
var start_pos=Vector2.ZERO
var dragged=false
var picked=-1
var hover=-1
var modal=""
var before_help=""
var message=""
var notice=0.0
var event={}
var timeline=[]
var anim=0.0
var length=0.0
var particles=[]
var flights=[]
var pulses={}
var quick=false
var press_button=""
var layout_ready=false
var config_loaded=false
var ui_rng=RandomNumberGenerator.new()
var l10n_level=""
var best_stage=1
var practice=false
var tutorial_step=0

func _ready():
    if OS.has_feature("android") or OS.has_feature("web"):
        OS.low_processor_usage_mode=true
        OS.low_processor_usage_mode_sleep_usec=6000
        Engine.max_fps=60
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    ui_rng.randomize()
    get_viewport().size_changed.connect(layout)
    get_tree().set_quit_on_go_back(false)
    add_child(score)
    layout()
    practice=OS.get_cmdline_user_args().has("--flight")
    if practice or not restore():
        begin(1)
    else:
        state=model.snapshot()
        layout()
        check_end(false)
        # A board saved by 0.2 may already contain complete squares.
        if modal=="" and not model.matches().is_empty():
            model.events.clear()
            model.resolve(model.matches(),[],[],[],[])
            commit()
    score.update_mix()
    config_loaded=true

func begin(index):
    model.generate(index)
    tutorial_step=0 if practice and index==1 else 2
    best_stage=maxi(best_stage,index)
    reset_visuals()
    state=model.snapshot()
    layout()
    store_game()

func reset_visuals():
    intro=0
    idle=0
    hint=Vector2i(-1,-1)
    selection=-1
    pointer=-1
    start=-1
    picked=-1
    modal=""
    before_help=""
    particles.clear()
    pulses.clear()
    flights.clear()
    timeline.clear()
    event={}
    notice=0
    queue_redraw()

func store_game():
    if practice:return
    var save=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
    if save:
        save.store_var([2,model.save_state(),score.enabled,score.ambience,score.haptic,quick,best_stage])
        save.flush()
        var ok=save.get_error()==OK
        save.close()
        if ok:DirAccess.rename_absolute(SAVE+".tmp",SAVE)

func restore():
    if not FileAccess.file_exists(SAVE):return false
    var f=FileAccess.open(SAVE,FileAccess.READ)
    if not f:return false
    var d=f.get_var()
    if not d is Array or d.size()!=7 or d[0]!=2 or not d[1] is Dictionary:return false
    if not d[1].has_all(["tiles","w","h","hp","turns","charges","targets","stage","goals","state","seed","total"]):return false
    if d[1].tiles.size()!=d[1].w*d[1].h or d[1].hp.size()!=d[1].tiles.size():return false
    model.load_state(d[1])
    score.enabled=d[2]
    score.ambience=d[3]
    score.haptic=d[4]
    quick=d[5]
    best_stage=d[6]
    return true

func layout():
    view=get_viewport_rect().size
    safe=Rect2(Vector2.ZERO,view)
    if OS.has_feature("android") or OS.has_feature("ios"):
        var physical=Vector2(DisplayServer.window_get_size())
        var bounds=Rect2(DisplayServer.get_display_safe_area())
        if bounds.has_area() and physical.x>0 and physical.y>0:
            var inset=Rect2(bounds.position*view/physical,bounds.size*view/physical)
            if inset.size.x>view.x*.68 and inset.size.y>view.y*.68:safe=safe.intersection(inset)
    center=safe.get_center()
    if not model.n:return
    var header=clampf(safe.size.y*.102,86,120)
    top=safe.position.y+header*.5
    var usable=safe.size.y-header-36
    cell=minf((safe.size.x-430)/model.w,usable/model.h)
    var size=Vector2(model.w,model.h)*cell
    field=Rect2(Vector2(center.x-size.x*.5,safe.position.y+header+10+(usable-size.y)*.5),size)
    side=field.position.x-safe.position.x
    left=field.position.x-minf(206,side*.525)
    right=field.end.x+minf(206,side*.525)
    tool_pos.clear()
    for k in 4:tool_pos.append(Vector2(right,field.position.y+field.size.y*(.185+.226*k)))
    goal_pos.clear()
    var i=0
    for key in model.targets:
        goal_pos[key]=Vector2(left-40,field.position.y+field.size.y*(.565+i*.146))
        i+=1
    l10n_level="%03d"%model.stage
    layout_ready=true
    queue_redraw()

func _notification(what):
    if not config_loaded:return
    if what==NOTIFICATION_WM_GO_BACK_REQUEST:
        if modal=="pause" and OS.has_feature("android"):
            store_game()
            get_tree().quit()
        else:back()
    if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        pointer=-1
        press_button=""
        if modal=="":modal="pause"
        score.music.stream_paused=true
        store_game()
        queue_redraw()
    if what==NOTIFICATION_APPLICATION_RESUMED or what==NOTIFICATION_WM_WINDOW_FOCUS_IN:
        score.update_mix()
        layout()

func back():
    if modal in ["pause","help","rules","retry","credits"]:
        if modal=="pause":modal=""
        elif modal=="retry" or modal=="credits":modal="pause"
        else:modal=before_help
    elif picked!=-1 or selection!=-1:
        picked=-1
        selection=-1
    elif modal=="":modal="pause"
    pointer=-1
    queue_redraw()

func press(name):
    idle=0
    hint=Vector2i(-1,-1)
    match name:
        "reset":modal="retry"
        "pause":modal="pause"
        "cancel":back()
        "resume":modal=""
        "help":
            before_help=modal
            modal="help"
        "rules":modal="rules"
        "basics":modal="help"
        "credits":modal="credits"
        "next":begin(model.stage+1)
        "retry":begin(model.stage)
        "sound":
            score.enabled=not score.enabled
            score.update_mix()
        "music":
            score.ambience=not score.ambience
            score.update_mix()
        "vibe":
            score.haptic=not score.haptic
            score.pulse()
        "speed":quick=not quick
        _:
            if name.begins_with("tool") and event.is_empty():
                var t=name.right(1).to_int()
                selection=-1
                if state.charges[t]>0:
                    picked=-1 if picked==t else t
                    notice=0
                else:
                    picked=-1
                    toast("Артефакт уже использован")
    score.sound("touch")
    store_game()
    queue_redraw()

func toast(text):
    message=text
    notice=1.6
    queue_redraw()

func point(i:int)->Vector2:
    return field.position+(Vector2(model.pos(i))+Vector2(.5,.5))*cell

func index_at(p:Vector2)->int:
    if not field.has_point(p):return -1
    var j=(p-field.position)/cell
    return model.at(int(j.x),int(j.y))

func _input(e):
    if not layout_ready:return
    if e is InputEventKey and e.pressed and not e.echo:
        if e.keycode==KEY_ESCAPE or e.keycode==KEY_P:back()
        if e.keycode==KEY_ENTER and modal=="win":press("next")
        return
    if e is InputEventScreenTouch:
        if e.canceled:
            if pointer==e.index:
                pointer=-1
                press_button=""
                queue_redraw()
        elif e.pressed:down(e.position,e.index)
        else:up(e.position,e.index)
    elif e is InputEventScreenDrag:motion(e.position,e.index)
    elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
        if e.pressed:down(e.position,1000)
        else:up(e.position,1000)
    elif e is InputEventMouseMotion:motion(e.position,1000)

func down(p:Vector2,id:int):
    if pointer!=-1:return
    idle=0
    hint=Vector2i(-1,-1)
    intro=1
    pointer=id
    dragged=false
    start_pos=p
    start=-1
    press_button=""
    for k in actions:
        if actions[k].has_point(p):
            press_button=k
            queue_redraw()
            return
    if modal!="" or not event.is_empty():return
    start=index_at(p)
    hover=start
    if start<0:
        selection=-1
        picked=-1
    queue_redraw()

func motion(p:Vector2,id:int):
    if pointer!=id or start<0 or dragged or modal!="" or not event.is_empty():return
    if picked>=0:
        hover=index_at(p)
        queue_redraw()
        return
    var delta=p-start_pos
    if delta.length()<cell*.225:return
    var step=Vector2i(int(sign(delta.x)),0) if abs(delta.x)>abs(delta.y) else Vector2i(0,int(sign(delta.y)))
    var to=model.pos(start)+step
    dragged=true
    swap(start,model.at(to.x,to.y))

func up(p:Vector2,id:int):
    if id!=pointer:return
    if not dragged:motion(p,id)
    pointer=-1
    var a=press_button
    press_button=""
    queue_redraw()
    if a!="":
        if actions.has(a) and actions[a].grow(8).has_point(p):press(a)
        return
    if modal!="" or not event.is_empty() or dragged or start<0:return
    var b=index_at(p)
    if b<0:return
    if picked>=0:
        if model.cast(picked,b):
            picked=-1
            commit()
        elif picked==2:toast("Выбери цветной камень")
        return
    if not model.movable(b):
        toast("Разбей обсидиан двумя соседними реакциями" if model.board[b]==6 else "Сними оболочку совпадением рядом")
        return
    if selection==b:selection=-1
    elif selection>=0 and model.pos(selection).distance_squared_to(model.pos(b))==1:swap(selection,b)
    else:
        selection=b
        score.sound("touch",.94)

func swap(a,b):
    selection=-1
    if not model.movable(a) or not model.movable(b):
        score.sound("return")
        if b>=0 and (model.armor[a] or model.armor[b]):toast("Собери ряд рядом с преградой")
        return
    if model.play(a,b):commit()
    else:
        timeline=[{"kind":"reject","a":a,"b":b,"state":state}]
        advance()

func commit():
    if practice:
        tutorial_step=1 if tutorial_step==0 and model.board[64]==Board.PLANE and model.stage==1 else 2
    store_game()
    timeline=model.events.duplicate()
    advance()

func advance():
    if not timeline.size():
        event={}
        idle=0
        check_end()
        queue_redraw()
        return
    event=timeline.pop_front()
    anim=0.0
    match event.kind:
        "swap":
            length=.158
            score.sound("switch")
        "reject":
            length=.293
            score.sound("return")
        "break":
            length=.225 if event.lines.size() else .172
            score.wave(event,state)
            for value in event.create.values():
                if value>=Board.PLANE:
                    score.sound("fold",1.0,-2.5)
                    break
            effects()
        "flight":
            var span=0.0
            for jet in event.jets:span=maxf(span,Vector2(model.pos(jet[0])).distance_to(Vector2(model.pos(jet[1]))))
            length=.43+minf(12.,span)*.022
            score.sound("glide",.61/length/(.65 if quick else 1.),-1)
        "fall":
            var maxdist=0.0
            for i in event.paths:maxdist=maxf(maxdist,model.pos(i).y-event.paths[i][0])
            length=.155+.082*sqrt(maxdist)
        "mix":
            length=.55
            toast("Новая раскладка")
        "cast":
            length=.182
            score.sound("switch",.84)
    event.fast=quick
    if quick:length*=.65
    queue_redraw()

func check_end(play=true):
    if model.won():
        modal="win"
        if play:
            score.sound("dawn")
            score.pulse(44)
    elif model.turns<=0:
        modal="loss"
        if play:score.sound("dusk")

func effects():
    var count=clampi(245/maxi(1,event.hit.size()),2,10)
    var taken={}
    for i in event.hit:
        var c=state.tiles[i]%10
        var q=point(i)
        if state.goals.get(c,0)>0 and taken.get(c,0)<4:
            taken[c]=taken.get(c,0)+1
            flights.append([q,c,-.032*taken[c]])
        for k in count:
            var theta=ui_rng.randf_range(0,TAU)
            var speed=ui_rng.randf_range(.66,2.1)
            var vel=Vector2.from_angle(theta)*speed
            if c==2:vel.y-=.4
            if c==1:vel.x*=.52
            particles.append([q,c,vel,0.0,ui_rng.randf_range(.27,.53),ui_rng.randf_range(.55,1.34),theta])
    for i in event.damage:
        if state.tiles[i]!=6 and state.goals.get(7,0)>0:flights.append([point(i),7,0.0])

func _process(dt):
    if not layout_ready or modal!="":return
    idle+=dt
    var redraw=false
    if intro<1:
        intro+=dt*1.52
        redraw=true
    if notice>0:
        notice-=dt
        redraw=true
    if event.size():
        anim+=dt
        if anim>=length:
            if event.kind=="fall" and event.paths.size():score.sound("settle",1+.03*timeline.size(),-4)
            if event.kind=="flight":
                score.sound("strike",1.0,-1.)
                score.pulse(18)
            state=event.state
            advance()
        redraw=true
    if practice and tutorial_step<2 and event.is_empty() and picked<0 and selection<0 and pointer<0:
        hint=Vector2i(36,50) if tutorial_step==0 else Vector2i(64,50)
        redraw=true
    elif idle>6 and event.is_empty() and picked<0 and selection<0 and modal=="" and pointer<0:
        if hint.x<0:
            var possible=model.moves()
            var high=-1
            for m in possible:
                var priority=4 if model.square_move(m.x,m.y) else 0
                for i in [m.x,m.y]:
                    if model.board[i]>=10:priority+=3
                    if model.goals.get(model.color_at(i),0)>0:priority+=1
                if priority>high:
                    high=priority
                    hint=m
        if fmod(idle-6,4)<1.76:redraw=true
    if particles.size()+flights.size()+pulses.size()>0:
        redraw=true
        for i in range(particles.size()-1,-1,-1):
            particles[i][3]+=dt
            if particles[i][3]>=particles[i][4]:particles.remove_at(i)
        for i in range(flights.size()-1,-1,-1):
            flights[i][2]+=dt*2.7
            if flights[i][2]>=1:
                pulses[flights[i][1]]=.22
                flights.remove_at(i)
        for key in pulses.keys():
            pulses[key]-=dt
            if pulses[key]<=0:pulses.erase(key)
    if redraw:queue_redraw()

# Drawing primitives. Text anchors are optical centres.
func box(p:Vector2,s:Vector2)->Rect2:return Rect2(p-s*.5,s)
func square(p:Vector2,s:float)->Rect2:return box(p,Vector2.ONE*s)
func tint(c:Color,a:float):return Color(c,a)
func seg(a,b,c,width=1.6):draw_line(a,b,c,width,true)
func dot(p,r,c):draw_circle(p,r,c,true,-1,true)
func ring(p,r,c,width=1.6):draw_arc(p,r,0,TAU,92,c,width,true)
func label(text,p,size,col=FG,tracking=0.0,alignment=0):
    var s=str(text)
    var fs=int(size)
    var w=FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
    var anchor=p+Vector2(0,(FACE.get_ascent(fs)-FACE.get_descent(fs))*.5-1)
    if tracking==0:
        draw_string(FACE,(anchor-Vector2(w*(alignment+1)*.5,0)).round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,col)
        return
    var widths=[]
    w=-tracking
    for ch in s:
        var cw=FACE.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
        widths.append(cw)
        w+=cw+tracking
    anchor.x-=w*(alignment+1)*.5
    for i in s.length():
        draw_string(FACE,anchor.round(),s[i],HORIZONTAL_ALIGNMENT_LEFT,-1,fs,col)
        anchor.x+=widths[i]+tracking

var styles={}
func panel(rect,color,radius=14,edge=Color.TRANSPARENT,stroke=1):
    var key=str(color)+str(radius)+str(edge)+str(stroke)
    if not styles.has(key):
        var style=StyleBoxFlat.new()
        style.bg_color=color
        style.corner_detail=8
        style.set_corner_radius_all(int(radius))
        if edge.a>0:
            style.border_color=edge
            style.set_border_width_all(stroke)
        styles[key]=style
    draw_style_box(styles[key],rect)

func tool_icon(i,p,s,a=1.0):
    draw_texture_rect_region(TOOLS,square(p,s),Rect2(256*i,0,256,256),tint(Color.WHITE,a))

func star(p,r,c):
    if r<.75:return
    draw_set_transform(p,0.,Vector2.ONE*r)
    draw_colored_polygon(PackedVector2Array([Vector2.RIGHT,Vector2(.19,.19),Vector2.DOWN,Vector2(-.19,.19),Vector2.LEFT,Vector2(-.19,-.19),Vector2.UP,Vector2(.19,-.19)]),c)
    draw_set_transform(Vector2.ZERO)

func rock_lines(p,s,cracked):
    var c=Color("#b7c8de")
    var points=[Vector2(-.34,-.29),Vector2(-.04,-.11),Vector2(.035,.035),Vector2(.27,.18),Vector2(.38,.31)]
    for i in range(1,points.size()):
        seg(p+s*points[i-1],p+s*points[i],tint(c,.88 if cracked else .29),2.6 if cracked else 1.55)
    if cracked:
        seg(p+s*points[2],p+Vector2(-.17,.37)*s,GOLD,2.1)
        seg(p+s*points[2],p+Vector2(.28,-.35)*s,GOLD,2.1)
    else:
        for dx in [-.05,.05]:dot(p+Vector2(dx,.30)*s,.026*s,GOLD)

func crystal(p,s):
    var c=Color("#b5e8ff")
    var pts=PackedVector2Array()
    for i in 8:pts.append(p+Vector2.from_angle(PI*(i+.5)/4)*s*.496)
    draw_colored_polygon(pts,tint(c,.157))
    pts.append(pts[0])
    draw_polyline(pts,tint(c,.87),s*.034,true)
    for j in [1,3,5,7]:seg(pts[j-1],pts[(j+1)%8],tint(c,.72),2)
    seg(pts[4],pts[6],tint(Color.WHITE,.74),s*.038)

func tile(v,p,s,alpha=1.0,hp=0,proportion=Vector2.ONE):
    if v<0 or s<1 or alpha<=.001:return
    if v==7:
        crystal(p,s*.89)
        star(p,s*.23,PALETTE[7])
        return
    var c=v%10
    var z=v/10
    if v>=Board.PLANE:
        ring(p,s*.46,tint(PALETTE[c],alpha*.54),2.35)
        draw_texture_rect_region(PLANES,box(p,proportion*s*.95),Rect2(c*256,0,256,256),tint(Color.WHITE,alpha))
        if hp>0:crystal(p,s)
        return
    var size=s*[.95,.953,.965,.972,.965,.946,.985][c]
    var cut=Rect2((c%4)*192,(c/4)*192,192,192)
    if z>0:
        ring(p,size*.482,tint(PALETTE[c],alpha*.85),3)
        size*=.8
    draw_texture_rect_region(CUTS,box(p,proportion*size),cut,tint(Color.WHITE,alpha))
    if v==6:rock_lines(p,s,hp==1)
    elif hp>0:crystal(p,s)
    if z==1 or z==2:
        var d=Vector2.RIGHT if z==1 else Vector2.DOWN
        for signum in [-1,1]:
            var end=p+d*s*.48*signum
            for k in [-1,1]:seg(end,end-d*s*.092*signum+d.orthogonal()*s*.085*k,FG,s*.036)
        seg(p-s*d*.40,p+s*d*.40,tint(FG,.88),s*.035)
    elif z==3:
        star(p,s*.35,FG)
        star(p,s*.16,GOLD)
    elif z==4:
        for j in 6:dot(p+Vector2.from_angle(float(j)/6*TAU)*s*.40,s*.065,PALETTE[j])
        star(p,s*.32,Color.WHITE)

func hud():
    var start_x=maxf(safe.position.x+54,field.position.x-318)
    var end_x=minf(safe.end.x-66,field.end.x+318)
    draw_texture_rect(MARK,square(Vector2(start_x+22,top),86),false)
    label("AETHER",Vector2(start_x+74,top),37,FG,8,-1)
    if notice>0:
        label(message,Vector2(center.x,top),29,FG)
    elif picked>=0:
        label(TOOLTITLES[picked]+"   /   "+TOOLINFO[picked],Vector2(center.x,top),29,GOLD)
    elif practice:
        var tip="Тренировка   /   прогресс не сохраняется"
        if event.is_empty() and tutorial_step==0:tip="Сдвинь выделенный рубин вниз"
        elif event.is_empty() and tutorial_step==1:tip="Сдвинь самолётик вверх"
        label(tip,Vector2(center.x,top),32,GOLD)
    else:
        var mid=Vector2(center.x,top)
        label("GENESIS",mid+Vector2(-62,0),25,MUTED,5)
        seg(mid+Vector2(29,12),mid+Vector2(38,-12),GOLD,2)
        label(l10n_level,mid+Vector2(95,0),30,FG,3)
    var pause=Vector2(end_x,top)
    actions.pause=square(pause,100)
    for dx in [-8,8]:
        var p=pause+Vector2(dx,0)
        seg(p-Vector2(0,14),p+Vector2(0,14),GOLD if press_button=="pause" else FG,5)
    var help=pause-Vector2(106,0)
    actions.help=square(help,98)
    ring(help,19,MUTED,2)
    label("?",help,27,FG)
    var h=field.size.y
    var m=Vector2(left,field.position.y+h*.177)
    var rr=minf(h*.144,minf(side*.374,119.))
    var frac=float(state.turns)/model.total
    var ink=GOLD if state.turns>4 else PALETTE[0]
    ring(m,rr,tint(MUTED,.19),2)
    if frac>.0:
        draw_arc(m,rr,-PI*.5,TAU*frac-PI*.5,110,ink,3.8,true)
        dot(m+Vector2.from_angle(TAU*frac-PI*.5)*rr,5,ink)
    for i in model.total:
        var u=Vector2.from_angle(TAU*i/model.total-PI*.5)
        seg(m+u*(rr-12),m+u*(rr-7),tint(ink,.55 if float(i)/model.total<frac else .12),1.6)
    label(state.turns,m-Vector2(0,rr*.117),rr*.83,FG)
    label("ХОДЫ",m+Vector2(1,rr*.436),clampf(rr*.23,19,24),MUTED,2.6)
    label("ЦЕЛИ",Vector2(left,field.position.y+.422*h),23,MUTED,4)
    for key in goal_pos:
        var p=goal_pos[key]
        var remaining=state.goals[key]
        var w=minf(h*.102,80)+pulses.get(key,0.)*32.
        tile(key,p,w,1. if remaining>0 else .57,2 if key==6 else 0)
        var q=p+Vector2(85,0)
        if remaining:label(remaining,q,42,FG)
        else:
            seg(q+Vector2(-15,0),q+Vector2(-5,10),GOLD,4)
            seg(q+Vector2(-5,10),q+Vector2(17,-13),GOLD,4)
    label("АРТЕФАКТЫ",Vector2(right,field.position.y+.036*h),21,MUTED,2.6)
    for i in 4:
        var p=tool_pos[i]
        var r=minf(66,h*.085)
        var active=picked==i
        var charged=state.charges[i]>0
        var key="tool"+str(i)
        actions[key]=box(p,Vector2(maxf(r*2.35,145.),h*.212))
        dot(p,r+2,Color("#10131a"))
        dot(p,r,Color("#37332f") if active else Color("#232730"))
        ring(p,r,GOLD if active else Color("#4b505b"),3.2 if active else 1.7)
        draw_arc(p,r-2,PI*1.03,PI*1.77,42,tint(FG,.22),1.45,true)
        tool_icon(i,p,r*(1.34 if press_button==key else 1.54),1. if charged else .24)
        var badge=p+Vector2(.71,.71)*r
        dot(badge,22,Color("#151820"))
        dot(badge,18.5,GOLD if charged else Color("#383b41"))
        label(int(charged),badge,25,Color("#151820") if charged else MUTED)

func draw_field():
    var t=clampf(anim/maxf(.001,length),0,1)
    var kind=event.get("kind","")
    var snap=event.state if kind=="fall" or kind=="cast" or (kind=="mix" and t>.5) else state
    var lift=0.0
    if practice and tutorial_step<2 and hint.x>=0 and event.is_empty():
        lift=.66+.32*sin(idle*5.)
    elif idle>=6 and hint.x>=0 and event.is_empty():
        var k=fmod(idle-6,4)
        if k<1.6:lift=pow(sin(k*PI/1.6),2)
    var hover_points=[]
    if pointer>=0 and picked>=0 and hover>=0 and start>=0:
        hover_points=model.area(hover,[5,3,4,6][picked],model.color_at(hover))
    var drift=[]
    for i in model.n:
        if snap.tiles[i]==-2:continue
        var p=point(i)
        var q=model.pos(i)
        var odd=(q.x+q.y)%2
        var selected=selection==i or (pointer!=-1 and start==i and not dragged and event.is_empty())
        var bg=Color("#303641") if odd==0 else Color("#292f39")
        if selected:bg=Color("#594f43")
        elif hover_points.has(i):bg=Color("#52483b")
        var rect=square(p,cell-2.6)
        panel(rect,bg,cell*.113)
        if selected:panel(rect,Color.TRANSPARENT,cell*.113,GOLD,3)
        if practice and tutorial_step<2 and lift>.03 and hint.x==i:
            panel(rect,Color.TRANSPARENT,cell*.113,tint(GOLD,lift),4)
        elif lift>.03 and (hint.x==i or hint.y==i):
            draw_arc(p,cell*.443,0,TAU,52,tint(GOLD,lift*.86),2,true)
        var v=snap.tiles[i]
        var z=.939
        var alpha=1.
        var squash=Vector2.ONE
        if intro<1:
            var a=clampf((intro-q.x*.017-q.y*.035)*2.1,0,1)
            z*=1-pow(1-a,3)+sin(PI*a)*.063
            alpha=a
            p.y-=(1-a)*.32*cell
        if kind in ["swap","reject"] and (event.a==i or event.b==i):
            var f=smoothstep(0,1,t) if kind=="swap" else sin(PI*t)*.72
            var dest=point(event.b if i==event.a else event.a)
            p=p.lerp(dest,f)+(dest-p).orthogonal()*(sin(t*PI)*.105)
            z*=1+(.085 if i==event.a else -.076)*sin(t*PI)
        elif kind=="break" and event.hit.has(i) and v>=Board.PLANE:
            z*=1+.17*sin(t*PI)
            alpha=1.-smoothstep(.75,1.,t)*.18
        elif kind=="break" and event.hit.has(i):
            z*=maxf(0,1+.12*sin(2*t*PI)-pow(t,2))
            alpha=1-smoothstep(.35,.99,t)
        elif kind=="break" and event.damage.has(i):
            p.x+=sin(t*TAU*2.5)*cell*.043*(1-t)
        elif kind=="fall" and event.paths.has(i):
            var path=event.paths[i]
            var dist=q.y-path[0]
            var u=clampf(t*length/(.155+.082*sqrt(float(dist)))/(.65 if event.fast else 1.),0,1)
            var run=clampf(u/.78,0,1)
            var rise=dist*(1-pow(run,1.82))
            if path[1]:
                alpha=smoothstep(0.,.66,1+q.y-rise)
                var entry=q.y
                while entry>0 and snap.hp[model.at(q.x,entry-1)]==0:entry-=1
                alpha*=smoothstep(-.5,.4,q.y-rise-entry)
            p.y-=rise*cell
            var bend=sin(clampf((u-.78)/.22,0,1)*PI)
            squash=Vector2(1+.077*bend,1-.10*bend+.035*sin(run*PI))
            p.y+=bend*cell*.039
        elif kind=="mix":
            z*=absf(cos(t*PI))
        elif kind=="cast" and event.target==i:
            z*=1+sin(t*PI)*.23
        elif selected:z*=1.108
        elif lift>0 and (hint.x==i or hint.y==i):
            p+=(point(hint.y if i==hint.x else hint.x)-p)*.072*lift
            z*=1+.067*lift
        if v>=0 and alpha>0.001:
            drift.append([v,p,z*cell,alpha,snap.hp[i],squash])
    for entry in drift:
        draw_texture_rect(SHADOW,square(entry[1]+Vector2(0,cell*.093),entry[2]*1.18),false,tint(Color.WHITE,.89*entry[3]))
    for entry in drift:tile(entry[0],entry[1],entry[2],entry[3],entry[4],entry[5])
    if selection>=0 and event.is_empty():
        star(point(selection)+Vector2(-.185,-.275)*cell,cell*.095,FG)
    if kind=="break":
        for i in event.hit:
            var c=PALETTE[state.tiles[i]%10]
            var p=point(i)
            if event.hit.size()<48:
                var pulse=sin(t*PI)
                dot(p,cell*(.23+.25*t),tint(c,pulse*.20))
                ring(p,cell*(.23+t*.45),tint(c,(1.-t)*.85),2.)
                star(p,cell*pulse*(.40 if state.tiles[i]%10==3 else .22),tint(FG,pulse*.89))
            if event.create.has(i):tile(event.create[i],p,cell*smoothstep(.35,1,t))
        for beam in event.lines:
            var source=point(beam[0])
            var k=beam[1]
            if k==Board.LAUNCH:
                ring(source,cell*(.27+1.1*t),tint(PALETTE[state.tiles[beam[0]]%10],.82*(1.-t)),4)
            elif k==3 or k==8 or k==9:
                ring(source,cell*(2.45 if k==3 else 4.2)*t,tint(GOLD,1-t),6)
            elif k==4:
                for i in event.hit:seg(source,point(i),tint(GOLD,.53*(1-t)),2.)
            else:
                for axis in [Vector2.RIGHT,Vector2.DOWN,Vector2(1,1),Vector2(1,-1)]:
                    if (axis.y!=0 and k==1) or (axis.x!=0 and k==2) or (axis.length()>1 and k!=6):continue
                    for direction in [-1,1]:
                        var u=axis*direction
                        var extent=field.size.x
                        if u.x:extent=minf(extent,field.end.x-source.x if u.x>0 else source.x-field.position.x)
                        if u.y:extent=minf(extent,field.end.y-source.y if u.y>0 else source.y-field.position.y)
                        var to=source+u*extent*minf(1,3.6*t)
                        seg(source,to,tint(GOLD,.28*(1-t)),cell*.16)
                        seg(source,to,tint(FG,.95*(1-t)),3.6)

# Curved flight, projected bank and a short tapered wake. Position is rebuilt
# from board coordinates so a resize during a flight keeps the landing exact.
func draw_planes():
    var t=clampf(anim/length,0.,1.)
    var u=t*t*(1.55-.55*t)
    for jet in event.jets:
        var a=point(jet[0])
        var b=point(jet[1])
        var delta=b-a
        var control=(a+b)*.5
        var normal=delta.normalized().orthogonal()
        if normal.y>0:normal=-normal
        if absf(normal.y)<.22 and normal.x*(center.x-control.x)<0:normal=-normal
        control+=normal*cell*clampf(delta.length()/cell*.42,1.35,3.8)
        control=control.clamp(field.position+Vector2.ONE*cell*.32,field.end-Vector2.ONE*cell*.32)
        var p=a.bezier_interpolate(a.lerp(control,.72),b.lerp(control,.72),b,u)
        var tangent=a.bezier_derivative(a.lerp(control,.72),b.lerp(control,.72),b,u)
        var turn=lerp_angle(0,tangent.angle()+PI*.25,smoothstep(0,.27,t))
        var altitude=sin(PI*t)
        var z=cell*(.91+.48*altitude-.28*smoothstep(.86,1,t))
        var ink=PALETTE[jet[2]]
        var focus=smoothstep(.24,.91,t)
        ring(b,cell*(.64-.19*focus),tint(ink,focus*.9),3.)
        var tail=p
        for k in range(1,15):
            var q=k/14.
            var sample_at=maxf(0.,u-q*minf(.44,cell*2.7/delta.length()))
            var after=a.bezier_interpolate(a.lerp(control,.72),b.lerp(control,.72),b,sample_at)
            if tail.distance_squared_to(after)>.04:
                seg(tail,after,tint(ink,(1.-q)*.54),cell*.092*(1.-q)+.7)
                seg(tail,after,tint(FG,(1.-q)*.86),cell*.028*(1.-q)+.6)
            tail=after
        draw_texture_rect(SHADOW,square(p+Vector2(.16,.42)*cell*altitude,z*1.27),false,tint(Color.WHITE,.8))
        draw_set_transform(p,turn,Vector2.ONE)
        draw_texture_rect_region(PLANES,box(Vector2.ZERO,Vector2(z,z*(1.-.19*sin(t*TAU)))),Rect2(256*jet[2],0,256,256))
        draw_set_transform(Vector2.ZERO)
        star(p+Vector2.from_angle(turn-PI*.25)*z*.53,z*.108*altitude,FG)

func draw_particles():
    for entry in particles:
        var c=entry[1]
        var t=entry[3]/entry[4]
        var v=entry[2]
        var p=entry[0]+(v*(1-pow(1-t,2))*.73+Vector2.DOWN*(.76 if c!=4 and c!=5 else -.3)*t*t)*cell
        var r=cell*(.067 if c!=4 else .037)*entry[5]*(1-t)
        if r<.81:continue
        var ink=tint(PALETTE[c].lerp(Color.WHITE,.25),1-t*t)
        if c==0 or c==6 or c==1:
            draw_set_transform(p,entry[6]+t*4,Vector2.ONE*r)
            draw_colored_polygon(PackedVector2Array([Vector2.LEFT,Vector2(0,-.52),Vector2(1.7,0),Vector2(0,.52)]),ink)
            draw_colored_polygon(PackedVector2Array([Vector2.LEFT,Vector2(0,-.52),Vector2(1.7,0)]),tint(FG,.56*ink.a))
            draw_set_transform(Vector2.ZERO)
        elif c==3 or c==5:star(p,r*1.6,ink)
        elif c==2:
            dot(p,r,ink)
            dot(p-Vector2(.24,.27)*r,r*.38,tint(Color.WHITE,ink.a))
        else:dot(p,r*.86,ink)
    for f in flights:
        var t=clampf(f[2],0,1)
        var p=f[0].lerp(goal_pos[f[1]],smoothstep(0,1,t))
        p.y-=sin(t*PI)*cell
        dot(p,cell*.091,PALETTE[f[1]])
        dot(p,cell*.04,FG)

func button(id,title,p,w,h=82,primary=false):
    var rect=box(p,Vector2(w,h))
    actions[id]=rect
    var tone=Color("#303641") if press_button!=id else Color("#49505d")
    if primary:tone=Color("#e4caa6") if press_button!=id else Color("#c0a682")
    panel(rect,tone,19)
    label(title,p,31,Color("#191c24") if primary else FG)

func pill(id,text,p,enabled):
    actions[id]=box(p,Vector2(380,84))
    var c=GOLD if enabled else MUTED
    label(text,p-Vector2(154,0),30,c,0,-1)
    var q=p+Vector2(119,0)
    panel(box(q,Vector2(77,42)),Color("#baa27d") if enabled else Color("#444954"),21)
    dot(q+Vector2(17 if enabled else -17,0),16,FG)

func popup():
    actions.clear()
    draw_rect(Rect2(Vector2.ZERO,view),Color(0.026,0.038,0.065,.81))
    var height=702 if modal in ["pause","help","rules","credits"] else 530
    var width=1140 if modal in ["help","rules","credits"] else 926
    var mid=center
    var r=box(mid,Vector2(width,height))
    panel(r,Color("#1c2029"),40,Color("#393e48"),2)
    var x=mid.x
    var y=r.position.y
    var close=Vector2(r.end.x-65,y+63)
    if modal!="win" and modal!="loss":
        actions.cancel=square(close,110)
        for s in [-1,1]:
            var u=Vector2(14,14*s)
            seg(close-u,close+u,MUTED,3.8)
    if modal=="pause":
        label("GENESIS   /   "+l10n_level,Vector2(x,y+68),24,GOLD,4)
        label("Пауза",Vector2(x,y+137),58,FG)
        pill("sound","Звук",Vector2(x-196,y+249),score.enabled)
        pill("music","Музыка",Vector2(x+196,y+249),score.ambience)
        pill("vibe","Вибрация",Vector2(x-196,y+340),score.haptic)
        pill("speed","Быстрый режим",Vector2(x+196,y+340),quick)
        button("help","Как играть",Vector2(x-196,y+461),368)
        button("reset","Начать заново",Vector2(x+196,y+461),368)
        button("resume","Продолжить",Vector2(x,y+564),761,88,true)
        actions.credits=box(Vector2(x,y+651),Vector2(415,74))
        label("AETHER    0.3   /   Об игре",Vector2(x,y+651),23,MUTED,1)
    elif modal=="help":
        label("Как играть",Vector2(x,y+69),47)
        for k in 5:
            var p=Vector2(x-445,y+157+86*k)
            var content=["Проведи по камню или коснись двух соседей.","Собери три в ряд. Слева видно, сколько ещё нужно собрать.","Четыре в ряд создают комету, пять — философский камень.","Пересечение даёт сверхновую. Соединяй усилители в пары.","Квадрат 2×2 даёт самолётик. Сдвинь его для взлёта."][k]
            if k==0:
                seg(p-Vector2(28,0),p+Vector2(28,0),GOLD,3)
                for s in [-1,1]:seg(p+Vector2(28,0),p+Vector2(12,14*s),GOLD,3)
            elif k==1:
                for m in [-1,0,1]:tile(0,p+Vector2(28*m,0),32)
            elif k==2:tile(44,p,74)
            elif k==3:tile(33,p,74)
            else:tile(50,p,74)
            label(content,p+Vector2(76,-17 if k==4 else 0),28,FG,0,-1)
            if k==4:label("Он взорвёт соседей и полетит к камню своего цвета.",p+Vector2(76,19),25,MUTED,0,-1)
        button("cancel","Назад" if before_help=="pause" else "К игре",Vector2(x-259,y+608),437)
        button("rules","Артефакты и преграды",Vector2(x+214,y+608),460,82,true)
    elif modal=="rules":
        label("Артефакты и преграды",Vector2(x,y+68),45)
        label("Выбери артефакт справа и коснись цели. По одному заряду на уровень.",Vector2(x,y+136),26,MUTED)
        for k in 4:
            var p=Vector2(x-461,y+209+71*k)
            tool_icon(k,p,62)
            label(TOOLTITLES[k],p+Vector2(68,0),26,GOLD,0,-1)
            label(TOOLINFO[k],p+Vector2(330,0),26,FG,0,-1)
        tile(6,Vector2(x-462,y+515),70,1,2)
        tile(7,Vector2(x+5,y+515),70)
        label("Два удара рядом",Vector2(x-397,y+515),28,FG,0,-1)
        label("Одна реакция рядом",Vector2(x+65,y+515),28,FG,0,-1)
        button("basics","Назад",Vector2(x-245,y+617),455)
        button("cancel","Понятно",Vector2(x+245,y+617),455,82,true)
    elif modal=="credits":
        draw_texture_rect(MARK,square(Vector2(x,y+125),176),false)
        label("AETHER",Vector2(x,y+242),61,FG,12)
        label("GENESIS   /   0.3.0",Vector2(x,y+328),26,GOLD,4)
        label("The Art of Transformation",Vector2(x,y+405),33)
        label("Godot Engine  •  Blender Cycles  •  Manrope",Vector2(x,y+468),26,MUTED)
        button("cancel","Назад",Vector2(x,y+600),450,85,true)
    elif modal=="retry":
        label("Начать уровень заново?",mid-Vector2(0,104),51)
        label("Вернутся все ходы и заряды артефактов.",mid,32,MUTED)
        button("cancel","Отмена",mid+Vector2(-195,135),350)
        button("retry","Начать заново",mid+Vector2(195,135),350,84,true)
    else:
        var win=modal=="win"
        label("GENESIS   /   "+l10n_level,Vector2(x,y+69),24,GOLD,4)
        label("Уровень пройден" if win else "Ходы закончились",Vector2(x,y+158),59)
        var k=0
        for key in state.goals:
            var p=Vector2(x-228+k*180,y+272)
            tile(key,p,88,1.,2 if key==6 else 0)
            if state.goals[key]==0:
                seg(p+Vector2(48,0),p+Vector2(60,12),GOLD,4)
                seg(p+Vector2(60,12),p+Vector2(83,-15),GOLD,4)
            else:label(state.goals[key],p+Vector2(76,0),39)
            k+=1
        if win:
            button("retry","Повторить",Vector2(x-231,y+410),290)
            button("next","Уровень %03d"%(model.stage+1),Vector2(x+155,y+410),439,90,true)
        else:button("retry","Ещё раз",Vector2(x,y+410),524,92,true)

func _draw():
    if not layout_ready:return
    actions.clear()
    draw_texture_rect(SKY,Rect2(Vector2.ZERO,view),false)
    hud()
    draw_field()
    draw_particles()
    if event.get("kind","")=="flight":draw_planes()
    if modal!="":popup()
