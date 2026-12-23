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
