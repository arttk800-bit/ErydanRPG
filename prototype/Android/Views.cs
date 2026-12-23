using G=Android.Graphics;
using Microsoft.Xna.Framework;
namespace Eirdan;

public partial class Client
{
    const int Bg=0x101b20,Panel=0x203138,Soft=0x334950,Gold=0xf6ca7a,
        White=0xf6f1dc,Muted=0xacc4bf,Blue=0x286963,Red=0x943f34;
    static G.Color C(int rgb)=>new(unchecked((int)0xff000000)|rgb);
    void Box(float x,float y,float w,float h,int color=Panel,float r=12)
    {
        ink.Color=C(color);canvas.DrawRoundRect(x,y,x+w,y+h,r,r,ink);
    }
    void Dot(float x,float y,float r,int color)
    {
        ink.Color=C(color);canvas.DrawCircle(x,y,r,ink);
    }
    void Text(float x,float y,string value,float size=26,int color=White,bool center=false,float max=1400)
    {
        ink.TextSize=size;ink.Color=C(color);
        ink.TextAlign=center?G.Paint.Align.Center:G.Paint.Align.Left;
        float len=ink.MeasureText(value);
        if(len>max)ink.TextSize*=max/len;
        canvas.DrawText(value,x,y+ink.TextSize*.34f,ink);
    }
    void Btn(int x,int y,int w,string label,Action tap,int color=Soft,int h=64)
    {
        Box(x,y,w,h,color);
        Text(x+w/2,y+h/2,label,26,color==Gold?Bg:White,true,w-18);
        buttons.Add((new(x,y,w,h),tap));
    }
    void Render()
    {
        Text(38,45,"E I R D A N",32,Gold);
        if(screen!="logs")Btn(1210,15,200,"Журнал",Logs);
        switch(screen)
        {
            case "atlas": case "choose": case "hero": case "confirm": case "dead": RoadView();break;
            case "town": case "reroll": DrawAtlas();break;
            case "people":case "dialog":case "book":case "shop":case "perf": SocialView();break;
            case "arenaMenu": ArenaOptions();break;
            case "kit": Kit();break;
            case "map": Map();break;
            case "test": Test();break;
            case "battle": Board();break;
            case "result":
                Text(715,45,"ИТОГ БОЯ    /    SEED "+fight.Seed,26,Muted,true);
                Box(235,130,970,455);
                Text(720,218,new[]{"Победа отряда А","Победа отряда Б","Ничья"}[fight.Result],52,Gold,true);
                Text(720,295,"Раундов  "+Math.Min(80,fight.Round),26,Muted,true);
                Text(720,362,fight.Stats(0),30,White,true);
                Text(720,420,fight.Stats(1),30,White,true);
                if(encounter==null)Btn(430,480,270,"Повторить",()=>Start(auto,worldFight));
                Btn(740,480,270,encounter!=null||worldFight?"На карту":"К тестам",ReturnBattle,Blue);
                break;
            case "logs": LogPage();break;
        }
        if(notice!=""){Box(240,9,950,72,Bg);Text(715,45,notice,26,Gold,true,925);}
    }
    void Map()
    {
        Btn(250,15,203,"К миру",()=>Travel("atlas"),Blue); Text(474,45,"Велиград",25);
        Btn(690,15,210,"Карта  ×"+speed,()=>speed=speed switch{1=>2,2=>4,4=>0,_=>1});
        Btn(920,15,265,"Тесты и отладка",()=>Go("test"),Blue);
        Box(25,94,1140,540,0x405344);
        int Road(int x)=>(int)(400-(x-320)*.23+38*Math.Sin((x-320)*Math.PI/340));
        var rng=new Random(118);
        for(int i=0;i<950;i++)
        {
            int x=rng.Next(53,1130),y=rng.Next(122,610);
            Dot(x,y,rng.Next(2,7),0x485c49);
            if(Math.Abs(y-Road(x))>98 && Math.Sin(.016*x+.013*y)+Math.Sin(.026*y)>.78)
            {
                Dot(x,y,13,0x243e34);Dot(x,y-8,10,0x2d4938);Dot(x-2,y-14,6,0x567052);
            }
        }
        for(int x=36;x<1156;x+=4) Dot(x,Road(x),7,0xa18b60);
        void Site(Vector2 p,string name,int color)
        {
            float x=p.X,y=p.Y;
            Dot(x,y,48,Bg);Dot(x,y,44,color);
            for(int i=-1;i<=1;i++)Box(x+i*18-8,y-18+Math.Abs(i)*10,16,36-Math.Abs(i)*10,White,2);
            Box(x-143,y+55,286,49,Bg);Text(x,y+80,name,24,White,true);
        }
        Site(village,"Велиград",Blue);
        Site(camp,cleared?"Лагерь зачищен":"Лагерь разбойников",Red);
        if(goal!=pos)
            for(int i=1;i<=20;i++){var p=Vector2.Lerp(pos,goal,i/20f);Dot(p.X,p.Y,4,Gold);}
        Dot(pos.X,pos.Y,21,Bg);Dot(pos.X,pos.Y,16,Gold);Dot(pos.X,pos.Y,7,Bg);
        Box(1180,94,233,540);
        Text(1297,140,"Отряд   /   5",28,Gold,true);
        for(int i=0;i<5;i++)Text(1297,199+i*49,Battle.Roles[i].Name,25,White,true);
        Text(1297,480,cleared?"Путь свободен":"Угроза в долине",23,Muted,true);
        Btn(1193,536,206,"Новый поход",()=>{pos=goal=village;cleared=false;seed++;Save();});
        if(Vector2.Distance(pos,camp)<78)Btn(35,646,450,cleared?"Снова в бой":"Атаковать лагерь",()=>{goal=pos;Start(false,true);},Red);
        else if(Vector2.Distance(pos,village)<78) Btn(35,646,450,"Велиград • тренировка",()=>{goal=pos;Start(false);},Blue);
        else Text(45,675,"Коснись карты для движения",25,White);
        Text(520,675,speed==0?"Пауза  •  нажми ×0, чтобы продолжить":"Золотой маркер — твой отряд. Подойди к локации.",25,Muted);
    }
    void Test()
    {
        Btn(255,15,260,"Экшен-арена",()=>ArenaMenu("test"),Blue);
        Btn(552,15,162,"Замеры",()=>Go("perf"));Btn(981,15,200,"Карта",()=>Go("atlas"));Btn(730,15,235,"Велиград",()=>Go("map"));
        Box(30,99,1380,195);
        for(int s=0;s<2;s++)
        {
            Text(74,151+s*85,s==0?"А":"Б",30,Gold,true);
            for(int j=0;j<5;j++)
            {
                int i=s*5+j;
                Btn(116+j*256,119+s*85,244,roster[i]<0?"—":Battle.Roles[roster[i]].Name+(roster[i]>=5?" • герой":""),()=>{
                    roster[i]=(roster[i]+2)%(Battle.Roles.Length+1)-1;
                    if(!roster.Skip(safeSide(i)).Take(5).Any(k=>k>=0))roster[i]=0;
                },s==0?Blue:Red);
            }
        }
        static int safeSide(int i)=>i/5*5;
        Btn(32,313,78,"−",()=>seed=Math.Max(1,seed-1));
        Text(235,345,"Seed  "+seed,26,Gold,true);
        Btn(362,313,78,"+",()=>seed++);
        Btn(455,313,270,"Камни   "+rocks,()=>rocks=(rocks+3)%18);
        Btn(745,313,295,"Сыграть за А",()=>Start(false),Blue);
        Btn(1060,313,346,"Смотреть ИИ × ИИ",()=>Start(true),Blue);
        Text(36,423,"Серия боёв",26,Muted);
        if(job==null)
            for(int i=0,n=1;i<4;i++,n*=10)
            {
                int count=n;
                Btn(260+290*i,392,275,"× "+n,()=>Sim(count),Gold);
            }
        else Text(265,424,$"Расчёт   {done} / {total}",28,Gold);
        Box(30,478,1380,218);
        int y=521;
        foreach(string row in (summary==""?"Коснись бойца, чтобы сменить класс или убрать его.\nСерия использует последовательные seed. Состав и итоги пишутся в журнал.\nВ бою за А ход отряда Б выполняется автоматически.":summary).Split('\n'))
        {Text(60,y,row,26,White,false,1310);y+=62;}
    }
    void LogPage()
    {
        Text(290,45,"Журнал событий",30);
        Btn(643,14,290,filter==0?"Все события":"Только ошибки",()=>{filter=1-filter;page=0;});
        Btn(950,14,249,"Скачать .txt",()=>notice=Journal.Export(host.ContentResolver),Blue);
        Btn(1210,14,200,"Назад",()=>Go(back));
        var rows=lines.Where(l=>filter==0 || l.Contains("ERROR") || l.Contains("CRITICAL") || l.Contains("WARNING")).ToArray();
        Box(25,95,1390,520);
        int y=122;
        foreach(var line in rows.Skip(page*13).Take(13))
        {Text(43,y,line,22,White,false,1350);y+=39;}
        if(rows.Length==0)Text(720,350,"Записей нет",32,Muted,true);
        Btn(28,637,190,"Новее",()=>page=Math.Max(0,page-1));
        Text(365,669,$"{page+1} / {Math.Max(1,(rows.Length+12)/13)}",26,Gold,true);
        Btn(500,637,190,"Старее",()=>{if((page+1)*13<rows.Length)page++;});
        Btn(1150,637,260,"Очистить",()=>{Journal.Clear();lines=[];page=0;},Red);
    }
    void Board()
    {
        var b=fight;
        var a=b.Actor;
        bool manual=!paused && !auto && a.Team==0;
        Text(265,45,$"Раунд {b.Round}     /     {a.Name}     /     {b.AP} ОД",28);
        Btn(845,15,155,paused?"Дальше":"Пауза",()=>paused=!paused);
        Btn(1010,15,185,auto?"ИИ вкл.":"ИИ выкл.",()=>auto=!auto,auto?Blue:Soft);
        using var shape=new G.Path();
        for(int p=0;p<Battle.Count;p++)
        {
            var (x,y)=Battle.Center(p);
            var u=b.At(p);
            bool target=manual && u!=null && b.CanHit(u);
            shape.Reset();
            shape.MoveTo(x,y-45);shape.LineTo(x+39,y-22);shape.LineTo(x+39,y+22);
            shape.LineTo(x,y+45);shape.LineTo(x-39,y+22);shape.LineTo(x-39,y-22);shape.Close();
            ink.Color=C(u==a?Gold:target?0xe18b66:manual && !b.Special && b.CanMove(p)?0x588f7a:manual && b.InRange(p)?0x375983:Panel);
            canvas.DrawPath(shape,ink);
            if(b.Rocks.Contains(p))
            {
                Dot(x-9,y+6,21,0x596360);Dot(x+9,y-6,17,0x839087);Dot(x-10,y,14,0x77827a);
            }
            if(u==null)continue;
            Dot(x,y-3,31,u.Team==0?Blue:Red);
            Portrait(x,y-6,.48f,u.Look,u.Team==0?Blue:Red);
            if(u.Guard>0)Text(x+24,y-18,"◆",18,Gold,true);
            Box(x-25,y+13,50,5,Bg,1);
            Box(x-25,y+13,50f*u.Hp/u.Job.Health,5,0xa9ea90,1);
            if(target)Text(x,y+27,b.Chance(u)+"%",17,Bg,true);
        }
        Box(1030,94,380,518);
        Text(1054,134,"ХОД   /   "+a.Name,27,Gold);
        Text(1054,178,$"ОЗ {a.Hp}/{a.Job.Health}    Броня {a.Armor}",24);
        Box(1054,207,330,10,Bg);Box(1054,207,3.3f*(100-a.Fatigue),10,0x71d2ae);
        Text(1054,240,$"Силы {100-a.Fatigue}   "+(a.Archetype==2?$"Мана {a.Mana}":"") ,23);
        Text(1054,277,$"Урон {a.Job.Power} ± 3   •   Дальность {b.Reach}",22,Muted);
        if(manual)
        {
            Btn(1049,307,168,"Удар  3",()=>b.Special=false,!b.Special?Blue:Soft);
            Btn(1227,307,168,"Щит  2",()=>b.Defend());
            Btn(1049,380,346,a.Skill+"  4",()=>{if(b.Ready)b.Special=!b.Special;else notice="Нужно 4 ОД, 24 силы, магу 15 маны";},b.Special?Gold:b.Ready?Blue:Soft);
            Line(new(1059,347),new(1079,325),5,White);
            Line(new(1058,337),new(1071,349),3,Gold);
            Polygon([new(1236,328),new(1256,328),new(1254,345),new(1246,352),new(1237,345)],Blue,Gold);
            for(int i=0;i<4;i++){float k=i*MathF.PI/4;float x=12*MathF.Cos(k),y=12*MathF.Sin(k);Line(new(1074-x,412-y),new(1074+x,412+y),3,b.Special?Bg:Gold);}
            Btn(1049,453,346,"Закончить ход",()=>b.EndTurn());
        }
        else Text(1054,380,paused?"Пауза":"Ход компьютера");
        Btn(1049,529,346,"Покинуть бой",ReturnBattle);
        Text(40,650,b.Last,25,White,false,975);
        Text(40,695,"Синий — дальность   •   Красный — цель   •   Зелёный — шаг",22,Muted);
        Text(1054,654,b.Special?"24 силы на приём":"Щит • пол-урона и отдых",22,Gold);
    }
}
