using Godot;
using System.Collections.Generic;
using System.Linq;
using static Godot.Mathf;

public sealed class Region
{
    public record Place(string Name,int X,int Y,string Info,string Model)
    {
        public Vector2 P=>new(X,Y);
    }
    public static readonly Place[] Sites=[
        new("Старая переправа",880,429,"Единственный мост через Ирму. На высоте стоит сигнальный маяк.",""),
        new("Велеград",1240,389,"Столица долины. За крепостной стеной торгуют железом и солью.","castle"),
        new("Ветряки",273,395,"Западная житница. Здесь мелют зерно для столицы.","windmill"),
        new("Медный кряж",1190,115,"Рудник у северного перевала. Руду везут в Велеград.","mine"),
        new("Обитель Ясеня",1614,463,"Монастырь над болотами. Братья сушат лекарственные травы.","church"),
        new("Каменный Дозор",169,586,"Дозорная башня на старой границе. Здесь меняют караул.","tower_A"),
        new("Тихая Гавань",916,754,"Речной порт. Рыбаки обменивают улов на снасти и муку.","market"),
        new("Серые руины",491,247,"Остатки сгоревшей крепости. Дорогу почти поглотил лес.","ruins"),
        new("Залесье",729,151,"Лесопилка среди сосен. Отсюда сплавляют брёвна.","lumbermill"),
        new("Луговая",628,400,"Постоялый двор на дороге к мосту. Здесь ночуют обозы.","tavern"),
        new("Ольшанка",1200,585,"Деревня на пойменных землях. Выращивают лён.","home_B"),
        new("Горны",1497,208,"Посёлок кузнецов у подножия восточного хребта.","blacksmith"),
        new("Сухой Лог",663,590,"Хутор у обрыва. Местные держат овец и продают шерсть.","home_A")
    ];
    // Coordinates in the 1774 x 887 painted chart. Terrain never depends on a random seed.
    const int W=222,H=111;
    readonly float[] cost=new float[W*H];
    public Vector2 Pos=Sites[0].P;
    public readonly Queue<Vector2> Path=new();
    public int Speed,Destination=-1,Mail=-1,Coins,Visits=1;
    public int[] Deliveries=new int[Sites.Length];
    public int Wood=8,Stone=4,Stock,Ore;
    public Vector2 CampAt=new(-1,-1);
    public bool HasCamp=>CampAt.X>=0;
    public bool AtCamp=>HasCamp&&Pos.DistanceTo(CampAt)<12;
    public int[] Plots=new int[3],Improvements=new int[Sites.Length];
    public int Level(int kind)=>System.Array.Exists(Plots,i=>i==kind+3)?2:System.Array.Exists(Plots,i=>i==kind)?1:0;
    public bool Pay(int wood,int stone)
    {
        if(Wood<wood||Stone<stone)return false;
        Wood-=wood;Stone-=stone;Minutes+=45;return true;
    }
    public bool Oil,Beacon,Fire=true;
    public double Minutes=480;
    public string Clock=>$"День {1+(int)Minutes/1440}   {(int)Minutes/60%24:00}:{(int)Minutes%60:00}";
    public int Here=>System.Array.FindIndex(Sites,s=>s.P.DistanceTo(Pos)<12);
    static readonly int[] Channel=[987,940,961,950,900,930,922,867,846,843,876,879,848,784,793,843,830,777,761,779,771,759,750];
    public Region()
    {
        for(int i=0;i<cost.Length;i++)
        {
            var p=Point(i);float x=p.X,y=p.Y;
            if(x<40||x>1730||y<78||y>772||x>1300&&y>624||x<400&&y<178||x<650&&y<96)continue;
            int k=(int)y/40;
            float river=Lerp(Channel[k],Channel[k+1],y/40-k);
            if(Abs(x-river)<32&&Abs(y-428)>5)continue;
            cost[i]=y<180||y>610&&x<700?2.6f:x<180||x>1500||y>490&&x>850&&x<1100?2:1.55f;
        }
        Road(169,586,243,493,261,440,350,420,426,412,540,444,612,433,668,402,741,405,807,430,938,426,1020,412,1120,435,1240,389);
        Road(273,395,267,440);Road(350,420,370,350,479,295,491,247);Road(628,400,628,425);
        Road(852,428,824,360,760,333,766,286,826,249,820,215,729,151);
        Road(1240,389,1279,475,1200,585,1190,632,1070,662,916,754);
        Road(1240,389,1248,438,1420,460,1509,432,1614,463);
        Road(1240,389,1302,289,1497,208);
        Road(1302,289,1209,214,1296,176,1190,115);
    }
    void Road(params int[] xy)
    {
        for(int k=2;k<xy.Length;k+=2)
        {
            Vector2 a=new(xy[k-2],xy[k-1]),b=new(xy[k],xy[k+1]);
            for(int i=0;i<cost.Length;i++)
                if(cost[i]>0&&Geometry2D.GetClosestPointToSegment(Point(i),a,b).DistanceTo(Point(i))<10)cost[i]=1;
        }
    }
    static Vector2 Point(int i)=>new(i%W*8,i/W*8);
    int Cell(Vector2 p)
    {
        int i=Clamp(RoundToInt(p.Y/8),0,H-1)*W+Clamp(RoundToInt(p.X/8),0,W-1);
        if(cost[i]>0)return i;
        float best=float.MaxValue;
        for(int j=0;j<cost.Length;j++)
            if(cost[j]>0&&Point(j).DistanceSquaredTo(p)<best){best=Point(j).DistanceSquaredTo(p);i=j;}
        return i;
    }
    public void Go(Vector2 target,int site=-1)
    {
        Path.Clear();Destination=site;
        int start=Cell(Pos),end=Cell(target);
        var dist=new float[cost.Length];System.Array.Fill(dist,float.MaxValue);dist[start]=0;
        var prev=new int[cost.Length];
        var q=new PriorityQueue<int,float>();q.Enqueue(start,0);
        int[] steps=[1,-1,W,-W,W-1,W+1,-W+1,-W-1];
        while(q.TryDequeue(out var a,out float priority))
        {
            if(a==end)break;
            if(priority>dist[a]+Point(a).DistanceTo(Point(end))+.01f)continue;
            foreach(int step in steps)
            {
                int b=a+step;if(cost[b]==0)continue;
                bool diagonal=Abs(step)!=1&&Abs(step)!=W;
                if(diagonal&&(cost[a+step-Sign(step)*W]==0||cost[a+Sign(step)*W]==0))continue;
                float d=dist[a]+cost[b]*(diagonal?11.31371f:8);
                if(d>=dist[b])continue;
                dist[b]=d;prev[b]=a;q.Enqueue(b,d+Point(b).DistanceTo(Point(end)));
            }
        }
        if(dist[end]==float.MaxValue){Speed=0;Destination=-1;return;}
        var stack=new Stack<Vector2>();
        for(int t=end;t!=start;t=prev[t])stack.Push(Point(t));
        foreach(var point in stack)Path.Enqueue(point);
        if(site>=0)Path.Enqueue(Sites[site].P);
        Speed=Path.Count==0?0:Speed==0?1:Speed;
    }
    public bool Advance(float dt)
    {
        if(Speed==0)return false;
        float budget=dt*Speed*45;
        while(budget>0&&Path.TryPeek(out var p))
        {
            float price=cost[Cell(p)],d=Pos.DistanceTo(p)*price;
            if(budget<d){Pos=Pos.MoveToward(p,budget/price);break;}
            Pos=p;budget-=d;Path.Dequeue();
            if(Path.Count==0)
            {
                Minutes+=(dt*Speed-budget/45)*12;
                Speed=0;Destination=-1;if(Here>=0)Visits|=1<<Here;
                return true;
            }
        }
        Minutes+=dt*Speed*12;return false;
    }
    public string Courier(int site)
    {
        if(Mail<0){Mail=(site+5)%Sites.Length;return "Письмо для получателя • "+Sites[Mail].Name;}
        if(Mail!=site)return "Письмо нужно доставить • "+Sites[Mail].Name;
        Mail=-1;Coins+=12;return "Письмо доставлено  •  +12 медяков";
    }
    public void Save(string path)
    {
        var c=new ConfigFile();
        void Put(string k,Variant v)=>c.SetValue("valley",k,v);
        Put("timber",Wood);Put("stone",Stone);Put("camp",CampAt);Put("stock",Stock);Put("ore",Ore);
        Put("deliveries",Deliveries);Put("plots",Plots);Put("buildings",Improvements);
        Put("pos",Pos);Put("time",Minutes);Put("visits",Visits);Put("oil",Oil);Put("lit",Beacon);Put("fire",Fire);
        Put("coins",Coins);Put("mail",Mail);Put("route",Path.ToArray());Put("dest",Destination);
        if(c.Save(path+".tmp")!=Error.Ok||DirAccess.RenameAbsolute(ProjectSettings.GlobalizePath(path+".tmp"),ProjectSettings.GlobalizePath(path))!=Error.Ok)
            GD.PushError("Ошибка сохранения региона");
    }
    public void Load(string path)
    {
        var c=new ConfigFile();if(c.Load(path)!=Error.Ok)return;
        Variant Get(string k,Variant fallback)=>c.GetValue("valley",k,fallback);
        Wood=Get("timber",8).AsInt32();Stone=Get("stone",4).AsInt32();Stock=Get("stock",0).AsInt32();Ore=Get("ore",0).AsInt32();
        CampAt=Get("camp",new Vector2(-1,-1)).AsVector2();
        var crates=Get("deliveries",Deliveries).AsInt32Array();if(crates.Length==Sites.Length)Deliveries=crates;
        var plots=Get("plots",Plots).AsInt32Array();if(plots.Length==3)Plots=plots;
        var levels=Get("buildings",Improvements).AsInt32Array();if(levels.Length==Sites.Length)Improvements=levels;
        Pos=Get("pos",Pos).AsVector2();Minutes=Get("time",480).AsDouble();Visits=Get("visits",1).AsInt32();
        Oil=Get("oil",false).AsBool();Beacon=Get("lit",false).AsBool();Fire=Get("fire",true).AsBool();
        Coins=Get("coins",0).AsInt32();Mail=Clamp(Get("mail",-1).AsInt32(),-1,Sites.Length-1);
        Destination=Clamp(Get("dest",-1).AsInt32(),-1,Sites.Length-1);
        Path.Clear();foreach(var p in Get("route",System.Array.Empty<Vector2>()).AsVector2Array())Path.Enqueue(p);
        Speed=0;
    }
}
