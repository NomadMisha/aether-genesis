extends SceneTree
const Board=preload("res://scripts/board.gd")
var checks=0
var failures=0

func check(truth,label):
    checks+=1
    if not truth:
        push_error("Failed "+str(label))
        failures+=1

func stable(b):
    check(b.matches().is_empty(),"unresolved run")
    check(not b.board.has(-1),"vacancy")
    check(b.won() or b.turns==0 or not b.moves(true).is_empty(),"softlock")
    check(b.board.count(6)==b.goals.get(6,0),"rock count")
    var ice=0
    for i in b.n:
        if b.armor[i] and b.board[i]!=6:ice+=1
    check(ice==b.goals.get(7,0),"shell count")

func points(base,next):
    var value=0.
    for key in base.goals:
        value+=(base.goals[key]-next.goals[key])*(6. if key>5 else 1.)
    for i in base.n:
        value+=2.0*(base.armor[i]-next.armor[i])
        if next.board[i]>=10:value+=.9 if next.board[i]<30 else 1.8
    return value

func play(b,pair):
    if pair[0]<0:return b.cast(-pair[0]-1,pair[1])
    return b.play(pair[0],pair[1])

func choose(b,trials,tools):
    var test=Board.new()
    var state=b.save_state()
    test.recording=false
    var top=-100.
    var chosen=[]
    for p in trials:
        test.load_state(state)
        if not play(test,p):continue
        var s=points(b,test)
        if s>top:
            top=s
            chosen=p
        if test.won():break
    if not tools and b.turns>1:return chosen
    if tools or top==0 or b.turns==1:
        var opts=[]
        for tool in 4:
            if not b.charges[tool]:continue
            var colors=[]
            for i in b.n:
                if b.board[i]<0:continue
                if tool==2:
                    if b.color_at(i)<0 or b.color_at(i) in colors:continue
                    colors.append(b.color_at(i))
                elif i%2!=0 and not b.armor[i]:continue
                opts.append([-tool-1,i])
        for p in opts:
            test.load_state(state)
            if not play(test,p):continue
            var s=points(b,test)
            if test.won():return p
            if s>top:
                top=s
                chosen=p
    return chosen

func regression():
    var b=Board.new()
    for dims in [Vector2i(5,5),Vector2i(8,8),Vector2i(12,8),Vector2i(14,8),Vector2i(16,9)]:
        for i in range(1,31):
            b.generate(i,dims.x,dims.y,80066+i)
            stable(b)
            for t in 4:
                if b.won():break
                var turns=b.turns
                check(b.cast(t,b.moves()[0].x)>0,"cast")
                check(b.charges[t]==0 and b.turns==turns,"charge cost")
                stable(b)
    b.generate(1)
    for i in b.n-1:
        if not b.legal(i,i+1):
            var before=b.save_state()
            check(b.play(i,i+1)==0 and b.save_state()==before,"invalid swap")
            break
    for x in [10,20,30,40,50]:
        for y in [0,10,20,30,40,50]:
            b.generate(1)
            b.board[48]=x+1
            b.board[49]=y+2
            check(b.play(48,49)>0,"special swap")
            stable(b)
    b.generate(1,5,5)
    for i in 25:b.board[i]=(i%5+i/5)%5
    check(b.moves().is_empty(),"dead board")
    b.ensure_moves()
    stable(b)

func _init():
    regression()
    var cleared=0
    var used=0
    var actions=0
    var book=[]
    for level in range(1,121):
        var b=Board.new()
        b.recording=false
        b.generate(level)
        stable(b)
        var path=[]
        while b.turns>0 and not b.won() and path.size()<b.total+4:
            var trials=[]
            for pair in b.moves():trials.append([pair.x,pair.y])
            var m=choose(b,trials,b.turns<=3)
            if m.is_empty() or not play(b,m):break
            path.append(m)
        var replay=Board.new()
        replay.generate(level)
        for m in path:
            var d=play(replay,m)
            check(d>0 and d<80,"action")
            actions+=1
            stable(replay)
        if replay.won() and replay.save_state()==b.save_state():
            book.append({"stage":level,"seed":b.level_seed,"left":b.turns,"actions":path})
            cleared+=1
            used+=path.size()-(b.total-b.turns)
        else:print("Unresolved ",level)
        if level%10==0:print(level," replayed, ",cleared," solved")
    print("Replayed ",cleared," of 120. Explicit casts ",used,". Actions ",actions)
    print("Assertions ",checks,". Failures ",failures)
    var path=OS.get_environment("WITNESS")
    if path:
        var out=FileAccess.open(path,FileAccess.WRITE)
        out.store_string(JSON.stringify(book))
    quit(0 if cleared==120 and failures==0 else 1)
