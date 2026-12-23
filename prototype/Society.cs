namespace Eirdan;

public record Sighting(int Who,int Place,int Minute);
public class Person
{
    public int Id,Age,Group,Home,Class,Honor,Trust,Respect,Fear,Liking,LastGift=-1;
    public string Name,Role,Trade,Temper;
    public bool Met;
    public List<Sighting> Memory=[];
    public void Saw(int id,int place,int time)
    {
        if(id==Id)return;
        int i=Memory.FindIndex(m=>m.Who==id);
        if(i>=0)Memory.RemoveAt(i);
        Memory.Insert(0,new(id,place,time));
        if(Memory.Count>16)Memory.RemoveAt(16);
    }
    public string Attitude=>Fear>=3?"Боится":Trust<0?"Не доверяет":Trust>=4?"Доверяет":Liking>0?"Расположен":Met?"Знакомый":"Незнакомец";
}
public class Purse
{
    public int Coins;
    public int[] Stock=new int[Society.Goods.Length];
}
public class Society
{
    public static readonly string[] Goods=["Хлеб","Рыба","Меха","Железо","Кожа","Соль","Травы","Вино","Пряности","Зерно","Воск","Уголь"];
    static readonly int[] Prices=[3,5,35,15,18,16,12,25,80,2,9,8];
    static readonly string[] Names=["Велес","Гордей","Ивор","Эльрик","Мирон","Дорин","Седой","Альрик","Фенн","Яромир","Кай","Бран","Руан","Гарт","Ратмир","Роланд","Север","Тихон","Борис","Равен"];
    static readonly string[] ByNames=["Камень","Лис","Сыч","Ясень","Клён","Снег","Бродник","Сокол","Дрозд","Ворон","Уголёк","Кремень","Щур","Шрам","Рысь","Тур","Дуб","Зубр","Ветер","Скиталец"];
    public readonly List<Person> People=[];
    public readonly Dictionary<int,List<Person>> Members=[];
    public readonly Dictionary<int,Purse> Shops=[];
    public readonly int[] Reputation=new int[6],Fame=new int[6],History=new int[24];
    public readonly Purse Player=new(){Coins=120};
    public readonly List<string> Notes=[];
    public readonly Journey World;
    readonly Atlas atlas;
    int lastReport=-1;
    public string Report=""; public int ReportRegion=-1;
    public void Reactions()
    {
        int now=World.Minutes;
        if(now%10!=0)return;
        for(int i=0;i<World.Groups.Count;i++)
        {
            var g=World.Groups[i];
            if(g.Gone)continue;
            int zone=World.Zone[g.Cell];
            if(g.Kind<2 && Reputation[zone]<=-8 && g.Position.D2(World.Hero.Position)<45*45 &&
                Journey.At(g.Goal).D2(World.Hero.Position)<Journey.At(g.Goal==g.A?g.B:g.A).D2(World.Hero.Position))
            {
                World.Route(g,g.Goal==g.A?g.B:g.A);
            }
            if(g.Kind!=3 || lastReport>=0 && now-lastReport<180)continue;
            var target=World.Groups.FindIndex(c=>!c.Gone && c.Kind<2 && c.Cell==g.Cell);
            if(target<0)continue;
            var victim=Members[target][0];
            var bandit=Members[i][^1];
            var bag=Shops[victim.Id];
            int item=Array.FindIndex(bag.Stock,n=>n>0);
            if(item<0)continue;
            bag.Stock[item]--;
            lastReport=now;ReportRegion=zone;
            bandit.Honor--;History[i]-=2;
            Report=$"День {now/1440+1}. {victim.Name} обвиняет {bandit.Name} в краже. Пропало • {Goods[item]}.";
        }
    }
    public static int City(int cell)=>100000+cell;
    public Society(Atlas a,Journey w)
    {
        World=w;atlas=a;
        var rng=new Random(a.Seed^6801);
        var names=(from n in Names from b in ByNames select n+" "+b).OrderBy(_=>rng.Next()).ToArray();
        void Fill(int key,int cell,int count,int kind)
        {
            var list=Members[key]=[];
            for(int j=0;j<count;j++)
            {
                string trade=kind switch{0=>"Земледелец",1=>j==0?"Купец":"Охранник",2=>"Дружинник",3=>"Налётчик",
                    _=>new[]{"Купец","Кузнец","Лекарь","Трактирщик","Пекарь","Охотник","Плотник","Гончар"}[j]};
                string role=kind==4?"Горожанин":j==0?"Командир":j==1?"Боец":j==2?"Разведчик":"Снабженец";
                var p=new Person{Id=People.Count,Name=names[People.Count],Age=rng.Next(18,68),Group=key,Home=w.Zone[cell],
                    Trade=trade,Role=role,Class=kind switch{3=>3,2=>0,4=>4,_=>j%2},
                    Temper=new[]{"Осторожный","Прямой","Общительный","Замкнутый"}[rng.Next(4)],
                    Honor=rng.Next(-1,4)+(kind==3?-8:0)};
                People.Add(p);list.Add(p);
                if(trade=="Купец" || j==0 && kind==0)
                {
                    var shop=Shops[p.Id]=new(){Coins=rng.Next(85,460)};
                    for(int i=0;i<Goods.Length;i++)shop.Stock[i]=kind==0&&i>1?0:rng.Next(1,10);
                }
            }
        }
        for(int i=0;i<w.Groups.Count;i++)
        {
            var g=w.Groups[i];Fill(i,g.A,g.Count,g.Kind);
        }
        foreach(var s in w.Sites.Where(s=>s.City>=0))Fill(City(s.Cell),s.Cell,6+a.Lands[s.Region].Wealth/2,4);
        Members[0][0].Name="Барсук";Members[0][1].Name="Корбин";
        Members[City(w.Groups[0].A)][1].Name="Горбун";
        Observe();
    }
    public bool Alive(Person p)=>p.Group>=100000||!World.Groups[p.Group].Gone;
    public int Profile(int group)=>(int)Members[group].Average(p=>p.Honor)+Members[group][0].Honor+History[group];
    public void NewLife()
    {
        foreach(var p in People){p.Met=false;p.Trust=p.Liking=p.Respect=p.Fear=0;p.LastGift=-1;}
        Array.Clear(Reputation);Array.Clear(Fame);Notes.Clear();Player.Coins=120;Array.Clear(Player.Stock);
    }
    public void Observe()
    {
        // Only people at the same stop share observations.
        for(int i=0;i<World.Groups.Count;i++)
        {
            var g=World.Groups[i];
            if(g.Gone || g.Wait>1 || !Members.TryGetValue(City(g.Cell),out var locals))continue;
            foreach(var p in Members[i])
            foreach(var q in locals)
            {
                p.Saw(q.Id,g.Cell,World.Minutes);q.Saw(p.Id,g.Cell,World.Minutes);
            }
        }
    }
    public string Recall(Person p,int who)
    {
        var m=p.Memory.Find(s=>s.Who==who);
        if(m==null)return "Не припомню такой встречи.";
        if(p.Trust<0)return "Тебе я ничего не скажу.";
        string where=World.Sites.First(s=>s.Cell==m.Place).Name;
        string line=$"{People[who].Name} • {where}, день {m.Minute/1440+1}, {m.Minute/60%24:00}:{m.Minute%60:00}";
        Note($"{p.Name} → {line}");
        return "Видел лично. "+line;
    }
    public void Note(string line)
    {
        Notes.Remove(line);Notes.Insert(0,line);
        if(Notes.Count>60)Notes.RemoveAt(60);
    }
    public string Greet(Person p)
    {
        if(Reputation[World.Zone[World.Hero.Cell]]<=-8){p.Met=true;return "Я наслышан о нападениях. Торговать с тобой не стану."; }
        if(p.Met)return p.Trust<0?"Нам не о чем говорить.":"Снова ты. Что хотел узнать?";
        p.Met=true;p.Trust+=p.Temper=="Общительный"?2:1;
        return $"Зовут меня {p.Name}. Родом из края {atlas.Lands[p.Home].Name}.";
    }
    public bool Help(Person p)
    {
        int day=World.Minutes/1440;
        if(!p.Met||Player.Coins<5||p.LastGift==day)return false;
        Player.Coins-=5;p.LastGift=day;p.Trust++;p.Liking+=2;p.Respect++;
        int z=World.Zone[World.Hero.Cell];Reputation[z]++;Fame[z]++;
        return true;
    }
    public void Attack(int group)
    {
        int z=World.Zone[World.Groups[group].Cell];
        foreach(var p in Members[group]){p.Fear+=4;p.Trust-=6;p.Liking-=6;}
        var witnesses=World.Groups.Where((g,i)=>i!=group&&!g.Gone&&g.Position.D2(World.Hero.Position)<45*45).ToArray();
        bool observed=witnesses.Length>0||World.Sites.Any(s=>s.City>=0&&Journey.At(s.Cell).D2(World.Hero.Position)<24*24);
        if(observed)
        {
            Fame[z]+=3;Reputation[z]+=World.Groups[group].Kind==3?2:-10;
        }
        Note($"День {World.Minutes/1440+1} • нападение на отряд {Members[group][0].Name} • "+(observed?"есть свидетели":"без сторонних свидетелей"));
    }
    public int Price(Person p,int item,bool buying)
    {
        int z=World.Zone[World.Hero.Cell];
        bool local=atlas.Lands[z].Land.Goods.Split('|').Contains(Goods[item]);
        int basis=Prices[item]*(local?75:105+(z*13+item*7)%27);
        int discount=Math.Clamp(Reputation[z]+p.Trust,-20,12);
        return Math.Max(1,basis*(buying?115-discount:78+discount)/10000);
    }
    public bool Deal(Person p,int item,bool buying)
    {
        if(Reputation[World.Zone[World.Hero.Cell]]<=-8||p.Trust<0||!p.Met||!Alive(p)||!Shops.TryGetValue(p.Id,out var shop)||item<0||item>=Goods.Length)return false;
        int price=Price(p,item,buying);
        var from=buying?shop:Player;var to=buying?Player:shop;
        if(from.Stock[item]<=0||to.Coins<price)return false;
        from.Stock[item]--;to.Stock[item]++;from.Coins+=price;to.Coins-=price;
        return true;
    }
    public string Save()
    {
        using var stream=new MemoryStream();
        using var b=new BinaryWriter(stream);
        void Values(params int[] a){foreach(int n in a)b.Write(n);}
        void Money(Purse cash){b.Write(cash.Coins);Values(cash.Stock);}
        Values(1,atlas.Seed,People.Count,lastReport);b.Write(Report);b.Write(ReportRegion);Values(Reputation);Values(Fame);Values(History);Money(Player);
        foreach(var p in People)
        {
            b.Write(p.Met);Values(p.Honor,p.Trust,p.Respect,p.Fear,p.Liking,p.LastGift,p.Memory.Count);
            foreach(var m in p.Memory)Values(m.Who,m.Place,m.Minute);
            if(Shops.TryGetValue(p.Id,out var cash))Money(cash);
        }
        b.Write(Notes.Count);foreach(var n in Notes)b.Write(n);
        b.Flush();return Convert.ToBase64String(stream.ToArray());
    }
    public void Load(string data)
    {
        using var b=new BinaryReader(new MemoryStream(Convert.FromBase64String(data)));
        int Read()=>b.ReadInt32();
        void Values(int[] a){for(int i=0;i<a.Length;i++)a[i]=Read();}
        void Money(Purse cash){cash.Coins=Read();Values(cash.Stock);}
        if(Read()!=1||Read()!=atlas.Seed||Read()!=People.Count)throw new InvalidDataException();
        lastReport=Read();Report=b.ReadString();ReportRegion=Read();Values(Reputation);Values(Fame);Values(History);Money(Player);
        foreach(var p in People)
        {
            p.Met=b.ReadBoolean();p.Honor=Read();p.Trust=Read();p.Respect=Read();p.Fear=Read();p.Liking=Read();p.LastGift=Read();
            p.Memory.Clear();for(int n=Read();n>0;n--)p.Memory.Add(new(Read(),Read(),Read()));
            if(Shops.TryGetValue(p.Id,out var cash))Money(cash);
        }
        Notes.Clear();for(int n=Read();n>0;n--)Notes.Add(b.ReadString());
    }
}
