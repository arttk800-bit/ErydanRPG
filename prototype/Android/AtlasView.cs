using G=Android.Graphics;
namespace Eirdan;

public partial class Client
{
    Atlas atlas;
    int regionId=-1,cityId,wardId;
    Province Region=>atlas.Lands[regionId];
    Town City=>Region.Towns[cityId];

    void OpenAtlas()
    {
        atlas=new(prefs.GetInt("atlas1.seed",Random.Shared.Next(1,100000000)));
        ResetRoad(true);
    }
    void Travel(string target){Go(target);SaveRoad();}
    void AtlasTap(int x,int y)
    {
        if(x<24 || x>949 || y<99 || y>641)return;
        var tap=new PointF(x,y);
        int best=Enumerable.Range(0,City.Wards.Length).MinBy(i=>City.Wards[i].At.D2(tap));
        if(City.Wards[best].At.D2(tap)<47*47)wardId=best;
    }
    void DrawAtlas()
    {
        if(screen=="reroll")
        {
            Box(195,142,1050,423);
            Text(720,236,"Создать новый мир?",42,Gold,true);
            Text(720,319,"Текущий герой, лагерь и весь мир будут заменены.",28,White,true);
            Text(720,367,"Старая долина и настройки боёв сохранятся.",25,Muted,true);
            Btn(340,433,350,"Отмена",()=>Go("atlas"));
            Btn(744,433,350,"Создать",()=>{
                int next;
                do next=Random.Shared.Next(1,100000000);while(next==atlas.Seed);
                atlas=new(next);ResetRoad(false);
            },Gold);
            return;
        }
        Box(22,96,934,550,0x162f3a);
        Box(973,96,443,550);
        Btn(240,15,205,"К миру",()=>Travel("atlas"));
        Text(480,45,Region.Name+"   /   "+City.Name,30,Gold,false,438);
        Btn(934,15,250,"Жители и рынок",()=>Meet(Society.City(road.Sites.First(s=>s.Region==regionId&&s.City==cityId).Cell),"town"),Blue);
        TownMap();
        Btn(992,649,400,"Выйти на поляну",()=>EnterArena(0,"town"),Blue,58);
        Text(34,682,"Коснись номера на плане или названия в списке.",24,Muted);
    }
    void Line(PointF a,PointF b,float width,int color)
    {
        ink.Color=C(color);ink.StrokeWidth=width;canvas.DrawLine(a.X,a.Y,b.X,b.Y,ink);
    }
    void Polygon(IEnumerable<PointF> pts,int fill,int edge,float width=2)
    {
        using var shape=new G.Path();
        bool first=true;
        foreach(var p in pts)
        {
            if(first)shape.MoveTo(p.X,p.Y);else shape.LineTo(p.X,p.Y);
            first=false;
        }
        shape.Close();
        ink.Color=C(fill);canvas.DrawPath(shape,ink);
        ink.SetStyle(G.Paint.Style.Stroke);ink.StrokeWidth=width;ink.Color=C(edge);
        canvas.DrawPath(shape,ink);ink.SetStyle(G.Paint.Style.Fill);
    }
    void Terrain(Province l,float x,float y,float s)
    {
        int dark=0x293f3c,light=0xd6c59a;
        void Stroke(float a,float b,float c,float d,int col,float size=2)=>
            Line(new(x+a*s,y+b*s),new(x+c*s,y+d*s),size*s,col);
        switch(l.Land.Name)
        {
            case "Бор":
                Stroke(0,0,0,13,dark,4);
                for(int i=0;i<3;i++){Stroke(-8,i*5,0,i*5-12,dark,4);Stroke(0,i*5-12,8,i*5,dark,4);}
                break;
            case "Кряж": case "Тундра":
                Stroke(-14,10,0,-13,dark,4);Stroke(0,-13,15,10,dark,4);
                Stroke(-5,-5,0,-13,White,4);Stroke(0,-13,6,-5,White,4);break;
            case "Залив": case "Топи":
                for(int i=0;i<2;i++){Stroke(-11,6*i,0,6*i-3,Muted);Stroke(0,6*i-3,11,6*i,Muted);}
                if(l.Land.Name=="Топи")Stroke(-7,-12,-4,0,dark,3);
                break;
            case "Пустошь":
                Stroke(-14,6,-3,-3,light);Stroke(-3,-3,14,6,light);break;
            default:
                for(int i=-1;i<=1;i++)Stroke(i*6,-8,0,6,light,2);
                break;
        }
    }
    void Ground(int localSeed)
    {
        Box(22,96,934,550,Region.Land.Color);
        var r=new Random(localSeed);
        for(int i=0;i<195;i++)
        {
            int x=r.Next(48,925),y=r.Next(120,619);
            if(Math.Pow((x-485)/1.55,2)+Math.Pow(y-370,2)<Math.Pow(City.Radius+20,2))continue;
            Terrain(Region,x,y,r.Next(6,13)*.1f);
        }
        // Keep a coast or waterway along the edge, clear of all settlement markers.
        if(Region.Land.Name is "Залив" or "Топи" or "Долина")
        {
            var a=new PointF(58,100);
            for(int y=110;y<=641;y+=10)
            {
                var b=new PointF(58+17*(float)Math.Sin(y*.024+localSeed%40),y);
                if(Region.Land.Name=="Залив")Line(new(23,y),b,12,0x1d4356);
                Line(a,b,13,0x245165);Dot(b.X,b.Y,6,0x245165);
                a=b;
            }
        }
    }
    void TownMap()
    {
        var t=City;
        Ground(t.Seed);
        var r=new Random(t.Seed);
        PointF Edge(int i)
        {
            double th=i*Math.PI/12;
            return new(485+1.55f*t.Radius*(float)Math.Cos(th),370+t.Radius*(float)Math.Sin(th));
        }
        int wall=t.Wealth==1?0x684838:0xa8aba5;
        int soil=Region.Land.Name switch{"Пустошь"=>0x996c49,"Тундра"=>0x607079,"Топи"=>0x526554,_=>0x686346};
        Polygon(Enumerable.Range(0,24).Select(Edge),soil,t.Wealth==0?soil:wall,t.Wealth==0?1:9);
        if(t.Wealth>0)
            for(int i=0;i<24;i+=t.Wealth==1?1:3)
            {
                var q=Edge(i);
                Dot(q.X,q.Y,t.Wealth==1?5:12,Bg);
                Dot(q.X,q.Y,t.Wealth==1?4:9,wall);
            }
        Line(new(92,370),new(935,370),13,0xd1ae72);
        foreach(var w in t.Wards.Skip(1))Line(t.Wards[0].At,w.At,10,0xd1ae72);
        if(t.Wealth>0)foreach(int i in new[]{0,12})
        {
            var q=Edge(i);
            Box(q.X-11,q.Y-22,22,15,wall,2);Box(q.X-11,q.Y+7,22,15,wall,2);
        }
        foreach(var p in t.Homes)
        {
            float x=p.X,y=p.Y;
            int w=r.Next(7,11);
            Box(x-w+3,y-3,w*2,15,0x3c3930,2);
            Box(x-w,y-4,w*2,13,0xd1bb93,1);
            Box(x-2,y+2,5,7,0x392c25,0);
            Polygon([new(x-w-2,y),new(x,y-11),new(x+w+2,y)],Region.Land.Roof,0x422f2b,1);
        }
        Text(994,137,t.Wards[wardId].Name,32,Gold,false,400);
        Text(994,178,t.Residents.ToString("N0")+" жителей   •   "+t.Defense,23,White,false,398);
        Text(994,216,Region.Culture,22,Muted);
        for(int i=0;i<t.Wards.Length;i++)
        {
            var p=t.Wards[i].At;
            int k=i;
            Dot(p.X,p.Y,28,Bg);
            Dot(p.X,p.Y,24,k==wardId?Gold:Blue);
            Text(p.X,p.Y,(k+1).ToString(),26,k==wardId?Bg:White,true);
            Btn(991,249+63*i,405,$"{i+1}     {t.Wards[i].Name}",()=>wardId=k,k==wardId?Gold:Soft,55);
        }
    }
}
