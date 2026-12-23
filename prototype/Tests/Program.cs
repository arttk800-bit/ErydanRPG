using Eirdan;
static void Check(bool ok){if(!ok) throw new Exception("invariant failed");}
int[] party=[0,1,2,3,4,0,1,2,3,4];
for(int i=0;i<200;i++)
{
    int[] team=i%2==0?party:[i%5,-1,-1,-1,-1,i/5%5,-1,-1,-1,-1];
    var b=new Battle(i,team,14);
    Check(!b.Act(-1) && !b.Act(b.Actor.Pos));
    int steps=0;
    while(b.Result<0)
    {
        Check(++steps<=3200 && b.Actor.Hp>0 && b.AP is >=2 and <=6);
        b.Step();
        var living=b.Units.Where(u=>u.Hp>0).ToArray();
        Check(living.All(u=>!b.Rocks.Contains(u.Pos) && u.Armor>=0) &&
            living.DistinctBy(u=>u.Pos).Count()==living.Length);
    }
    Check(b.Result==2 || b.Units.Where(u=>u.Hp>0).All(u=>u.Team==b.Result));
}
Check(Simulation.Run(1,party,9,10)==Simulation.Run(1,party,9,10));
Console.WriteLine(Simulation.Run(1,party,9,1000));
int towns=0;
for(int seed=1;seed<=250;seed++)
{
    var a=new Atlas(seed);
    var copy=new Atlas(seed);
    Check(a.Lands.Length==6 && a.Lands.DistinctBy(l=>l.Land).Count()==6);
    Check(a.Lands.Min(l=>l.Wealth)==0 && a.Lands.Max(l=>l.Wealth)==3);
    var all=a.Lands.SelectMany(l=>l.Towns).ToArray();
    Check(all.DistinctBy(t=>t.Name).Count()==all.Length);
    Check(a.Hit(new(5,5))==-1);
    for(int i=0;i<6;i++)
    {
        var l=a.Lands[i];
        Check(a.Hit(l.Site)==i && l.Border.Length>=3 && l.Towns.Length is >=3 and <=5);
        Check(l.Population>l.Towns.Sum(t=>t.Residents));
        Check(l.Towns[0].Residents==l.Towns.Max(t=>t.Residents));
        for(int j=0;j<l.Towns.Length;j++)
        {
            var t=l.Towns[j];
            var other=copy.Lands[i].Towns[j];
            Check(t.Name==other.Name && t.Homes.SequenceEqual(other.Homes) && t.Wards.SequenceEqual(other.Wards));
            Check(t.Homes.Length>=10 && t.Wards.Length is >=3 and <=6);
            Check(t.Wards.All(w=>w.At.X is >60 and <880 && w.At.Y is >133 and <600));
            Check(l.Towns.All(v=>t==v || Math.Abs(t.Site.X-v.Site.X)>185 || Math.Abs(t.Site.Y-v.Site.Y)>108));
            towns++;
        }
    }
}
Console.WriteLine($"250 worlds / 1500 regions / {towns} towns OK");
for(int seed=1;seed<=30;seed++)
{
    var a=new Atlas(seed);
    var world=new Journey(a);
    world.Begin(seed%4);
    foreach(var site in world.Sites)
    {
        Check(world.Route(world.Hero,site.Cell));
        foreach(int[] river in world.Rivers)
            foreach(int p in world.Hero.Path)
                if(p%Journey.Width==river[p/Journey.Width])Check(world.Bridges.Contains(p));
    }
    Check(world.Groups.All(g=>g.Path.Count>0));
    for(int t=0;t<270;t++)world.Tick();
    var saved=new Journey(a);saved.Load(world.Save());
    Check(saved.Hero.Cell==world.Hero.Cell && saved.Groups.Zip(world.Groups).All(pair=>pair.First.Cell==pair.Second.Cell));
    world.Camping=true;world.Hp-=5;int cell=world.Hero.Cell;
    for(int t=0;t<90;t++)world.Tick();
    Check(world.Hero.Cell==cell && world.Hp==world.Job.Health);
}
Console.WriteLine("30 journeys OK");
for(int id=0;id<4;id++)
{
    int[] team=[5+id,-1,-1,-1,-1,5+(id+1)%4,-1,-1,-1,-1];
    var b=new Battle(101+id,team,7);
    var unit=b.Units.Single(u=>u.Id==0);
    Check(unit.Job==Professions.Classes[id] && unit.Parts.Length==6);
    while(b.Result<0)b.Step();
    Check(b.Units.Any(u=>!u.Parts.SequenceEqual(Professions.Body(u.Job))));
    var atlas=new Atlas(82);
    var j=new Journey(atlas);
    j.Begin(id);j.Hp=unit.Hp;j.Parts=unit.Parts;j.Groups[1].Gone=true;
    var copy=new Journey(atlas);copy.Load(j.Save());
    Check(copy.ClassId==id&&copy.Hp==unit.Hp&&copy.Parts.SequenceEqual(unit.Parts)&&copy.Groups[1].Gone);
}
Console.WriteLine("4 campaign roles, wounds and saves OK");
for(int seed=1;seed<=10;seed++)
{
    var a=new Atlas(seed);
    var w=new Journey(a);
    w.Begin(4);
    var s=new Society(a,w);
    Check(s.People.DistinctBy(p=>p.Name).Count()==s.People.Count);
    Check(s.Members.Where(k=>k.Key<24).All(k=>k.Value.Count(p=>p.Role=="Командир")==1));
    var korbin=s.Members[0][1];
    var target=s.People.Single(p=>p.Name=="Горбун");
    Check(s.Recall(korbin,target.Id).Contains("Видел лично"));
    var seller=s.Members[Society.City(w.Hero.Cell)][0];s.Greet(seller);
    var shop=s.Shops[seller.Id];
    int sumCoins=shop.Coins+s.Player.Coins,count=shop.Stock[0];
    Check(!s.Deal(seller,0,false)&&s.Deal(seller,0,true)&&s.Deal(seller,0,false));
    Check(sumCoins==shop.Coins+s.Player.Coins && shop.Stock[0]==count);
    Check(s.Help(seller)&&!s.Help(seller));
    s.Attack(0);Check(s.Reputation[0]<0);
    var copy=new Society(a,w);copy.Load(s.Save());Check(copy.Save()==s.Save());
    Check(w.Route(w.Hero,w.Sites[1].Cell));
    int stops=0;
    for(int t=0;t<5000;t++)if(w.Step())stops++;
    Check(stops==1&&w.Hero.Cell==w.Sites[1].Cell);
}
Console.WriteLine("10 social worlds, identity, memory, money, trade, arrival and saves OK");
{
    var a=new Atlas(34);var w=new Journey(a);w.Begin(4);var s=new Society(a,w);
    int profile=s.Profile(3);
    w.Groups[3].Cell=w.Groups[0].Cell;
    s.Reactions();Check(s.Profile(3)<profile&&s.ReportRegion==0);
    var merchant=s.Members[0][0];s.Greet(merchant);s.Attack(0);
    Check(!s.Deal(merchant,0,true));
    var g=w.Groups[0];g.Goal=g.A;
    s.Reactions();Check(g.Goal==g.B);
    var old=string.Join(';',w.Save().Split(';').SkipLast(1));
    new Journey(a).Load(old);
}
Console.WriteLine("Reactions, refusal and 0.3.1 load OK");
{
    var bag=new Equipment(0,42);
    Check(bag.Hand(3)==0 && bag.Hand(4)==6);
    bag.Move(3,4);Check(bag.Both && bag.Hand(3)==3 && bag.Hand(4)==-1 && bag.Slots[0]==0);
    bag.Move(6,4);Check(!bag.Both&&bag.Hand(3)==-1);
    bag.Move(1,3);bag.Move(2,2);bag.Move(7,1);
    var copy=new Equipment(2);copy.Load(bag.Save());Check(copy.Save()==bag.Save());
    Check(new Identity(0,2,true).Armed(0,bag).Power>25);
    for(int id=0;id<5;id++)
    {
        var b=new Battle(5,[id+5,-1,-1,-1,-1,5,-1,-1,-1,-1],0);
        var attacker=b.Actor;var victim=b.Units.Single(u=>u!=attacker);
        victim.Pos=attacker.Pos+(attacker.Team==0?1:-1);
        b.Special=true;Check(b.Ready&&b.CanHit(victim)&&b.Act(victim.Pos));
        Check(!b.Special&&b.AP==2&&attacker.Fatigue==24);
        b.Defend();Check(attacker.Guard==1&&attacker.Fatigue==0);
    }
    var field=new Arena(0);var dir=System.Numerics.Vector2.UnitX;
    for(int i=0;i<120;i++)field.Step(1f/60,dir,-1);
    Check(field.Hero.Pos.X>380 && !field.Over);
    field.Step(1f/60,dir,1);Check(field.Dash>0&&field.Energy<100);
    float time=field.Time;field.Paused=true;field.Step(.02f,dir,0);Check(time==field.Time);
    var duel=new Arena(1);duel.Foes[0].Pos=new(70,0);
    duel.Step(.02f,dir,0);
    for(int i=0;i<10;i++)duel.Step(.02f,default,-1);
    Check(duel.Foes[0].Hp==44);
    duel.Step(.02f,default,3);
    for(int i=0;i<30;i++)duel.Step(.02f,default,-1);
    Check(duel.Hero.Hp==98);
    var crowd=new Arena(10);
    for(int i=0;i<10;i++)crowd.Foes[i].Pos=new(80*MathF.Cos(i*.628f),80*MathF.Sin(i*.628f));
    crowd.Step(.02f,default,2);
    for(int i=0;i<8;i++)crowd.Step(.02f,default,-1);
    Check(crowd.Foes.All(f=>f.Hp==30));
    Check(!crowd.Clear(new(150,130),new(340,130)));
}
Console.WriteLine("Equipment, skills, arena controls, cooldowns, guard and obstacles OK");
{
    var walk=new Arena(0);walk.Light();Check(!walk.Lit);
    for(int i=0;i<36;i++)walk.Step(1f/60,System.Numerics.Vector2.Normalize(Arena.Hearth),-1);
    Check(walk.Nearby);walk.Light();Check(walk.Lit);walk.Light();Check(!walk.Lit);
    var test=new Arena(3);
    for(int i=0;i<3600&&!test.Over;i++)test.Step(1f/60,default,-1);
    Check(test.Over && test.Hero.Hp==0);
}
Console.WriteLine("Campsite proximity and real-time enemy AI OK");
