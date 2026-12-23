using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Input.Touch;
namespace Eirdan;

public partial class Client
{
    Journey road;
    Company selected,encounter;
    Landmark place;
    int pace=1,info=-1,lastSave;
    int resumePace=1;
    double clock;
    void PauseRoad(){if(pace>0)resumePace=pace;pace=0;}
    bool follow=true,drag,held;
    float zoom=2.6f,pinch;
    PointF camera,press,last;
    readonly HashSet<Company> warned=[];
    PointF Player=>road.Hero.Position;
    void ResetRoad(bool resume)
    {
        road=new(atlas);
        string data=resume?prefs.GetString("road3",""):"";
        if(data!="")
        {
            try{road.Load(data);}
            catch(Exception e){Journal.Write("ERROR "+e);road=new(atlas);}
        }
        society=new(atlas,road);
        var existing=resume?prefs.GetString("social4",""):"";
        if(existing!="")try{society.Load(existing);}catch(Exception e){Journal.Write("ERROR social "+e);society=new(atlas,road);}
        landscapeSeed=-1;clock=0;resumePace=1;
        gear=new(Math.Max(0,road.ClassId),atlas.Seed%100000);
        if(resume && prefs.Contains("gear5"))try{gear.Load(prefs.GetString("gear5",""));}catch(Exception e){Journal.Write("ERROR gear "+e);}
        regionId=cityId=wardId=0;selected=encounter=null;place=null;info=-1;
        warned.Clear();pace=1;follow=true;camera=Player;lastSave=road.Minutes;
        Travel(road.ClassId<0?"choose":road.Hp<=0?"dead":"atlas");
        Journal.Write($"INFO Eirdan 0.5.0 мир={atlas.Seed} класс={road.ClassId}");
    }
    void SaveRoad()
    {
        if(road==null)return;
        prefs.Edit().PutString("gear5",gear.Save()).PutInt("atlas1.seed",atlas.Seed).PutString("social4",society.Save()).PutString("road3",road.ClassId<0?"":road.Save()).Apply();
    }
    PointF Project(PointF p)=>new(489+(p.X-camera.X)*zoom,371+(p.Y-camera.Y)*zoom);
    PointF Unproject(PointF p)=>new(camera.X+(p.X-489)/zoom,camera.Y+(p.Y-371)/zoom);
    void Scale(float z)
    {
        zoom=Math.Clamp(z,1,6);
        if(zoom==1){camera=new(480,372);follow=false;}
        dirty=true;
    }
    void RoadInput()
    {
        if(viewport.Width<=0)return;
        PointF Coords(Vector2 v)=>new((v.X-viewport.X)*W/viewport.Width,(v.Y-viewport.Y)*H/viewport.Height);
        var touches=TouchPanel.GetState();
        if(touches.Count>=2)
        {
            float span=Vector2.Distance(touches[0].Position,touches[1].Position);
            if(pinch>10 && span>10)Scale(zoom*span/pinch);
            pinch=span;held=false;return;
        }
        pinch=0;
        if(touches.Count==0)return;
        var t=touches[0];var p=Coords(t.Position);
        if(t.State==TouchLocationState.Pressed){press=last=p;drag=false;held=true;}
        if(!held)return;
        if(t.State==TouchLocationState.Released)
        {
            held=false;
            if(!drag)Tap((int)p.X,(int)p.Y);
        }
        else if(press.X<954 && press.Y is >95 and <645 && p.D2(press)>100 && zoom>1)
        {
            drag=true;follow=false;
            camera=new(Math.Clamp(camera.X+(last.X-p.X)/zoom,45,914),Math.Clamp(camera.Y+(last.Y-p.Y)/zoom,119,630));
            last=p;dirty=true;
        }
    }
    void RoadUpdate(double dt)
    {
        if(pace==0)return;
        clock+=dt*pace*4*Journey.Steps;
        while(clock>=1)
        {
            clock--;int old=road.Minutes;
            bool arrived=road.Step();dirty=true;
            if(old!=road.Minutes){society.Observe();society.Reactions();}
            if(follow)camera=Player;
            if(arrived){PauseRoad();clock=0;SaveRoad();notice="Прибыли • пауза";return;}
            if(old==road.Minutes)continue;
            if(road.Minutes-lastSave>=30){SaveRoad();lastSave=road.Minutes;}
            foreach(var g in road.Groups.Where(g=>!g.Gone && g.Kind==3))
            {
                float d=g.Position.D2(Player);
                if(d>900)warned.Remove(g);
                if(d<256 && !warned.Contains(g) && CloseEnough(g.Cell,16) && warned.Add(g))
                {
                    PauseRoad();selected=g;place=null;info=-1;
                    notice="Рядом разбойники • время остановлено";return;
                }
            }
        }
    }
    void Move(int dest)
    {
        if(road.Camping){notice="Сначала сверни лагерь";return;}
        if(!road.Route(road.Hero,dest)){notice="Нет пути по суше. Выбери берег или мост";return;}
        follow=true;camera=Player;if(zoom<2)Scale(2.6f);
        notice="";if(road.Hero.Path.Count==0)PauseRoad();else if(pace==0)pace=resumePace;
        SaveRoad();
    }
    void RoadTap(int x,int y)
    {
        if(x<22||x>955||y<96||y>645)return;
        PointF p=new(x,y),q=Unproject(p);
        var before=place;selected=null;place=null;info=-1;
        if(zoom<1.7f)
        {
            info=atlas.Hit(q);return;
        }
        var site=road.Sites.MinBy(s=>Project(Journey.At(s.Cell)).D2(p));
        float ds=Project(Journey.At(site.Cell)).D2(p);
        var group=road.Groups.Where(g=>!g.Gone).MinBy(g=>Project(g.Position).D2(p));
        float dg=group==null?float.MaxValue:Project(group.Position).D2(p);
        if(ds<625 && (ds<dg || ds==dg && before!=site)){place=site;return;}
        if(dg<625){selected=group;PauseRoad();return;}
        foreach(var s in road.Sites.OrderBy(s=>s.City<0?10:s.City))
        {
            var label=Project(Journey.At(s.Cell));
            if((s.City>=0 || zoom>=3.3f) && Math.Abs(label.X-x)<73 && y-label.Y is >=19 and <=49)
            {place=s;return;}
        }
        if(q.X<0||q.X>950||q.Y<100||q.Y>640)return;
        Move(Journey.Cell(q));
    }
    bool CloseEnough(int goal,float limit)
    {
        if(Player.D2(Journey.At(goal))>limit*limit)return false;
        var probe=new Walker{Cell=road.Hero.Cell};
        return road.Route(probe,goal) && probe.Path.Count<=Math.Ceiling(limit/6);
    }
    void Engage()
    {
        if(selected==null||selected.Gone||!CloseEnough(selected.Cell,20)||road.Camping)
        {notice="Подойди ближе без лагеря";Go("atlas");return;}
        society.Attack(road.Groups.IndexOf(selected));
        encounter=selected;worldFight=false;paused=false;auto=false;delay=.42;
        road.Hero.Halt();pace=0;
        int[] team=Enumerable.Repeat(-1,10).ToArray();
        team[0]=5+road.ClassId;
        for(int i=0;i<encounter.Count;i++)team[5+i]=5+(encounter.Kind switch{3=>3,2=>0,_=>i%2});
        fight=new(atlas.Seed+road.Minutes,team,7,Journal.Write);
        var hero=fight.Units.Single(u=>u.Team==0);
        hero.Look=gear.Look;
        hero.Job=new Identity(road.ClassId,0,true).Armed(road.ClassId,gear);
        hero.Armor=hero.Job.Armor;
        foreach(var u in fight.Units.Where(u=>u.Team==1))
        {
            var member=society.Members[road.Groups.IndexOf(encounter)][u.Id-5];
            u.Look=IdentityOf(member).Look;
        }
        hero.Hp=road.Hp;hero.Parts=road.Parts;
        Go("battle");
    }
    void FinishEncounter()
    {
        road.Hp=fight.Units.Single(u=>u.Team==0).Hp;
        if(fight.Result==0)encounter.Gone=true;
        SaveRoad();
    }
    void ReturnBattle()
    {
        if(encounter==null){Go(worldFight?"map":"test");return;}
        FinishEncounter();selected=encounter=null;Travel(road.Hp<=0?"dead":"atlas");
    }
    void RoadView()
    {
        if(screen=="choose"||screen=="dead")
        {
            bool dead=screen=="dead";
            Text(720,140,dead?"Путник погиб":"Кем начнёшь путь?",44,Gold,true);
            Text(720,206,dead?"Выбери нового героя в этом же мире":"Один герой   •   свободное путешествие",27,Muted,true);
            for(int i=0;i<5;i++)
            {
                int id=i,x=32+278*i;var r=Professions.Classes[i];
                Box(x,260,264,305);
                Text(x+132,315,r.Name,35,Gold,true);
                Text(x+132,384,$"ОЗ {r.Health}   •   Броня {r.Armor}",24,White,true);
                Text(x+132,430,$"Урон {r.Power}   •   Дальность {r.Reach}",23,Muted,true);
                Btn(x+12,473,240,"Выбрать",()=>{if(dead)society.NewLife();road.Begin(id);gear=new(id,atlas.Seed%100000);camera=Player;follow=true;zoom=3;pace=1;Travel("atlas");},Blue);
            }
            return;
        }
        if(screen=="confirm")
        {
            Text(720,220,"Напасть на отряд?",44,Gold,true);
            Text(720,306,$"{selected.Name}   •   {selected.Attitude}   •   {selected.Count} чел.",32,White,true);
            Text(720,375,"Ты начнёшь бой первым. Погибшие не вернутся.",25,Muted,true);
            Btn(340,453,340,"Отмена",()=>Go("atlas"));
            Btn(760,453,340,"Напасть",Engage,Red);return;
        }
        if(screen=="hero")
        {
            Text(232,46,road.Job.Name,26,Gold,false,188);
            Btn(430,15,185,"Снаряжение",()=>Go("kit"),Blue);Btn(626,15,291,"Записи и репутация",()=>Book("hero"));
            Btn(941,15,243,"К карте",()=>Go("atlas"));
            var max=Professions.Body(road.Job);
            for(int i=0;i<6;i++)
            {
                int y=134+i*77;
                Text(245,y,Professions.Parts[i]);Box(484,y-10,500,20);
                Box(484,y-10,500f*road.Parts[i]/max[i],20,Blue);
                Text(1020,y,$"{road.Parts[i]} / {max[i]}");
            }
            Text(720,622,"В лагере восстанавливается 1 ОЗ каждые 15 игровых минут.",25,Muted,true);return;
        }
        Text(238,46,$"День {road.Minutes/1440+1}   {road.Minutes/60%24:00}:{road.Minutes%60:00}",25);
        Btn(482,15,148,"Герой",()=>Go("hero"));
        Btn(644,15,154,"Арена",()=>ArenaMenu("atlas"),Blue);Btn(812,15,141,"Тесты",()=>Go("test"));
        Btn(964,15,221,"Новый мир",()=>Go("reroll"));
        DrawLand();
        RoadPanel();
        Btn(24,646,95,"−",()=>Scale(zoom/1.6f));
        Btn(129,646,95,"+",()=>Scale(zoom*1.6f));
        Btn(236,646,200,"К герою",()=>{follow=true;camera=Player;Scale(3);info=-1;place=null;selected=null;});
        Btn(448,646,163,pace==0?"Пуск":"Пауза",()=>{if(pace==0)pace=resumePace;else PauseRoad();});
        Btn(623,646,116,"× "+pace,()=>pace=pace switch{1=>3,3=>8,_=>1});
        Btn(751,646,200,"Стоп",()=>{road.Hero.Halt();SaveRoad();});
        Btn(975,646,441,road.Camping?"Свернуть лагерь":"Разбить лагерь",()=>{
            if(!road.Camping && road.Bridges.Contains(road.Hero.Cell)){notice="На мосту нельзя разбить лагерь";return;}
            road.Hero.Halt();road.Camping=!road.Camping;SaveRoad();
        },road.Camping?Gold:Blue);
    }
    void RoadPanel()
    {
        Box(975,96,441,539);
        int area=info>=0?info:place?.Region??road.Zone[selected?.Cell??road.Hero.Cell];
        var l=atlas.Lands[area];
        void Row(int y,string s,int color=White,int size=24)=>Text(998,y,s,size,color,false,394);
        Row(138,l.Name,Gold,32);
        Row(185,road.Job.Name+"   •   "+road.Hp+"/"+road.Job.Health+" ОЗ   •   "+(road.Camping?"Лагерь":road.Hero.Path.Count>0?"В пути":"На месте"),Muted);
        if(selected!=null)
        {
            var g=selected;
            Row(259,g.Name+" • "+society.Members[road.Groups.IndexOf(g)][0].Name,Gold,31);Row(305,$"{g.Attitude}   •   {g.Count} чел.");
            Row(368,"Путь к "+road.Sites.First(s=>s.Cell==g.Goal).Name);
            if(CloseEnough(g.Cell,20))Btn(995,397,400,"Состав и торговля",()=>Meet(road.Groups.IndexOf(g),"atlas"),Blue,57);
            else Row(414,"Подойди для разговора",Muted);
            Btn(995,466,400,"Идти к позиции",()=>Move(g.Cell));
            if(CloseEnough(g.Cell,20)&&!road.Camping)
                Btn(995,548,400,"Напасть",()=>{pace=0;if(g.Kind==3)Engage();else Go("confirm");},Red);
            else Row(576,road.Camping?"Сверни лагерь":"Для боя подойди ближе",Muted);
        }
        else if(place!=null)
        {
            var s=place;
            Row(256,s.Name,Gold,31);Row(307,s.Detail);
            Row(364,l.Culture,Muted);Row(412,l.Goods);
            bool near=CloseEnough(s.Cell,10);
            if(!near)Btn(995,548,400,"Отправиться",()=>Move(s.Cell),Gold);
            else if(s.City>=0 && !road.Camping)Btn(995,548,400,"Войти в город",()=>{
                regionId=s.Region;cityId=s.City;wardId=0;road.Hero.Halt();Travel("town");
            },Gold);
            else Row(572,road.Camping?"Сверни лагерь":"Ты на месте",Gold);
        }
        else
        {
            Row(240,l.Prosperity+"   •   "+l.Population.ToString("N0")+" чел.");
            Row(284,l.Land.Terrain);Row(328,l.Culture);
            Row(372,"Товары • "+l.Goods);Row(416,"Угрозы • "+l.Enemies);
            Row(466,"Столица • "+l.Towns[0].Name,Gold);
            if(info>=0)Btn(995,548,400,"К столице региона",()=>{Move(road.Sites.First(s=>s.Region==area&&s.City==0).Cell);info=-1;},Gold);
            else{Row(525,"Касание — идти или осмотреть",Muted);Row(562,"Два пальца — масштаб",Muted);Row(600,"Мир № "+atlas.Seed,Muted,21);}
        }
    }
    Android.Graphics.Bitmap landscape;
    int landscapeSeed=-1;
    void Landscape()
    {
        if(landscapeSeed!=atlas.Seed)
        {
            landscape??=Android.Graphics.Bitmap.CreateBitmap(1920,1320,Android.Graphics.Bitmap.Config.Argb8888);
            var original=canvas;var oldCamera=camera;float oldZoom=zoom;
            using var layer=new Android.Graphics.Canvas(landscape);
            try
            {
                canvas=layer;camera=new(244.5f,185.5f);zoom=2;
                canvas.DrawColor(C(0x162f3a));
            foreach(var l in atlas.Lands)
                Polygon(l.Border.Select(Project),l.Land.Color,Bg,3);
            var rng=new Random(atlas.Seed);
            for(int i=0;i<1000;i++)
            {
                int cell=rng.Next(Journey.N);
                var p=Project(Journey.At(cell));
                if(road.Land(cell))Terrain(atlas.Lands[road.Zone[cell]],p.X,p.Y,Math.Min(1.3f,zoom*.38f));
            }
            foreach(int m in road.Marsh)
            {
                var p=Project(Journey.At(m));
                Dot(p.X,p.Y,32*zoom,0x39584e);
                for(int i=-2;i<=2;i++)
                    Line(new(p.X-12*zoom,p.Y+i*9*zoom),new(p.X+12*zoom,p.Y+i*9*zoom),2,0x769c84);
            }
            foreach(var river in road.Rivers)
            {
                PointF Row(int i)=>Project(new(river[i]*6,i*6));
                for(int i=1;i<river.Length;i++)Line(Row(i-1),Row(i),6*zoom,0x214965);
            }
            foreach(int b in road.Bridges)
            {
                var p=Project(Journey.At(b));
                Box(p.X-9*zoom,p.Y-3*zoom,18*zoom,6*zoom,0xc59865,1);
                Line(new(p.X-9*zoom,p.Y),new(p.X+9*zoom,p.Y),2,Bg);
            }

                landscapeSeed=atlas.Seed;
            }
            finally{canvas=original;camera=oldCamera;zoom=oldZoom;}
        }
        var corner=Project(new(0,0));
        using var rect=new Android.Graphics.RectF(corner.X,corner.Y,corner.X+960*zoom,corner.Y+660*zoom);
        ink.FilterBitmap=true;
        canvas.DrawBitmap(landscape,null,rect,ink);
        if(info>=0)
        {
            var border=atlas.Lands[info].Border;
            for(int i=0;i<border.Length;i++)Line(Project(border[i]),Project(border[(i+1)%border.Length]),3,Gold);
        }
    }
    void DrawLand()
    {
        Box(22,96,934,539,0x162f3a);
        canvas.Save();
        try
        {
            canvas.ClipRect(22,96,956,635);
            bool Visible(PointF p)=>p.X is >0 and <980 && p.Y is >76 and <662;
            Landscape();
            if(zoom<1.7f)
            {
                foreach(var l in atlas.Lands)
                {
                    var p=Project(l.Site);
                    Box(p.X-99,p.Y-31,198,62,Bg);
                    Text(p.X,p.Y-11,l.Name,22,Gold,true,188);
                    Text(p.X,p.Y+14,l.Towns[0].Name,20,White,true,184);
                }
            }
            else
            {
                List<PointF> labels=[];
                foreach(var s in road.Sites.OrderBy(s=>s.City<0?10:s.City))
                {
                    var p=Project(Journey.At(s.Cell));
                    if(!Visible(p))continue;
                    Dot(p.X,p.Y,s==place?22:17,s==place?Gold:Bg);
                    if(s.City>=0)
                    {
                        for(int j=-1;j<=1;j++)Box(p.X+7*j-3,p.Y-10+Math.Abs(j)*5,6,17-Math.Abs(j)*5,s.City==0?Gold:White,1);
                    }
                    else Text(p.X,p.Y,s.Name.StartsWith("Аван")?"⚑":s.Name=="Трясина"?"≈":s.Name.Contains("шахта")||s.Name=="Рудник"?"×":"?",22,White,true);
                    if((s.City>=0||zoom>=3.3f||s==place)&&!labels.Any(q=>Math.Abs(q.X-p.X)<154&&Math.Abs(q.Y-p.Y)<36))
                    {
                        labels.Add(p);Box(p.X-75,p.Y+19,150,30,Bg,6);
                        Text(p.X,p.Y+34,s.Name,19,s.City==0?Gold:White,true,141);
                    }
                }
                foreach(var g in road.Groups.Where(g=>!g.Gone))
                {
                    var p=Project(g.Position);
                    if(!Visible(p))continue;
                    Dot(p.X,p.Y,15,g==selected?Gold:Bg);
                    Dot(p.X,p.Y,12,g.Kind==3?Red:Blue);
                    Text(p.X,p.Y,new[]{"К","Т","Д","Р"}[g.Kind],17,White,true);
                }
            }
            var h=Project(Player);
            Dot(h.X,h.Y,15,Bg);Dot(h.X,h.Y,11,Gold);Dot(h.X,h.Y,4,Bg);
            if(road.Camping)Polygon([new(h.X-22,h.Y+12),new(h.X,h.Y-23),new(h.X+22,h.Y+12)],Gold,Bg,3);
        }
        finally{canvas.Restore();}
    }
}
