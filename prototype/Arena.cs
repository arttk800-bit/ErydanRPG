using V=System.Numerics.Vector2;
namespace Eirdan;

// One graph for exploration, action costs, path previews and AI.
public sealed class Arena
{
    public sealed class Tile(int x,int y,int z=0)
    {
        public readonly V P=new(x,y);
        public readonly int Height=z;
        public readonly List<Tile> Next=[];
        public void Link(Tile b){Next.Add(b);b.Next.Add(this);}
    }
    public sealed class Pawn(int id,Tile at)
    {
        public readonly int Id=id;
        public Tile Cell=at;
        public V Pos=at.P;
        public int Hp=Life(id),Energy=100;
        public bool Guard;
        public bool Enemy=>Id>=3;
        public bool Bow=>Id is 1 or 5;
        public string Name=>Names[Id];
        public static int Life(int i)=>i switch{0=>110,1 or 5=>60,2=>85,_=>75};
        static readonly string[] Names=["Воин","Лучница","Копейщик","Рубака","Мечник","Стрелок"];
        public readonly Queue<Tile> Path=[];
    }
    public readonly List<Tile> Tiles=[];
    public readonly List<Pawn> Team=[];
    public Pawn Hero=>Team[0];
    public Pawn Actor=>Team[index];
    int index;
    public bool Fighting,Won,Lost;
    public int AP=8;
    public string Message="Подойди к разбойникам";
    public float Impact;
    public V Source,Target;
    public bool Moving=>Team.Any(u=>u.Path.Count>0);
    public Arena(bool bow=true,bool spear=true,bool peaceful=false)
    {
        Tile Add(int x,int y,int z=0){var c=new Tile(x,y,z);Tiles.Add(c);return c;}
        for(int y=240;y<=600;y+=24)
        for(int x=624-480+((y/24)%2)*48;x<=1296;x+=96)
        {
            if(x<Math.Max(336,1176-2*y)||x>Math.Min(1296,1800-y))continue;
            if(y<360&&x>816 || y<384&&x>864 || y<408&&x>1008)continue;
            if(y>=456&&y<=576&&x>=864&&x<=1104)continue;
            if(y>=552&&x>=816&&x<1120)continue;
            Add(x,y);
        }
        for(int y=120;y<=192;y+=24)
        for(int x=1008+((y/24)%2)*48;x<=1296;x+=96)Add(x,y,4);
        foreach(var c in Tiles)foreach(var b in Tiles)
            if(c.Height==b.Height&&b.P.Y-c.P.Y==24&&Math.Abs(c.P.X-b.P.X)==48)c.Link(b);
        var foot=Near(new(1008,384));
        var top=Near(new(1104,192));
        for(int n=1;n<4;n++){var stair=Add(1008+24*n,384-48*n,n);foot.Link(stair);foot=stair;}
        foot.Link(top);
        void Spawn(int id,int x,int y)=>Team.Add(new(id,Near(new(x,y))));
        Spawn(0,480,504);
        if(bow)Spawn(1,432,480);
        if(spear)Spawn(2,bow?384:432,bow?504:528);
        if(!peaceful){Spawn(3,768,312);Spawn(4,1104,432);Spawn(5,1200,144);}
        else Message="Свободная прогулка";
    }
    public Tile Near(V p)=>Tiles.MinBy(c=>V.DistanceSquared(c.P,p));
    public Pawn On(Tile c)=>Team.Find(u=>u.Hp>0&&u.Cell==c);
    public Dictionary<Tile,Tile> Routes(Pawn u,int limit,bool occupied=false)
    {
        var prev=new Dictionary<Tile,Tile>{{u.Cell,null}};
        var q=new Queue<(Tile,int)>();q.Enqueue((u.Cell,0));
        while(q.TryDequeue(out var a))
        {
            if(a.Item2>=limit)continue;
            foreach(var b in a.Item1.Next)
                if((occupied||On(b)==null)&&prev.TryAdd(b,a.Item1))q.Enqueue((b,a.Item2+1));
        }
        return prev;
    }
    public bool Range(Pawn u,Tile c)
    {
        if(u.Bow)
        {
            var d=u.Cell.P-c.P;d.Y+=30*(u.Cell.Height-c.Height);
            return Math.Abs(d.X)<=48*(7+u.Cell.Height)&&Math.Abs(d.Y)<=24*(7+u.Cell.Height);
        }
        return u.Cell.Next.Contains(c)||u.Id==2&&u.Cell.Next.Any(t=>On(t)==null&&t.Next.Contains(c));
    }
    public void Start()
    {
        if(Fighting||Lost||Won||!Team.Any(t=>t.Enemy))return;
        foreach(var u in Team){u.Path.Clear();u.Pos=u.Cell.P;}
        Fighting=true;Message="Засада! Выбери цель или клетку";
    }
    public bool Move(Tile c)
    {
        if(Moving||Lost||Won||On(c)!=null)return false;
        var a=Fighting?Actor:Hero;
        var prev=Routes(a,Fighting?AP:100);
        if(!prev.ContainsKey(c)){Message="Нет пути или мало ОД";return false;}
        var path=new Stack<Tile>();
        for(var t=c;t!=a.Cell;t=prev[t])path.Push(t);
        if(Fighting)AP-=path.Count;
        foreach(var t in path)a.Path.Enqueue(t);
        return true;
    }
    public bool Hit(Pawn b,bool heavy=false)
    {
        if(!Fighting||Moving||b==null||b.Hp<=0||b.Enemy==Actor.Enemy)return false;
        var a=Actor;int cost=heavy?5:3,energy=heavy?30:12;
        if(!Range(a,b.Cell)){Message="Цель вне досягаемости";return false;}
        if(AP<cost||a.Energy<energy){Message="Мало ОД или сил";return false;}
        AP-=cost;a.Energy-=energy;
        int damage=(a.Enemy?16:26)+(heavy?19:0)+(a.Bow?2*Math.Max(0,a.Cell.Height-b.Cell.Height):0);
        if(b.Guard)damage=(damage+1)/2;
        b.Hp=Math.Max(0,b.Hp-damage);
        Impact=.32f;Source=a.Pos;Target=b.Pos;Message=$"{a.Name} → {b.Name}   −{damage}";
        Lost=Hero.Hp<=0;Won=!Team.Any(x=>x.Enemy&&x.Hp>0);
        if(Lost||Won){Fighting=false;Message=Won?"Переправа свободна":"Поражение";}
        return true;
    }
    public void End(bool guard=false)
    {
        if(!Fighting||Moving)return;
        if(guard&&AP<2){Message="Защита стоит 2 ОД";return;}
        Actor.Guard=guard;
        do index=(index+1)%Team.Count;while(Actor.Hp<=0);
        AP=8;Actor.Guard=false;Actor.Energy=Math.Min(100,Actor.Energy+25);
        Message="Ход • "+Actor.Name;
    }
    public void Think()
    {
        if(!Fighting||Moving)return;
        var a=Actor;
        var targets=Team.Where(b=>b.Hp>0&&b.Enemy!=a.Enemy).OrderBy(b=>b.Hp).ToList();
        if(AP>=3&&Hit(targets.Find(b=>Range(a,b.Cell))))return;
        if(AP<1||a.Energy<12){End();return;}
        var prev=Routes(a,100);
        var goal=targets.SelectMany(b=>b.Cell.Next).Where(prev.ContainsKey)
            .MinBy(t=>{int n=0;while(t!=a.Cell){n++;t=prev[t];}return n;});
        if(goal==null||goal==a.Cell){End();return;}
        while(prev[goal]!=a.Cell)goal=prev[goal];
        Move(goal);
    }
    public void Walk(V dir)
    {
        if(Fighting||Lost||Moving||dir.LengthSquared()<.04f)return;
        var c=Hero.Cell.Next.MaxBy(t=>V.Dot(V.Normalize(t.P-Hero.Pos),dir));
        if(c==null||V.Dot(V.Normalize(c.P-Hero.Pos),dir)<.25f)return;
        if(On(c)?.Enemy==true){Start();return;}
        Hero.Path.Enqueue(c);
    }
    public void Step(float dt)
    {
        Impact=Math.Max(0,Impact-dt);
        if(!Fighting&&Hero.Path.TryPeek(out var next)&&Hero.Pos==Hero.Cell.P)
        {
            var reserved=new HashSet<Tile>{next};
            var last=Hero.Cell;
            foreach(var u in Team.Where(t=>!t.Enemy&&t!=Hero&&t.Hp>0).OrderByDescending(t=>t.Cell==next))
            {
                var dest=u.Cell==next?Hero.Cell:u.Cell.Next.Where(t=>!reserved.Contains(t)&&(t==Hero.Cell||On(t)==null))
                    .MinBy(t=>V.DistanceSquared(t.P,last.P));
                if(dest!=null&&(u.Cell==next||V.DistanceSquared(dest.P,last.P)<V.DistanceSquared(u.Cell.P,last.P)))
                    u.Path.Enqueue(dest);
                reserved.Add(u.Path.Count>0?u.Path.Peek():u.Cell);
                last=u.Cell;
            }
        }
        foreach(var u in Team)
        {
            if(!u.Path.TryPeek(out var dest))continue;
            var d=dest.P-u.Pos;
            float speed=(Fighting?340:235)*dt;
            if(d.Length()<=speed){u.Pos=dest.P;u.Cell=u.Path.Dequeue();}
            else u.Pos+=V.Normalize(d)*speed;
        }
        if(!Fighting&&!Lost&&!Won&&Hero.Pos==Hero.Cell.P&&Team.Any(t=>t.Enemy&&V.Distance(t.Pos,Hero.Pos)<170))Start();
    }
}
