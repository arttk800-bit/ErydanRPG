namespace Eirdan;

public record Role(string Name, string Mark, int Health, int Armor, int Power, int Reach, int Speed);
public class Unit(int id, int cell, Role role)
{
    public int[] Parts=Professions.Body(role);
    public readonly int Id = id;
    public Role Job = role;
    public int Archetype=role.Name switch{"Лучник"=>1,"Маг"=>2,"Плут"=>3,"Простолюдин"=>4,_=>0};
    public int Look,Guard,Mana=60;
    public string Skill=>Archetype switch{1=>"Точный выстрел",2=>"Огненная стрела",3=>"Двойной удар",4=>"Выпад",_=>"Мощный удар"};
    public int Team => Id / 5;
    public string Name => (Team == 0 ? "А" : "Б") + (Id % 5 + 1) + " " + Job.Name;
    public int Pos = cell, Hp = role.Health, Armor = role.Armor, Fatigue;
}

public class Battle
{
    public static readonly Role[] Roles = [
        new("Мечник","М",60,20,23,1,7), new("Щитоносец","Щ",70,32,17,1,4),
        new("Копейщик","К",53,17,20,2,6), new("Лучник","Л",42,9,16,5,8),
        new("Двуручник","Д",65,18,32,1,3), ..Professions.Classes];
    public const int Width=11, Count=77;
    public static (float X,float Y) Center(int p) =>
        (94+82*(p%Width)+41*((p/Width)%2),135+71*(p/Width));
    static int Q(int p) => p%Width-p/Width/2;
    public static int Distance(int a,int b)
    {
        int x=Q(a)-Q(b), y=a/Width-b/Width;
        return (Math.Abs(x)+Math.Abs(y)+Math.Abs(x+y))/2;
    }
    static readonly int[][] Near=Enumerable.Range(0,Count).Select(i=>
        Enumerable.Range(0,Count).Where(j=>Distance(i,j)==1).ToArray()).ToArray();
    public readonly HashSet<int> Rocks=[];
    public readonly List<Unit> Units=[];
    public readonly int[] Damage=new int[2], Hits=new int[2], Shots=new int[2];
    public readonly int Seed;
    public int Round=1, AP=6, Result=-1;
    public string Last="Выбери подсвеченную клетку";
    public Unit Actor => Units[index];
    readonly Random rng;
    readonly Action<string> log;
    int index;
    public Unit At(int p) => Units.Find(u=>u.Hp>0 && u.Pos==p);
    public Battle(int seed,int[] roster,int obstacles,Action<string> trace=null)
    {
        Seed=seed;
        rng=new Random(seed);
        log=trace;
        for(int i=0;i<10;i++)
            if(roster[i]>=0) Units.Add(new(i,Width*(1+i%5)+(i<5?0:10),Roles[roster[i]]));
        foreach(var u in Units)u.Look=new Identity(u.Archetype,seed+u.Id).Look;
        if(Units.Select(u=>u.Team).Distinct().Count()!=2) throw new ArgumentException("Нужны два отряда");
        var order=Units.OrderByDescending(u=>u.Job.Speed).ThenBy(_=>rng.Next()).ToList();
        Units.Clear(); Units.AddRange(order);
        foreach(int p in Enumerable.Range(0,Count).Where(p=>p%Width is >=2 and <=8).OrderBy(_=>rng.Next()))
        {
            if(Rocks.Count>=obstacles) break;
            Rocks.Add(p);
            if(Paths(0,true).Count!=Count-Rocks.Count) Rocks.Remove(p);
        }
        log?.Invoke($"INFO seed={seed} состав={string.Join(',',roster)} камни={Rocks.Count}");
    }
    // Predecessors in a breadth-first search, shared by AI and map validation.
    Dictionary<int,int> Paths(int start,bool ignoreUnits=false)
    {
        var prev=new Dictionary<int,int>{{start,start}};
        Queue<int> q=new();
        q.Enqueue(start);
        while(q.TryDequeue(out int p))
            foreach(int n in Near[p])
                if(!Rocks.Contains(n) && (ignoreUnits || At(n)==null) && prev.TryAdd(n,p)) q.Enqueue(n);
        return prev;
    }
    bool Clear(int from,int to)
    {
        var a=Center(from); var b=Center(to);
        foreach(int p in Rocks)
        {
            var c=Center(p);
            float dx=b.X-a.X,dy=b.Y-a.Y;
            float t=((c.X-a.X)*dx+(c.Y-a.Y)*dy)/(dx*dx+dy*dy);
            if(t>0 && t<1 && Math.Pow(c.X-a.X-t*dx,2)+Math.Pow(c.Y-a.Y-t*dy,2)<40*40) return false;
        }
        return true;
    }
    public bool CanMove(int p)=>AP>=2 && Distance(Actor.Pos,p)==1 && !Rocks.Contains(p) && At(p)==null;
    public bool Special;
    public int Reach=>Special && Actor.Archetype==2?5:Actor.Job.Reach;
    public bool InRange(int p)=>p!=Actor.Pos && !Rocks.Contains(p)&&Distance(Actor.Pos,p)<=Reach&&Clear(Actor.Pos,p);
    public bool Ready=>AP>=4 && Actor.Fatigue<=76 && (Actor.Archetype!=2||Actor.Mana>=15);
    public bool CanHit(Unit u)=>(Special?Ready:AP>=3)&&u.Hp>0&&u.Team!=Actor.Team&&InRange(u.Pos);
    public void Defend()
    {
        if(AP<2||Result>=0)return;
        Actor.Guard=1;Actor.Fatigue=Math.Max(0,Actor.Fatigue-28);Actor.Mana=Math.Min(60,Actor.Mana+12);
        Last=Actor.Name+" • защита до следующего хода";EndTurn();
    }
    public int Chance(Unit u)=>Math.Clamp(84+(Special && Actor.Archetype==1?24:0)-Actor.Fatigue/3-4*(Distance(Actor.Pos,u.Pos)-1)
        -(u.Job==Roles[1]?12:0),25,95);
    public bool Act(int p)
    {
        if(Result>=0 || p<0 || p>=Count) return false;
        var a=Actor;
        var u=At(p);
        if(u!=null && CanHit(u))
        {
            int side=a.Team, roll=rng.Next(100), chance=Chance(u);
            Shots[side]++;
            string outcome="мимо";
            if(roll<chance)
            {
                Hits[side]++;
                int power=a.Job.Power+rng.Next(-3,4);
                if(Special)power=a.Archetype switch{1=>power+6,2=>power+15,3=>power*2,4=>power+8,_=>power*3/2};
                if(u.Guard>0)power=(power+1)/2;
                int absorbed=Math.Min(u.Armor,power*2/3);
                u.Armor-=absorbed;
                int loss=Math.Min(u.Hp,power-absorbed);
                u.Hp-=loss;
                int part=(roll+Round+u.Id)%u.Parts.Length;
                u.Parts[part]=Math.Max(0,u.Parts[part]-loss);
                log?.Invoke($"DEBUG {u.Name} {Professions.Parts[part]} −{loss}");
                Damage[side]+=loss;
                outcome=$"−{loss} ОЗ, −{absorbed} броня"+(u.Hp==0?" • убит":"");
            }
            Last=$"{(Special?a.Skill:a.Name)} → {u.Name}   {chance}%   {outcome}";
            log?.Invoke($"INFO R{Round} {Last} roll={roll}");
            AP-=Special?4:3;
            if(Special && a.Archetype==2)a.Mana-=15;
            a.Fatigue=Math.Min(100,a.Fatigue+(Special?24:10));Special=false;
            if(!Units.Any(v=>v.Team==u.Team && v.Hp>0)) Result=side;
        }
        else if(!Special && CanMove(p))
        {
            log?.Invoke($"DEBUG R{Round} {a.Name} {a.Pos} → {p}");
            a.Pos=p;
            AP-=2;
            a.Fatigue=Math.Min(100,a.Fatigue+4);
        }
        else return false;
        if(AP<2 && Result<0) EndTurn();
        return true;
    }
    public void EndTurn()
    {
        if(Result>=0) return;
        do
        {
            index=(index+1)%Units.Count;
            if(index==0 && ++Round>80)
            {
                Result=2;
                log?.Invoke("WARNING лимит раундов");
                return;
            }
        }while(Actor.Hp<=0);
        Special=false;Actor.Guard=0;
        Actor.Fatigue=Math.Max(0,Actor.Fatigue-12);
        AP=6;
    }
    public void Step()
    {
        if(Result>=0) return;
        Special=Ready && Actor.Fatigue<45;
        var target=Units.Where(CanHit).MinBy(u=>u.Hp+u.Armor);
        if(target!=null){Act(target.Pos);return;}
        Special=false;
        var prev=Paths(Actor.Pos);
        foreach(int p in prev.Keys)
        {
            if(!Units.Any(u=>u.Team!=Actor.Team && u.Hp>0 &&
                Distance(p,u.Pos)<=Actor.Job.Reach && Clear(p,u.Pos))) continue;
            if(p==Actor.Pos) break;
            int next=p;
            while(prev[next]!=Actor.Pos) next=prev[next];
            if(Act(next)) return;
            break;
        }
        EndTurn();
    }
    public string Stats(int s)=>$"{(s==0?"А":"Б")}   урон {Damage[s]}   попадания {Hits[s]}/{Shots[s]}   потери {Units.Count(u=>u.Team==s && u.Hp==0)}";
}

public static class Simulation
{
    public static string Run(int seed,int[] roster,int rocks,int count,Action<int> progress=null)
    {
        int[] wins=new int[3], hits=new int[2], shots=new int[2], deaths=new int[2], damage=new int[2];
        int rounds=0;
        for(int i=0;i<count;i++)
        {
            var b=new Battle(seed+i,roster,rocks);
            while(b.Result<0) b.Step();
            wins[b.Result]++;
            rounds+=Math.Min(80,b.Round);
            for(int s=0;s<2;s++)
            {
                hits[s]+=b.Hits[s]; shots[s]+=b.Shots[s]; damage[s]+=b.Damage[s];
                deaths[s]+=b.Units.Count(u=>u.Team==s && u.Hp==0);
            }
            progress?.Invoke(i+1);
        }
        string Side(int s)=>$"{(s==0?"А":"Б")}   побед {wins[s]}   урон {damage[s]}   точность {100*hits[s]/Math.Max(1,shots[s])}%   потери {deaths[s]}";
        return $"Бои {count}   •   seed {seed}   •   ничьи {wins[2]}   •   раунды в среднем {rounds/(float)count:F1}\n{Side(0)}\n{Side(1)}";
    }
}
