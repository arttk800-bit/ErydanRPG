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
