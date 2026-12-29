extends RefCounted
const HANDS=["Старшая карта","Пара","Две пары","Тройка","Стрит","Флеш","Фулл-хаус","Каре","Стрит-флеш"]
const STREETS=["Префлоп","Флоп","Тёрн","Ривер"]
var coins=500
var mode=0
var deck=[]
var hand=[]
var enemy=[]
var board=[]
var paid=[0,0]
var pot=0
var done=true
var reveal=false
var note=""
var start=0
var stake=10
var dealer=1
var street=0
var min_raise=10
var turn=0
var bets=[]
var hands=[]
var slot=0
var guest_net={}
var seats=4
var stacks=[500,500,500,500,500,500]
var pockets=[]
var invested=[]
var folded=[]
var pending=[]
var reopen=[]
var actions=[]
var winners=[]
var logline=""
var names=["Вы","Альрик","Рада","Бран","Эдна","Лис"]
func new_round(kind,amount):
 if not done or amount>coins or amount<2:return
 mode=kind;stake=amount;start=coins;done=false;reveal=false
 note="";logline="";pot=0;street=0;turn=0;slot=0
 board=[];enemy=[];hands=[];bets=[];winners=[]
 deck=range(52);deck.shuffle()
 pockets=[];pending=[];folded=[];invested=[];paid=[];actions=[];reopen=[]
 stacks[0]=coins
 for i in seats:
  pockets.append([draw(),draw()])
  folded.append(false);invested.append(0);paid.append(0);actions.append("");reopen.append(0)
  if i and stacks[i]<stake:stacks[i]=maxi(500,stake*10)
 hand=pockets[0]
 if mode==1:
  coins-=stake
  enemy=pockets[1];hands=[hand];bets=[stake]
  for i in range(2,seats):
   while total(pockets[i])<17:pockets[i].append(draw())
  if total(hand)==21 or total(enemy)==21:
   if total(hand)==total(enemy):finish(stake,"Два блэкджека")
   elif total(hand)==21:
    while total(enemy)<17:enemy.append(draw())
    finish(stake*5/2,"Блэкджек 3 к 2")
   else:finish(0,"Блэкджек у дилера")
  return
 dealer=(dealer+1)%seats
 min_raise=stake
 var sb=dealer if seats==2 else (dealer+1)%seats
 var bb=(sb+1)%seats
 pay(sb,stake/2);pay(bb,stake)
 actions[sb]="МБ";actions[bb]="ББ"
 pending=range(seats)
 turn=bb
 advance()
func pay(i,n):
 n=mini(n,stacks[i])
 stacks[i]-=n;invested[i]+=n;paid[i]+=n;pot+=n
 coins=stacks[0]
func due():return mini(stacks[turn],paid.max()-paid[turn])
func ceiling():return stacks[turn]+paid[turn]
func minimum():return mini(ceiling(),paid.max()+min_raise)
func can_raise():
 if ceiling()<=paid.max() or reopen[turn]>paid.max():return false
 for i in seats:
  if i!=turn and not folded[i] and stacks[i]+paid[i]>paid.max():return true
 return false
func poker(action,to=0):
 if done:return
 var i=turn
 var price=paid.max()
 pending.erase(i)
 if action=="fold":
  folded[i]=true;actions[i]="Пас"
 elif action=="raise" and can_raise():
  to=clampi(to,minimum(),ceiling())
  pay(i,to-paid[i])
  min_raise=maxi(min_raise,to-price)
  actions[i]="До "+str(to)
  pending=range(seats);pending.erase(i)
 else:
  actions[i]="Колл" if due() else "Чек"
  pay(i,due())
 if not stacks[i]:actions[i]="Ва-банк"
 reopen[i]=paid.max()+min_raise
 logline=names[i]+" • "+actions[i]
 advance()
func advance():
 var active=[]
 var live=[]
 for i in seats:
  if folded[i]:continue
  live.append(i)
  if stacks[i]>0:active.append(i)
 if live.size()==1:
  settle(live);return
 for step in seats:
  turn=(turn+1)%seats
  if turn in active and turn in pending and (active.size()>1 or due()>0):return
 if street==3 or active.size()<2:
  while board.size()<5:board.append(draw())
  reveal=true;settle(live);return
 street+=1
 for j in (3 if street==1 else 1):board.append(draw())
 paid.fill(0);reopen.fill(0);min_raise=stake;actions.fill("")
 turn=dealer;pending=active
 advance()
func settle(live):
 var ranks={}
 for i in live:ranks[i]=rank7(pockets[i]+board) if reveal else 1
 var levels=invested.duplicate()
 levels.sort()
 var low=0
 for high in levels:
  if low==high:continue
  var chips=0
  var top=-1
  var best=[]
  for j in seats:
   var i=(dealer+j+1)%seats
   if invested[i]<high:continue
   chips+=high-low
   if i in live:
    if ranks[i]>top:top=ranks[i];best=[]
    if ranks[i]==top:best.append(i)
  if not best:best=live
  for j in best.size():
   var i=best[j]
   stacks[i]+=chips/best.size()+(1 if j<chips%best.size() else 0)
   if not i in winners and chips>high-low:winners.append(i)
  low=high
 coins=stacks[0];done=true
 var labels=[]
 for i in winners:labels.append(names[i])
 note="Банк • "+", ".join(labels)+"    /    "+(title(ranks[winners[0]]) if reveal and winners else "Остальные сбросили")+"    /    %+d мон."%(coins-start)
