extends SceneTree
const Board = preload("res://scripts/board.gd")
var checks=0
var failures=0

func check(ok:bool, what:String):
    checks+=1
    if not ok:
        push_error(what)
        failures+=1

func grid(colors=6):
    var m=Board.new()
    m.generate(1,8,6)
    for i in m.n:
        m.board[i]=(m.pos(i).x+2*m.pos(i).y)%colors
    return m

func flights(m):
    return m.events.filter(func(e):return e.kind=="flight")

func _init():
    var m=Board.new()
    m.generate(1)
    var t=m.turns
    check(m.legal(36,50) and m.legal(50,36) and m.square_move(36,50),"Square-only move, both directions")
    check(m.play(36,50)>0 and m.turns==t-1 and m.board[64]==Board.PLANE,"Fold and settle on level 1")
    check(m.goals[0]==12 and flights(m).is_empty(),"First four rubies count once, no early launch")
    var r=Board.new()
    r.load_state(m.save_state())
    check(r.play(64,50)>0 and r.turns==t-2,"Launch after save")
    var f=flights(r)
    check(f.size()==1 and f[0].jets==[[50,99,0]],"Single ruby target on level 1")
    if not f.is_empty():
        var step=r.events.find(f[0])
        check(r.events[step-1].kind=="break" and r.events[step+1].kind=="break","Freeze gravity for impact")
        for i in [36,49,50,51,64]:
            check(f[0].state.tiles[i]==Board.EMPTY,"Plus-shaped blast")
        check(f[0].state.tiles[99]==0 and r.events[step+1].state.tiles[99]==Board.EMPTY,"Impact removes distant ruby")
    m.play(64,50)
    check(m.save_state()==r.save_state() and m.matches().is_empty(),"Reproducible state after cascade")
    for color in 6:
        m=grid()
        for i in [18,19,26,27]:m.board[i]=color
        check(m.square_at(18) and m.in_square(27),"Detect colour "+str(color))
        m.break_wave([[18,19,26,27]],[],[19],[],0)
        check(m.events[0].create=={19:Board.PLANE+color},"Colour and preferred pivot")
        m=grid()
        m.board[11]=Board.PLANE+color
        m.break_wave([],[11],[],[],0)
        f=flights(m)
        check(f.size()==1 and f[0].jets.size()==1 and f[0].jets[0][2]==color and f[0].state.tiles[f[0].jets[0][1]]==color,"Own colour only")
    m=grid()
    for i in [7,8,15,16]:m.board[i]=1
    check(not m.square_at(7),"No wrapping at the right edge")
    for i in [18,19,26]:m.board[i]=2
    for v in [Board.VOID,Board.EMPTY,Board.ROCK,1]:
        m.board[27]=v
        check(not m.square_at(18),"Reject incomplete square")
    m=grid()
    for i in m.n:m.board[i]%=3
    for i in [9,10,11,17,18,19]:m.board[i]=3
    m.break_wave(m.matches(),[],[],[],0)
    check(m.events[0].create.size()==1 and m.events[0].create.values()[0]==Board.PLANE+3,"One plane for two overlapping squares")
    m=grid(5)
    m.board[9]=Board.PLANE+5
    m.break_wave([],[9],[],[],0)
    check(flights(m).is_empty() and m.events[0].hit.size()==5,"No off-colour hit when last colour launches")
    m=grid()
    for i in [9,10]:m.board[i]=Board.PLANE+1
    m.break_wave([],[9],[],[],0)
    f=flights(m)
    check(f.size()==1 and f[0].jets.size()==2 and f[0].jets[0][1]!=f[0].jets[1][1],"Local chain, two distinct destinations")
    m=grid()
    for i in [9,36]:m.board[i]=Board.PLANE+2
    m.break_wave([],[9],[],[],0)
    f=flights(m)
    check(f.size()==2 and f[0].jets[0][1]==36 and f[1].jets[0][0]==36,"Remote chain launches second plane")
    m=grid()
    m.board[9]=Board.PLANE+1
    m.board[35]=1
    m.armor[35]=1
    m.break_wave([],[9],[],[],0)
    check(flights(m)[0].jets[0][1]==35 and m.armor[35]==0,"Prioritise a frozen same-colour tile")
    print("Flight checks ",checks,". Failures ",failures)
    quit(1 if failures>0 else 0)
