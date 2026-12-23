using System.Diagnostics;
namespace Eirdan;

public partial class Client
{
    Society society;
    Person person;
    int company,offset;
    string exitSocial,answer="",bookExit;
    readonly Stopwatch frames=Stopwatch.StartNew();
    int frameCount;
    double fps;
    Task<string> bench;
    string result="Нагрузочный тест не запускался";
    void MonitorFrame()
    {
        frameCount++;
        if(frames.Elapsed.TotalSeconds<1)return;
        fps=frameCount/frames.Elapsed.TotalSeconds;frameCount=0;frames.Restart();
        if(screen=="perf")dirty=true;
    }
    void Measure()
    {
        int seed=atlas.Seed;
        bench=Task.Run(()=>{
            var a=new Atlas(seed);
            var w=new Journey(a);w.Begin(4);
            var s=new Society(a,w);
            var clock=Stopwatch.StartNew();
            for(int i=0;i<1440;i++){w.Tick();s.Observe();s.Reactions();}
            var ms=clock.ElapsedMilliseconds;
            clock.Restart();
            for(int i=0;i<100;i++)w.Route(w.Hero,w.Sites[i%w.Sites.Count].Cell);
            return $"Сутки • {ms} мс     /     100 маршрутов • {clock.ElapsedMilliseconds} мс";
        });
    }
    void Meet(int id,string origin)
    {
        company=id;exitSocial=origin;PauseRoad();Go("people");
    }
    void Book(string origin){bookExit=origin;offset=0;Go("book");}
    void Say(string line)
    {
        answer=line;SaveRoad();Go("dialog");
    }
    void Browse(int length)
    {
        Btn(50,631,215,"Назад по списку",()=>offset=Math.Max(0,offset-6));
        Text(715,663,$"{offset/6+1} / {Math.Max(1,(length+5)/6)}",25,Muted,true);
        Btn(1140,631,245,"Дальше",()=>{if(offset+6<length)offset+=6;});
    }
    void Exchange(int item,bool buy)
    {
        if(!society.Deal(person,item,buy)){notice="Недостаточно товара или денег";return;}
        SaveRoad();
    }
    void SocialView()
    {
        var s=society;
        int z=road.Zone[road.Hero.Cell];
        string Standing(int value)=>value switch{<=-8=>"Дурная слава",<0=>"Настороженность",0=>"Нет молвы",<6=>"Доброе имя",_=>"Почёт"};
        void Header(string title,Action back)
        {
            Text(260,46,title,29,Gold,false,660);
            Btn(959,15,230,"Вернуться",back);
        }
        if(screen=="perf")
        {
            Header("Производительность",()=>Go("test"));
            if(bench?.IsCompleted==true)
            {
                result=bench.IsCompletedSuccessfully?bench.Result:"Ошибка "+bench.Exception?.GetBaseException().Message;
                Journal.Write("INFO benchmark "+result);bench=null;
            }
            Box(48,108,1340,484);
            string[] rows=[$"Отрисовка   {fps:F1} FPS   •   период кадра {1000/Math.Max(fps,1):F1} мс",
                $"Память .NET   {GC.GetTotalMemory(false)/1048576f:F1} МБ    •    сборки мусора   {GC.CollectionCount(0)}",
                $"Люди   {s.People.Count(s.Alive)}    •    отряды   {road.Groups.Count(g=>!g.Gone)}    •    в пути   {road.Groups.Count(g=>!g.Gone&&g.Path.Count>0)}",
                $"Воспоминания   {s.People.Sum(p=>p.Memory.Count)}    •    торговцы   {s.Shops.Count}",
                $"Данные пути и общества   {(road.Save().Length+s.Save().Length)/1024f:F1} КиБ",
                bench==null?result:"Симуляция отдельной копии мира…"];
            for(int i=0;i<rows.Length;i++)Text(90,159+i*74,rows[i],28,i==5?Gold:White,false,1260);
            if(bench==null)Btn(50,614,670,"Сутки мира и 100 маршрутов",Measure,Blue);
            Btn(744,614,640,"Записать замеры",()=>{Journal.Write("INFO "+string.Join(" | ",rows));notice="Записано в журнал";});
            return;
        }
        if(screen=="people")
        {
            var people=s.Members[company];
            bool city=company>=100000;
            Header(city?"Жители • "+City.Name:"Отряд • "+people[0].Name,()=>Go(exitSocial));
            Text(54,128,city?"На площади   •   выбери собеседника":"Молва об отряде   •   "+Standing(s.Profile(company)),26,Muted);
            for(int i=0;i<people.Count;i++)
            {
                var p=people[i];
                int x=46+i%2*687,y=172+i/2*126;
                Box(x,y,660,111);
                Text(x+22,y+33,p.Met||!city?p.Name:p.Role+"  ·  "+(i+1),26,Gold,false,395);
                Text(x+22,y+76,p.Role+"  /  "+p.Trade,22,White,false,400);
                Btn(x+445,y+23,197,"Говорить",()=>{
                    person=p;Say(s.Greet(p));
                },Blue);
            }
            return;
        }
        if(screen=="dialog")
        {
            Header(person.Name+"   •   "+person.Age+" лет",()=>Go("people"));
            Box(48,106,1340,258);
            Text(80,151,$"{person.Role}   /   {person.Trade}   /   {Professions.Classes[person.Class].Name}",26,Gold);
            Text(80,202,person.Temper+"    •    "+person.Attitude,25,Muted);
            Text(80,288,"«"+answer+"»",30,White,false,1270);
            Btn(48,390,656,"Кого ты встречал?",()=>{offset=0;Go("ask");},Blue);
            Btn(731,390,656,"Расскажи о себе",()=>Say($"Я {person.Trade.ToLowerInvariant()}. Мой родной край — {atlas.Lands[person.Home].Name}."));
            Btn(48,475,656,"Что слышно в округе?",()=>Say(s.ReportRegion==z?s.Report:$"Местные товары — {atlas.Lands[z].Goods}. Опасайся тех, кого здесь зовут «{atlas.Lands[z].Enemies}»."));
            Btn(731,475,656,"Помочь • 5 медяков",()=>Say(s.Help(person)?"Спасибо. Я этого не забуду.":"Сегодня уже помогал или не хватает денег."));
            Btn(48,560,656,"Мои записи",()=>Book("dialog"));
            if(s.Shops.ContainsKey(person.Id)&&s.Reputation[z]>-8&&person.Trust>=0)Btn(731,560,656,"Торговать",()=>{offset=0;Go("shop");},Gold);
            else Btn(731,560,656,"Позвать другого",()=>Go("people"));
            return;
        }
        if(screen=="ask")
        {
            Header("Спросить о человеке",()=>Go("dialog"));
            var ids=person.Memory.Select(m=>m.Who).Concat(s.People.Where(p=>p.Met&&p!=person).Select(p=>p.Id)).Distinct().ToArray();
            Text(54,124,"Имена из рассказов собеседника и твоих знакомств",23,Muted);
            if(ids.Length==0)Text(60,225,"Пока не о ком спросить.");
            for(int i=offset;i<Math.Min(ids.Length,offset+6);i++)
            {
                int id=ids[i];
                Btn(54,165+(i-offset)*74,1330,"Ты видел кого-нибудь по имени "+s.People[id].Name+"?",()=>Say(s.Recall(person,id)),Blue);
            }
            Browse(ids.Length);return;
        }
        if(screen=="book")
        {
            Header("Записи • "+s.Player.Coins+" мед.",()=>Go(bookExit));
            var entries=s.Notes.Concat(s.People.Where(p=>p.Met).Select(p=>p.Name+"   •   "+p.Trade+"   •   "+p.Attitude))
                .Concat(Enumerable.Range(0,6).Select(i=>atlas.Lands[i].Name+"    /    "+Standing(s.Reputation[i])+"    /    известность "+s.Fame[i]))
                .Concat(Society.Goods.Select((g,i)=>g+"   × "+s.Player.Stock[i])).ToArray();
            for(int i=offset;i<Math.Min(entries.Length,offset+6);i++)
            {
                int y=110+(i-offset)*84;
                Box(50,y,1335,73);Text(78,y+37,entries[i],25,White,false,1270);
            }
            Browse(entries.Length);return;
        }
        Header("Обмен • "+person.Name,()=>Go("dialog"));
        var cash=s.Shops[person.Id];
        Text(55,124,$"У тебя {s.Player.Coins} мед.     /     У продавца {cash.Coins} мед.     /     Цена за одну единицу",26,Gold);
        for(int i=offset;i<Math.Min(offset+6,Society.Goods.Length);i++)
        {
            int k=i,y=165+(i-offset)*75;
            Text(55,y+31,Society.Goods[i],26);
            Text(277,y+31,$"У тебя {s.Player.Stock[i]}   •   На прилавке {cash.Stock[i]}",24,Muted);
            Btn(713,y,320,"Купить   "+s.Price(person,i,true),()=>Exchange(k,true),Blue);
            Btn(1050,y,329,"Продать   "+s.Price(person,i,false),()=>Exchange(k,false));
        }
        Browse(Society.Goods.Length);
    }
}
