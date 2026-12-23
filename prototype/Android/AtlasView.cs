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
        regionId=Math.Clamp(prefs.GetInt("atlas1.region",-1),-1,5);
        if(regionId>=0)cityId=Math.Clamp(prefs.GetInt("atlas1.city",0),0,Region.Towns.Length-1);
        string previous=prefs.GetString("atlas1.screen","atlas");
        Travel(regionId>=0 && previous is "town" or "region"?previous:"atlas");
    }
    void Travel(string target)
    {
        Go(target);
        prefs.Edit().PutInt("atlas1.seed",atlas.Seed).PutInt("atlas1.region",regionId)
            .PutInt("atlas1.city",cityId).PutString("atlas1.screen",target).Apply();
        Journal.Write($"INFO Eirdan 0.2.0 world={atlas.Seed} screen={target} region={regionId} town={cityId}");
    }
    void AtlasTap(int x,int y)
    {
        if(x<24 || x>949 || y<99 || y>641)return;
        var tap=new PointF(x,y);
        switch(screen)
        {
            case "atlas":
                regionId=atlas.Hit(tap);cityId=wardId=0;Travel("atlas");break;
            case "region":
                for(int i=0;i<Region.Towns.Length;i++)
                {
                    var p=Region.Towns[i].Site;
                    if(p.D2(tap)<44*44 || Math.Abs(x-p.X)<89 && y-p.Y is >=25 and <=73)
                    {cityId=i;wardId=0;Travel("region");return;}
                }
                break;
            case "town":
                int best=Enumerable.Range(0,City.Wards.Length).MinBy(i=>City.Wards[i].At.D2(tap));
                if(City.Wards[best].At.D2(tap)<47*47)wardId=best;
                break;
        }
    }
    void DrawAtlas()
    {
        if(screen=="reroll")
        {
            Box(195,142,1050,423);
            Text(720,236,"Создать новый мир?",42,Gold,true);
            Text(720,319,"Текущая карта и выбранный город будут заменены.",28,White,true);
            Text(720,367,"Старая долина и настройки боёв сохранятся.",25,Muted,true);
            Btn(340,433,350,"Отмена",()=>Go("atlas"));
            Btn(744,433,350,"Создать",()=>{
                int next;
                do next=Random.Shared.Next(1,100000000);while(next==atlas.Seed);
                atlas=new(next);regionId=-1;cityId=wardId=0;Travel("atlas");
            },Gold);
            return;
        }
        Box(22,96,934,550,0x162f3a);
        Box(973,96,443,550);
        if(screen=="atlas")
        {
            Text(260,46,"Атлас мира",32);
            Btn(580,15,183,"Велиград",()=>Go("map"));
            Btn(776,15,163,"Тесты",()=>Go("test"));
            Btn(954,15,236,"Новый мир",()=>Go("reroll"));
            WorldMap();
        }
        else
        {
            Btn(240,15,166,"Мир",()=>Travel("atlas"));
            if(screen=="town")
            {
                Btn(420,15,335,Region.Name,()=>Travel("region"));
                Text(777,45,City.Name,30,Gold,false,410);
                TownMap();
            }
            else
            {
                Text(442,45,Region.Name,32,Gold);
                RegionMap();
            }
        }
        Text(34,682,screen switch{
            "atlas"=>"Коснись региона, чтобы узнать о нём",
            "region"=>"Выбери город на карте или в списке. Корона обозначает столицу.",
            _=>"Коснись номера на плане или названия в списке."},24,Muted,false,915);
        Text(1194,682,$"Мир  № {atlas.Seed}",23,Gold,true,390); 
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
    void WorldMap()
    {
        for(int i=0;i<6;i++)Polygon(atlas.Lands[i].Border,atlas.Lands[i].Land.Color,Bg,4);
        if(regionId>=0)Polygon(Region.Border,Region.Land.Color,Gold,5);
        var r=new Random(atlas.Seed);
        for(int i=0;i<255;i++)
        {
            var p=new PointF(r.Next(48,925),r.Next(132,610));
            int k=atlas.Hit(p);
            if(k<0 || atlas.Hit(new(p.X+15,p.Y+12))!=k || atlas.Hit(new(p.X-15,p.Y-12))!=k)continue;
            Terrain(atlas.Lands[k],p.X,p.Y,.68f);
        }
        foreach(var l in atlas.Lands)
        {
            float x=l.Site.X,y=l.Site.Y;
            bool chosen=regionId>=0 && l==Region;
            Box(x-102,y-33,204,66,chosen?Gold:Bg);
            Text(x,y-11,l.Name,23,chosen?Bg:White,true,190);
            Text(x,y+15,$"{l.Towns.Length} города".Replace("5 города","5 городов"),18,chosen?Bg:Muted,true);
        }
        if(regionId<0)
        {
            Text(1000,148,"Земли Эйрдана",36,Gold);
            Text(1000,203,"6 регионов   /   "+atlas.Lands.Sum(l=>l.Towns.Length)+" городов",25);
            for(int i=0;i<6;i++)
            {
                int k=i;
                Btn(991,250+i*63,405,atlas.Lands[i].Name,()=>{regionId=k;cityId=wardId=0;Travel("atlas");},atlas.Lands[i].Land.Color,55);
            }
            return;
        }
        Text(998,139,Region.Name,34,Gold,false,390);
        Text(998,182,Region.Prosperity+"   •   "+Region.Population.ToString("N0")+" чел.",23,White,false,394);
        void Row(int y,string key,string value)
        {
            Text(998,y,key,19,Muted);Text(998,y+29,value,24,White,false,392);
        }
        Row(231,"МЕСТНОСТЬ",Region.Land.Terrain);
        Row(299,"КУЛЬТУРА",Region.Culture);
        Row(367,"ТОВАРЫ",Region.Goods);
        Row(435,"ВРАГИ",Region.Enemies);
        Row(503,"СТОЛИЦА",Region.Towns[0].Name);
        Btn(991,563,405,"Отправиться в регион",()=>Travel("region"),Gold);
    }
    void Ground(int localSeed,bool city)
    {
        Box(22,96,934,550,Region.Land.Color);
        var r=new Random(localSeed);
        for(int i=0;i<195;i++)
        {
            int x=r.Next(48,925),y=r.Next(120,619);
            if(city && Math.Pow((x-485)/1.55,2)+Math.Pow(y-370,2)<Math.Pow(City.Radius+20,2))continue;
            if(!city && Region.Towns.Any(t=>t.Site.D2(new(x,y))<60*60))continue;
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
    void RegionMap()
    {
        Ground(Region.Seed,false);
        var towns=Region.Towns;
        for(int i=1;i<towns.Length;i++)
        {
            var p=towns[i].Site;
            var near=towns.Take(i).MinBy(v=>v.Site.D2(p)).Site;
            var mid=p.Mix(near,.5f);
            mid=new(mid.X+towns[i].Seed%61-30,mid.Y+towns[i].Seed%53-26);
            Line(p,mid,10,0x5c4832);Line(mid,near,10,0x5c4832);
            Line(p,mid,5,0xe2c181);Line(mid,near,5,0xe2c181);
        }
        Text(996,137,City.Name,34,Gold,false,393);
        Text(996,181,(cityId==0?"Столица":"Город")+"   •   "+City.Residents.ToString("N0")+" чел.",25);
        Text(996,219,City.Defense+"   /   "+Region.Land.Craft,22,Muted,false,398);
        for(int i=0;i<towns.Length;i++)
        {
            int k=i;
            var t=towns[i];
            float x=t.Site.X,y=t.Site.Y;
            if(k==cityId)Dot(x,y,36,Gold);
            Dot(x,y,30,Bg);
            for(int j=-1;j<=1;j++)
                Box(x+12*j-5,y-12+Math.Abs(j)*6,10,23-Math.Abs(j)*6,i==0?Gold:White,1);
            if(i==0)
            {
                Polygon([new(x-17,y-47),new(x-7,y-39),new(x,y-51),new(x+7,y-39),new(x+17,y-47),
                    new(x+13,y-30),new(x-13,y-30)],Gold,Bg);
            }
            Box(x-89,y+30,178,42,Bg);
            Text(x,y+51,t.Name,23,k==cityId?Gold:White,true,166);
            Btn(991,256+i*60,405,i==0?t.Name+"   •   столица":t.Name,()=>{
                cityId=k;wardId=0;Travel("region");
            },k==cityId?Blue:Soft,53);
        }
        Btn(991,566,405,"Войти в город",()=>{wardId=0;Travel("town");},Gold);
    }
    void TownMap()
    {
        var t=City;
        Ground(t.Seed,true);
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
