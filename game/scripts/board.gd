## Deterministic gameplay core. Snapshots animate only after a legal move commits.
extends RefCounted

const VOID=-2
const EMPTY=-1
const ROCK=6
const ICE=7
const H=10
const V=20
const NOVA=30
const STONE=40
const PLANE=50
# The board uses tens for specials. Effect 5 already means a cross on the whole board.
const LAUNCH=10
const LIMIT=80
var w:int
var h:int
var n:int
var stage:int
var level_seed:int
var turns:int
var total:int
var board:PackedInt32Array
var armor:PackedInt32Array
var goals:Dictionary
var targets:Dictionary
var charges:Array
var rng=RandomNumberGenerator.new()
var events:Array=[]
var recording=true
var reshuffles=0

func snapshot():
    return {"tiles":board.duplicate(),"hp":armor.duplicate(),"goals":goals.duplicate(),"turns":turns,"charges":charges.duplicate()}

func log_step(kind:String,data:Dictionary={}):
    if recording:
        data.kind=kind
        data.state=snapshot()
        events.append(data)

func save_state():
    var d=snapshot()
    d["squares"]=true
    d.merge({"stage":stage,"w":w,"h":h,"seed":level_seed,"state":rng.state,"total":total,"targets":targets.duplicate()})
    return d

func load_state(d):
    stage=d.stage
    w=d.w
    h=d.h
    n=w*h
    level_seed=d.seed
    rng.seed=level_seed
    rng.state=d.state
    turns=d.turns
    total=d.total
    board=d.tiles.duplicate()
    armor=d.hp.duplicate()
    goals=d.goals.duplicate()
    targets=d.targets.duplicate()
    charges=d.charges.duplicate()
    events.clear()

func at(x:int,y:int)->int:
    return y*w+x if x>=0 and x<w and y>=0 and y<h else -1

func pos(i:int)->Vector2i:
    return Vector2i(i%w,i/w)

func around(i:int):
    var p=pos(i)
    return [at(p.x-1,p.y),at(p.x+1,p.y),at(p.x,p.y-1),at(p.x,p.y+1)]

func shuffle(a):
    for j in range(a.size()-1,0,-1):
        var k=rng.randi_range(0,j)
        var x=a[j]
        a[j]=a[k]
        a[k]=x

func generate(level:int,width:int=14,height:int=8,custom_seed:int=0):
    stage=maxi(level,1)
    w=maxi(5,width)
    h=maxi(5,height)
    n=w*h
    events.clear()
    reshuffles=0
    level_seed=custom_seed if custom_seed!=0 else 714207+stage*104729
    rng.seed=level_seed
    board.resize(n)
    board.fill(EMPTY)
    armor.resize(n)
    armor.fill(0)
    var symmetry=(stage-1)%6
    var candidates=[]
    for i in n:
        var p=pos(i)
        var x=mini(p.x,w-1-p.x)
        var y=mini(p.y,h-1-p.y)
        if (symmetry==1 and x+y==0) or (symmetry==2 and x+y<2) or (symmetry==3 and x==w/2-1 and y==0) or (symmetry==4 and y==h/2-1 and x==0) or (symmetry==5 and x==0 and y!=1):
            board[i]=VOID
        elif x>=1 and y>=1 and p.x<w/2:
            candidates.append(i)
    var difficulty=mini(6,stage/4)
    var rocks=0 if stage==1 or stage%5==0 else mini(2+difficulty/2,candidates.size()/3)*2
    var ice=0 if stage<3 or stage%4==0 else mini(2+difficulty/3,candidates.size()/3)*2
    shuffle(candidates)
    for pair in (rocks+ice)/2:
        var i=candidates.pop_back()
        for a in [i,n-1-i]:
            if pair<rocks/2:
                board[a]=ROCK
                armor[a]=2
            else:armor[a]=1
    var colors=[0,1,2,3,4,5]
    shuffle(colors)
    goals={}
    if stage==1:goals={0:16,2:14,5:10}
    else:
        goals[colors[0]]=14+difficulty*2
        if rocks:goals[ROCK]=rocks
        if ice:goals[ICE]=ice
        while goals.size()<3:
            var idx=goals.size()
            goals[colors[idx]]=10+difficulty*2+idx
    targets=goals.duplicate()
    turns=22 if stage==1 else 23+rocks/2+ice/2-mini(difficulty,4)-stage%3
    total=turns
    charges=[1,1,1,1]
    fresh()
    ensure_moves()
    events.clear()

