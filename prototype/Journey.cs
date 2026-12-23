namespace Eirdan;

public static class Professions
{
    // Campaign definitions. The original five roles remain available for regression battles.
    public static readonly Role[] Classes=[
        new("Воин","В",75,30,24,1,6),new("Лучник","Л",48,12,18,5,8),
        new("Маг","М",43,6,26,4,7),new("Плут","П",55,14,22,1,10),new("Простолюдин","С",45,2,12,1,5)];
    public static readonly string[] Parts=["Голова","Корпус","Левая рука","Правая рука","Левая нога","Правая нога"];
    public static int[] Body(Role r)=>[r.Health/3,r.Health,r.Health/2,r.Health/2,r.Health/2,r.Health/2];
}
public record Landmark(string Name,string Detail,int Cell,int Region,int City=-1);
public class Walker
{
    public int Cell,Goal,Wait;
    public float Fraction;
    public Queue<int> Path=new();
    public void Halt(){Goal=Cell;Fraction=0;Path.Clear();}
    public PointF Position=>Path.Count==0?Journey.At(Cell):Journey.At(Cell).Mix(Journey.At(Path.Peek()),Fraction);
}
public class Company:Walker
{
    public int Kind,Count,A,B;
    public bool Gone;
    public string Name=>new[]{"Крестьяне","Караван","Дозор","Разбойники"}[Kind];
    public string Attitude=>new[]{"Мирные","Нейтральные","Настороженные","Враждебные"}[Kind];
}
public class Journey
{
    public const int Width=160,Height=110,N=Width*Height;
    public readonly int[] Zone=new int[N],Cost=new int[N];
    public readonly List<int[]> Rivers=[];
    public readonly List<int> Bridges=[],Marsh=[];
    public readonly List<Landmark> Sites=[];
    public readonly List<Company> Groups=[];
    public readonly Walker Hero=new();
    public int ClassId=-1,Hp,Minutes=480;
    public int[] Parts=[];
    public bool Camping;
    public Role Job=>Professions.Classes[ClassId];
    public static PointF At(int p)=>new(p%Width*6,p/Width*6);
    public static int Cell(PointF p)=>(int)MathF.Round(p.Y/6)*Width+(int)MathF.Round(p.X/6);
    public bool Land(int p)=>p>=0&&p<N&&Zone[p]>=0;
    public void Begin(int id)
    {
        ClassId=id;Hp=Job.Health;Parts=Professions.Body(Job);Camping=false;
        Hero.Cell=Sites[0].Cell;Hero.Halt();
    }
    public Journey(Atlas a)
    {
        var rng=new Random(a.Seed^3047);
        for(int p=0;p<N;p++)
        {
            Zone[p]=a.Hit(At(p));
            Cost[p]=!Land(p)?0:a.Lands[Zone[p]].Land.Name switch{"Кряж"=>16,"Бор"=>13,"Топи"=>15,_=>10};
        }
        foreach(int x in new[]{rng.Next(45,60),rng.Next(99,114)})
        {
            int phase=rng.Next(60);
            int[] river=Enumerable.Range(0,Height).Select(y=>x+(int)Math.Round(4*Math.Sin((y+phase)*.16))).ToArray();
            Rivers.Add(river);
            for(int y=0;y<Height;y++)
            {
                int p=y*Width+river[y];
                if(Land(p))Cost[p]=0;
            }
            foreach(int y in new[]{rng.Next(28,38),rng.Next(54,68),rng.Next(84,94)})
            {
                int p=y*Width+river[y];Cost[p]=10;Bridges.Add(p);
            }
        }
        for(int i=0;i<6;i++)
        {
            int Pick(float spacing)
            {
                int[] cells=Enumerable.Range(0,N).Where(p=>Zone[p]==i && Cost[p]>0 &&
                    !Bridges.Contains(p) && Sites.All(s=>At(s.Cell).D2(At(p))>spacing*spacing)).ToArray();
                return cells.Length>0?cells[rng.Next(cells.Length)]:Pick(spacing*.75f);
            }
            var l=a.Lands[i];
            for(int j=0;j<l.Towns.Length;j++)
            {
                var t=l.Towns[j];
                int p=j==0?Enumerable.Range(0,N).Where(k=>Zone[k]==i&&Cost[k]>0&&!Bridges.Contains(k)).MinBy(k=>At(k).D2(l.Site)):Pick(74);
                Sites.Add(new(t.Name,$"{(j==0?"Столица":"Город")} • {t.Residents:N0} жителей",p,i,j));
            }
            void Place(string name,string info)=>Sites.Add(new(name,info,Pick(46),i));
            Place("Аванпост "+l.Towns[0].Name,"Пограничная сторожевая башня");
            Place(rng.Next(2)==0?"Старая шахта":"Рудник","Уходящие в глубину штольни");
            Place(new[]{"Поющий камень","Круг великанов","Затонувший храм","Пепельный сад","Сломанный маяк","Зеркальный колодец","Склеп без имени","Звёздный кратер"}[rng.Next(8)],"Необычное место");
            int m=Pick(42);Marsh.Add(m);
            Sites.Add(new("Трясина","Вязкая почва • медленный ход",m,i));
            for(int p=0;p<N;p++)if(Cost[p]>0&&At(p).D2(At(m))<1100&&!Bridges.Contains(p))Cost[p]=30;
        }
        var cities=Sites.Where(s=>s.City>=0).ToArray();
        for(int i=0;i<6;i++)
        {
            var local=cities.Where(s=>s.Region==i).ToArray();
            for(int k=0;k<4;k++)
            {
                int from=k==3?Sites.First(s=>s.Region==i&&s.City<0).Cell:local[k%local.Length].Cell;
                int to=k==1?cities.First(s=>s.Region==(i+1)%6).Cell:local[(k+1)%local.Length].Cell;
                if(to==from)to=local[1].Cell;
                var g=new Company{Cell=from,A=from,B=to,Kind=k,Count=k==3?rng.Next(1,3):rng.Next(2,6)};
                Groups.Add(g);Route(g,to);
            }
        }
    }
    readonly int[] prev=new int[N],dist=new int[N];
    readonly PriorityQueue<int,int> q=new();
    public bool Route(Walker w,int end)
    {
        if(!Land(end)||Cost[end]==0)return false;
        q.Clear();
        Array.Fill(dist,int.MaxValue);dist[w.Cell]=0;
        q.Enqueue(w.Cell,0);
        ReadOnlySpan<int> offsets=[1,-1,Width,-Width,Width+1,Width-1,-Width+1,-Width-1];
        while(q.TryDequeue(out int p,out _))
        {
            if(p==end)
            {
                Stack<int> path=new();
                for(int v=end;v!=w.Cell;v=prev[v])path.Push(v);
                w.Path=new(path);w.Goal=end;w.Fraction=0;return true;
            }
            foreach(int d in offsets)
            {
                int v=p+d;
                if(Cost[v]==0)continue;
                bool diagonal=Math.Abs(d)>Width/2 && Math.Abs(d)!=Width;
                if(diagonal && (Cost[p+Math.Sign(d)*Width]==0||Cost[v-Math.Sign(d)*Width]==0))continue;
                int nd=dist[p]+Cost[v]*(diagonal?14:10);
                if(nd>=dist[v])continue;
                prev[v]=p;dist[v]=nd;
                q.Enqueue(v,nd+(int)(Math.Sqrt(At(v).D2(At(end)))*16));
            }
        }
        return false;
    }
    void Advance(Walker w,float rate)
    {
        if(!w.Path.TryPeek(out int v))return;
        w.Fraction+=rate/Cost[v]*(At(w.Cell).D2(At(v))>40?.7071f:1);
        if(w.Fraction>=1){w.Cell=w.Path.Dequeue();w.Fraction-=1;if(w.Path.Count==0)w.Fraction=0;}
    }
    public const int Steps=12;
    int phase;
    public void Tick(){for(int i=0;i<Steps;i++)Step();}
    public bool Step()
    {
        bool walking=Hero.Path.Count>0;
        bool minute=++phase==Steps;
        if(minute){Minutes++;phase=0;}
        if(!Camping)Advance(Hero,3f/Steps);
        else if(minute && Minutes%15==0 && Hp>0)
        {
            Hp=Math.Min(Hp+1,Job.Health);
            var max=Professions.Body(Job);
            for(int i=0;i<6;i++)Parts[i]=Math.Min(Parts[i]+1,max[i]);
        }
        foreach(var g in Groups)
        {
            if(g.Gone)continue;
            if(g.Path.Count>0)Advance(g,(1.5f+.25f*g.Kind)/Steps);
            else if(minute && ++g.Wait>=25){g.Wait=0;Route(g,g.Cell==g.A?g.B:g.A);}
        }
        return walking && Hero.Path.Count==0;
    }
    public string Save()
    {
        string Pack(Walker w)=>$"{w.Cell},{w.Goal},{w.Wait},{(int)(w.Fraction*10000)}";
        return string.Join(";",new[]{ClassId.ToString(),Hp.ToString(),Minutes.ToString(),Camping?"1":"0",string.Join(',',Parts),Pack(Hero)}
            .Concat(Groups.Select(g=>g.Gone?"-":Pack(g))).Append(phase.ToString()));
    }
    public void Load(string data)
    {
        var s=data.Split(';');
        ClassId=int.Parse(s[0]);Hp=int.Parse(s[1]);Minutes=int.Parse(s[2]);Camping=s[3]=="1";
        Parts=s[4].Split(',').Select(int.Parse).ToArray();
        void Unpack(Walker w,string v)
        {
            var a=v.Split(',').Select(int.Parse).ToArray();
            w.Cell=a[0];Route(w,a[1]);w.Wait=a[2];w.Fraction=a[3]/10000f;
        }
        Unpack(Hero,s[5]);
        phase=s.Length>6+Groups.Count?int.Parse(s[6+Groups.Count]):0;
        for(int i=0;i<Groups.Count;i++)if(s[6+i]=="-")Groups[i].Gone=true;else Unpack(Groups[i],s[6+i]);
    }
}