func bot_poker():
 var pool=range(52)
 for c in pockets[turn]+board:pool.erase(c)
 var wins=0.
 var opponents=seats-folded.count(true)-1
 for j in 22:
  pool.shuffle()
  var common=board+pool.slice(0,5-board.size())
  var r=rank7(pockets[turn]+common)
  var other=0
  for k in opponents:
   var base=5-board.size()+2*k
   other=maxi(other,rank7(pool.slice(base,base+2)+common))
  wins+=1. if r>other else (.5 if r==other else 0.)
 var equity=wins/22.+randf_range(-.08,.08)
 if can_raise() and (equity>.66 or randf()<.045) and randf()<.49:poker("raise",paid.max()+int(pot*.56))
 elif due()>0 and equity<float(due())/(pot+due())-.025:poker("fold")
 else:poker("call")
func best_five(cards):
 if cards.size()<5:return []
 var rank=rank7(cards)
 var keep=cards.duplicate()
 for c in cards:
  if keep.size()==5:break
  var trial=keep.duplicate();trial.erase(c)
  if rank7(trial)==rank:keep=trial
 var category=int(rank/759375)
 if category==0:return keep.filter(func(c):return c%13+2==int(rank/50625)%15)
 if category in [1,2,3,7]:
  return keep.filter(func(c):return keep.any(func(d):return c!=d and c%13==d%13))
 return keep
func draw():return deck.pop_back()
func finish(gain,why):
 var d=total(enemy)
 for i in range(2,seats):
  var p=total(pockets[i])
  var natural=p==21 and pockets[i].size()==2
  var dealer_natural=d==21 and enemy.size()==2
  var reward=0
  if dealer_natural:reward=0 if natural else -stake
  elif natural:reward=stake*3/2
  elif p>21:reward=-stake
  elif d>21 or p>d:reward=stake
  elif p<d:reward=-stake
  guest_net[i]=reward
  stacks[i]+=reward
 coins+=gain
 done=true
 reveal=true
 note=why+"   •   "+("%+d"%[coins-start])+" мон."
static func title(r):return HANDS[int(r/759375)]
static func score(kind,values):
 var v=kind
 for i in 5:v=v*15+(values[i] if i<values.size() else 0)
 return v
static func straight(vals):
 var count=0
 for v in range(14,0,-1):
  if vals.has(14 if v==1 else v):
   count+=1
   if count>=5:return v+4
  else:count=0
 return 0
static func rank7(cards):
 var count={}
 var suits=[[],[],[],[]]
 for c in cards:
  var v=c%13+2
  count[v]=count.get(v,0)+1
  suits[int(c/13)].append(v)
 var flush=[]
 for s in suits:
  if s.size()>=5:
   var sf=straight(s)
   if sf:return score(8,[sf])
   s.sort();s.reverse();flush=s
 var vals=count.keys()
 vals.sort();vals.reverse()
 var trips=[]
 var pairs=[]
 for v in vals:
  if count[v]==4:
   var rest=vals.duplicate()
   rest.erase(v)
   return score(7,[v]+rest.slice(0,1))
  if count[v]==3:trips.append(v)
  if count[v]>=2:pairs.append(v)
 if trips and pairs.size()>=2:
  pairs.erase(trips[0])
  return score(6,[trips[0],pairs[0]])
 if flush:return score(5,flush)
 var high=straight(vals)
 if high:return score(4,[high])
 if trips:
  vals.erase(trips[0])
  return score(3,[trips[0]]+vals.slice(0,2))
 if pairs.size()>1:
  vals.erase(pairs[0]);vals.erase(pairs[1])
  return score(2,[pairs[0],pairs[1],vals[0]])
 if pairs:
  vals.erase(pairs[0])
  return score(1,[pairs[0]]+vals.slice(0,3))
 return score(0,vals)
static func total(cards):
 var points=0
 var aces=0
 for c in cards:
  if c%13==12:aces+=1;points+=11
  else:points+=mini(c%13+2,10)
 while points>21 and aces>0:
  points-=10
  aces-=1
 return points
func can_double():return hand.size()==2 and coins>=bets[slot]
func can_split():return hands.size()==1 and can_double() and hand[0]%13==hand[1]%13
func blackjack(action):
 if done or mode!=1:return
 if action=="split":
  if not can_split():return
  coins-=stake
  bets.append(stake)
  hands.append([hand.pop_back(),draw()])
  hand.append(draw())
  if hand[0]%13==12:slot=1
  elif total(hand)<21:return
 elif action=="double":
  if not can_double():return
  coins-=bets[slot]
  bets[slot]*=2
  hand.append(draw())
 elif action=="hit":
  hand.append(draw())
  if total(hand)<21:return
 slot+=1
 if slot<hands.size():
  hand=hands[slot]
  if total(hand)<21:return
 while total(enemy)<17:enemy.append(draw())
 var gain=0
 var status=[]
 for i in hands.size():
  var p=total(hands[i])
  var d=total(enemy)
  var mult=0 if p>21 else (2 if d>21 or p>d else (1 if p==d else 0))
  gain+=bets[i]*mult
  status.append(str(p)+" "+["проигрыш","возврат","победа"][mult])
 finish(gain," / ".join(status)+" • дилер "+str(total(enemy)))