func color_at(i:int)->int:
    if i<0 or i>=n or board[i]<0 or board[i]==ROCK:return -1
    return board[i]%10

func movable(i:int)->bool:
    return i>=0 and i<n and armor[i]==0 and board[i]>=0 and board[i]!=ROCK

func fresh():
    for i in n:
        if board[i]==VOID or board[i]==ROCK:continue
        var c=rng.randi_range(0,5)
        while (i%w>=2 and c==color_at(i-1) and c==color_at(i-2)) or (i>=2*w and c==color_at(i-w) and c==color_at(i-2*w)) or (i%w>0 and i>=w and c==color_at(i-1) and c==color_at(i-w) and c==color_at(i-w-1)):
            c=(c+1)%6
        board[i]=c

# Check an anchored 2x2. Never allow a row wrap, a hole or obsidian.
func square_at(i:int)->bool:
    if i<0 or i+w+1>=n or i%w==w-1:return false
    var c=color_at(i)
    return c>=0 and color_at(i+1)==c and color_at(i+w)==c and color_at(i+w+1)==c

func in_square(i:int)->bool:
    return square_at(i) or square_at(i-1) or square_at(i-w) or square_at(i-w-1)

func square_move(a:int,b:int)->bool:
    if board[a]>=H or board[b]>=H or board[a]==board[b]:return false
    exchange(a,b)
    var ok=in_square(a) or in_square(b)
    exchange(a,b)
    return ok

func run_at(i:int)->bool:
    var c=color_at(i)
    if c<0:return false
    var x=i%w
    return (x>0 and x<w-1 and color_at(i-1)==c and color_at(i+1)==c) or (x>=2 and color_at(i-1)==c and color_at(i-2)==c) or (x<w-2 and color_at(i+1)==c and color_at(i+2)==c) or (color_at(i-w)==c and color_at(i+w)==c) or (color_at(i-w)==c and color_at(i-2*w)==c) or (color_at(i+w)==c and color_at(i+2*w)==c)

func exchange(a:int,b:int):
    var t=board[a]
    board[a]=board[b]
    board[b]=t

func legal(a:int,b:int)->bool:
    if not movable(a) or not movable(b) or pos(a).distance_squared_to(pos(b))!=1:return false
    if board[a]>=H or board[b]>=H:return true
    if board[a]==board[b]:return false
    exchange(a,b)
    var ok=run_at(a) or run_at(b) or in_square(a) or in_square(b)
    exchange(a,b)
    return ok

func moves(first_only=false):
    var result=[]
    for i in n:
        if not movable(i):continue
        for j in [i+1,i+w]:
            if legal(i,j):
                result.append(Vector2i(i,j))
                if first_only:return result
    return result

func ensure_moves():
    if not moves(true).is_empty():return
    reshuffles+=1
    var spots=[]
    var vals=[]
    for i in n:
        if movable(i):
            spots.append(i)
            vals.append(board[i])
    for attempt in 24:
        shuffle(vals)
        for j in spots.size():board[spots[j]]=vals[j]
        if matches().is_empty() and not moves(true).is_empty():
            log_step("mix")
            return
    for attempt in 32:
        fresh()
        if not moves(true).is_empty():
            log_step("mix")
            return
    for i in spots:
        for j in around(i):
            if movable(j):
                board[i]=STONE+color_at(i)
                log_step("mix")
                return

func matches():
    var runs=[]
    for step in [1,w]:
        var outer=h if step==1 else w
        var inner=w if step==1 else h
        for j in outer:
            var start=j*w if step==1 else j
            var k=0
            while k<inner:
                var i=start+k*step
                var c=color_at(i)
                k+=1
                if c<0:continue
                var cells=[i]
                while k<inner and color_at(start+k*step)==c:
                    cells.append(start+k*step)
                    k+=1
                if cells.size()>=3:runs.append(cells)
    for i in n-w-1:
        if square_at(i):runs.append([i,i+1,i+w,i+w+1])
    return runs

func won():
    for key in goals:
        if goals[key]>0:return false
    return true

func mark(key):
    if goals.has(key):goals[key]=maxi(0,goals[key]-1)

func gravity():
    # Solid barriers split a column into independently replenished segments.
    var paths={}
    for x in w:
        var dest=[]
        var from=[]
        for y in range(h-1,-2,-1):
            var i=at(x,y)
            if i>=0 and board[i]==VOID:continue
            if i>=0 and armor[i]==0:
                dest.append(i)
                if board[i]>=0:from.append(i)
                continue
            for k in dest.size():
                var to=dest[k]
                if k<from.size():
                    var src=from[k]
                    board[to]=board[src]
                    if src!=to:paths[to]=[pos(src).y,false]
                else:
                    board[to]=rng.randi_range(0,5)
                    paths[to]=[y-(k-from.size()),true]
            dest=[]
            from=[]
    log_step("fall",{"paths":paths})

func area(i:int,kind:int,col:int=-1):
    var result=[]
    var p=pos(i)
    for j in n:
        if board[j]<0:continue
        var v=(pos(j)-p).abs()
        var yes=false
        match kind:
            1:yes=v.y==0
            2:yes=v.x==0
            3:yes=v.length_squared()<=5
            4:yes=color_at(j)==col
            5:yes=v.x==0 or v.y==0
            6:yes=v.x==v.y or v.x==0 or v.y==0
            7:yes=v.x<=1 or v.y<=1
            8:yes=v.length_squared()<=16
            9:yes=true
            LAUNCH:yes=v.x+v.y<=1
        if yes:result.append(j)
    return result

# Choose an unclaimed, still present tile in the plane's own colour.
# Prefer another special, a shell, or an adjacent blocker. Distance breaks ties.
func destination(source:int,c:int,reserved:Dictionary)->int:
    var best=-1
    var weight=-1
    var scale=w*w+h*h
    for j in n:
        if j==source or color_at(j)!=c or reserved.has(j):continue
        var points=pos(source).distance_squared_to(pos(j))
        if board[j]>=H:points+=6*scale
        if armor[j]>0:points+=4*scale
        for k in around(j):
            if k>=0 and armor[k]>0:points+=scale
        if points>weight:
            best=j
            weight=points
    return best

func break_wave(runs:Array,manual:Array,preferred:Array,origins:Array,depth:int,effects:Array=[]):
    var hit={}
    var create={}
    var straight=[]
    var squares=[]
    for run in runs:
        if run.size()==4 and run[2]==run[0]+w and run[1]==run[0]+1:
            squares.append(run)
        else:straight.append(run)
    for run in straight:
        for i in run:
            if hit.has(i) and movable(i) and board[i]<H:create[i]=NOVA+color_at(i)
            hit[i]=true
    for run in straight:
        if run.size()<4:continue
        var pivot=run[run.size()/2]
        for i in preferred:
            if run.has(i):
                pivot=i
                break
        for i in run:
            if create.has(i):pivot=i
        if not movable(pivot) or board[pivot]>=H:continue
        if run.size()>=5:create[pivot]=STONE+color_at(pivot)
        elif not create.has(pivot):create[pivot]=(H if run[1]-run[0]==1 else V)+color_at(pivot)
    # Resolve line intersections first. A square never masquerades as a T or L.
    # An overlapping 2x3 group grants one plane, disjoint squares grant one each.
    var claimed={}
    for run in squares:
        var used=false
        var pivot=-1
        for i in run:
            hit[i]=true
            if create.has(i) or claimed.has(i):used=true
            if movable(i) and board[i]<H:pivot=i
        for i in preferred:
            if run.has(i) and movable(i) and board[i]<H:
                pivot=i
                break
        if not used and pivot>=0:
            create[pivot]=PLANE+color_at(pivot)
            for i in run:claimed[i]=true
    for i in manual:hit[i]=true
    var touched={}
    var protected=create.duplicate()
    while hit.size():
        var launches=[]
        var lines=effects.duplicate()
        var queue=hit.keys()
        var idx=0
        while idx<queue.size():
            var i=queue[idx]
            idx+=1
            if board[i]<H or origins.has(i):continue
            var kind=board[i]/10
            if kind==PLANE/10:
                launches.append([i,color_at(i)])
                kind=LAUNCH
            lines.append([i,kind])
            for j in area(i,kind,color_at(i)):
                if not hit.has(j) and not protected.has(j):
                    hit[j]=true
                    queue.append(j)
        apply_hits(hit,create,lines,touched,depth)
        # Freeze the board until all flights and chained impacts finish.
        hit={}
        origins=[]
        create={}
        effects=[]
        var jets=[]
        var reserved=protected.duplicate()
        for jet in launches:
            var target=destination(jet[0],jet[1],reserved)
            if target<0:continue
            reserved[target]=true
            jets.append([jet[0],target,jet[1]])
            hit[target]=true
        if jets.size():log_step("flight",{"jets":jets,"depth":depth})
    gravity()

func apply_hits(hit:Dictionary,create:Dictionary,lines:Array,touched:Dictionary,depth:int):
    # Only one damage point per obstacle per wave, even at beam crossings.
    var damage={}
    for i in hit:
        if armor[i]>0 and not touched.has(i):damage[i]=true
        if board[i]==ROCK:continue
        for j in around(i):
            if j>=0 and armor[j]>0 and not touched.has(j):damage[j]=true
    for i in damage:
        touched[i]=true
        armor[i]-=1
        if board[i]==ROCK:
            if armor[i]==0:
                hit[i]=true
                board[i]=EMPTY
                mark(ROCK)
            else:hit.erase(i)
        else:mark(ICE)
    for i in hit:
        if board[i]<0 or board[i]==ROCK:continue
        mark(color_at(i))
        board[i]=create.get(i,EMPTY)
    # An already damaged, unbroken rock cannot be collected by a second landing.
    log_step("break",{"hit":hit.keys(),"damage":damage.keys(),"create":create,"lines":lines,"depth":depth})

func resolve(runs:Array,manual:Array,preferred:Array,origins:Array,effects:Array):
    var count=0
    while not runs.is_empty() or not manual.is_empty():
        break_wave(runs,manual,preferred,origins,count,effects if count==0 else [])
        count+=1
        manual=[]
        preferred=[]
        origins=[]
        if count>=LIMIT:
            fresh()
            log_step("mix")
            break
        runs=matches()
    if not won() and turns>0:ensure_moves()
    return count

func play(a:int,b:int):
    events.clear()
    if turns<=0 or won() or not legal(a,b):return 0
    turns-=1
    exchange(a,b)
    log_step("swap",{"a":a,"b":b})
    var ka=board[a]/10
    var kb=board[b]/10
    if not (ka or kb):return resolve(matches(),[],[b,a],[],[])
    # Both pieces fire independently for a plane + special swap.
    if ka==PLANE/10 or kb==PLANE/10:
        return resolve(matches(),[a,b],[],[],[])
    var main=b if kb>=ka else a
    var other=a if main==b else b
    var kind=board[main]/10
    var secondary=board[other]/10
    var target=color_at(other)
    if secondary:
        if kind==4 and secondary==4:kind=9
        elif kind==4:
            for i in n:
                if color_at(i)==target and movable(i) and board[i]<H:
                    board[i]=target+10*(secondary if secondary==3 else 1+(pos(i).x+pos(i).y)%2)
        elif kind==3:kind=8 if secondary==3 else 7
        else:kind=5
    var manual=area(main,kind,target)
    manual.append_array([a,b])
    return resolve(matches(),manual,[],[a,b],[[main,kind]])

func cast(tool:int,i:int):
    events.clear()
    if tool<0 or tool>=4 or i<0 or i>=n or board[i]<0 or charges[tool]<1 or turns<=0 or won():return 0
    if tool==2 and color_at(i)<0:return 0
    var kind=[5,3,4,6][tool]
    charges[tool]-=1
    log_step("cast",{"target":i,"tool":tool})
    return resolve([],area(i,kind,color_at(i)),[],[],[[i,kind]])
