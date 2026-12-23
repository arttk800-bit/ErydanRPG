namespace Eirdan;

public readonly record struct PointF(float X,float Y)
{
    public float D2(PointF p)=>(X-p.X)*(X-p.X)+(Y-p.Y)*(Y-p.Y);
    public PointF Mix(PointF p,float t)=>new(X+(p.X-X)*t,Y+(p.Y-Y)*t);
}
public record Land(string Name,int Color,int Roof,string Terrain,string People,string Goods,string Threats,string Craft,string[] Roots,string[] Ends);
public record Ward(string Name,PointF At);
public record Town(string Name,PointF Site,int Residents,int Wealth,int Seed,Ward[] Wards,PointF[] Homes)
{
    public string Defense=>Wealth switch{0=>"Без стен",1=>"Частокол",_=>"Каменные стены"};
    public int Radius=>Atlas.Radius(Wealth);
}
public record Province(string Name,Land Land,PointF Site,PointF[] Border,int Wealth,int Population,
    string Culture,string Goods,string Enemies,Town[] Towns,int Seed)
{
    public string Prosperity=>new[]{"Бедный край","Скромный достаток","Зажиточный край","Богатый край"}[Wealth];
}
public class Atlas
{
    static readonly Land[] Types=[
        new("Бор",0x3e6952,0xa65c3a,"Еловая тайга","Лесные роды|Союз следопытов","Смола|Меха|Мёд|Кедр","Варги|Лесные изгнанники|Лешие","Смолокурня",["Яро","Бело","Листо","Тихо","Черно"],["бор","град","лес","дол","яр"]),
        new("Кряж",0x67637b,0x697483,"Скалы и рудники","Кланы рудокопов|Горные вольницы","Железо|Уголь|Серебро|Гранит","Тролли|Кобольды|Горные налётчики","Плавильня",["Кар","Тор","Дор","Хель","Бар"],["гар","дун","кард","хольм","грим"]),
        new("Степь",0x988049,0xb97838,"Ковыльная степь","Конные племена|Степные кочевники","Кони|Войлок|Кожа|Просо","Конокрады|Степные орки|Грифоны","Конный двор",["Ту","Ба","Ор","Кыз","Ак"],["ран","дар","таш","кур","тай"]),
        new("Топи",0x536d61,0x83634e,"Торфяные болота","Озёрные общины|Роды лодочников","Торф|Травы|Воск|Угорь","Утопцы|Болотные ведьмы|Топяные змеи","Дом травника",["Мгло","Ому","Бре","Вель","Тре"],["вин","тень","жич","мир","ск"]),
        new("Пустошь",0xab6746,0xc37855,"Пески и оазисы","Караванные дома|Союз оазисов","Соль|Благовония|Стекло|Пряности","Песчаные твари|Разбойники|Скорпионы","Караван-сарай",["Са","Эль","Ха","За","Ру"],["зир","мар","джан","фир","рат"]),
        new("Залив",0x387587,0x447c96,"Приморские холмы","Купеческие гильдии|Морские кланы","Рыба|Жемчуг|Парусина|Коралл","Пираты|Сирены|Береговые гоблины","Верфь",["Вей","Мар","Фаль","Ри","Лан"],["порт","вик","нер","дар","лей"]),
        new("Долина",0x788749,0xb55b42,"Поля и виноградники","Вольные земледельцы|Рыцарские дома","Зерно|Вино|Лён|Сыр","Дезертиры|Грабители|Волки","Мельница",["Ар","Валь","Роз","Мель","Грин"],["ден","фельд","бург","гард","валь"]),
        new("Тундра",0x617f96,0x786057,"Мёрзлые равнины","Оленные пастухи|Северные дружины","Кость|Шкуры|Янтарь|Оленина","Ледяные великаны|Снежные волки|Драугры","Косторезная",["Скаль","Эй","Нор","Бьор","Уль"],["хейм","фьорд","даль","стад","рик"])
    ];
    public readonly int Seed;
    public readonly Province[] Lands;
    // Atlas coordinates are independent of device resolution.
    public Atlas(int seed)
    {
        Seed=seed;
        var rng=new Random(seed);
        var biomes=Types.OrderBy(_=>rng.Next()).Take(6).ToArray();
        int[] wealth=[0,1,2,3,rng.Next(4),rng.Next(4)];
        rng.Shuffle(wealth);
        var sites=Enumerable.Range(0,6).Select(i=>new PointF(
            182+i%3*295+rng.Next(-42,43),235+i/3*263+rng.Next(-42,43))).ToArray();
        PointF[] coast=[new(47,199),new(148,130),new(475,111),new(816,130),new(909,200),
            new(942,378),new(899,554),new(789,624),new(452,637),new(147,619),new(55,552),new(28,372)];
        HashSet<string> names=[];
        Lands=new Province[6];
        for(int i=0;i<6;i++)
        {
            var border=coast;
            foreach(var other in sites.Where(p=>p!=sites[i])) border=Clip(border,sites[i],other);
            var land=biomes[i];
            string[] pool=(from root in land.Roots from suffix in land.Ends select root+suffix)
                .Where(n=>!names.Contains(n)).OrderBy(_=>rng.Next()).ToArray();
            string Pick(string set,int n)=>string.Join(", ",set.Split('|').OrderBy(_=>rng.Next()).Take(n));
            int w=wealth[i], count=rng.Next(3,6);
            var cities=new List<Town>();
            for(int j=0;j<count;j++)
            {
                var place=Locate(rng,cities);
                int grade=j==0?w:Math.Max(0,w-rng.Next(0,3));
                int residents=(int)(new[]{360,1200,3500,9600}[grade]*(j==0?1.6:1)*rng.Next(80,121)/100);
                names.Add(pool[j]);
                cities.Add(BuildTown(pool[j],place,residents,grade,rng.Next(),land,j==0));
            }
            Lands[i]=new(land.Name+" "+pool[count],land,sites[i],border,w,
                cities.Sum(t=>t.Residents)*rng.Next(3,8),Pick(land.People,1),Pick(land.Goods,3),
                Pick(land.Threats,2),cities.ToArray(),rng.Next());
        }
    }
    static PointF Locate(Random rng,List<Town> placed)
    {
        // Choose widely spaced sites, including space for the label below each marker.
        if(placed.Count==0)return new(rng.Next(376,585),rng.Next(283,401));
        var candidates=Enumerable.Range(0,180).Select(_=>new PointF(rng.Next(134,827),rng.Next(174,537)));
        return candidates.MaxBy(p=>placed.Min(t=>Math.Max(Math.Abs(p.X-t.Site.X)/210,Math.Abs(p.Y-t.Site.Y)/126)));
    }
    static PointF[] Clip(PointF[] poly,PointF a,PointF b)
    {
        List<PointF> output=[];
        var prev=poly[^1];
        float Side(PointF p)=>p.D2(a)-p.D2(b);
        foreach(var p in poly)
        {
            float u=Side(prev),v=Side(p);
            if((u<=0)!=(v<=0))output.Add(prev.Mix(p,u/(u-v)));
            if(v<=0)output.Add(p);
            prev=p;
        }
        return output.ToArray();
    }
    public int Hit(PointF p)
    {
        for(int i=0;i<Lands.Length;i++)
        {
            var border=Lands[i].Border;
            var a=border[^1];
            bool inside=true;
            foreach(var b in border)
            {
                if((b.X-a.X)*(p.Y-a.Y)-(b.Y-a.Y)*(p.X-a.X)<-.1f){inside=false;break;}
                a=b;
            }
            if(inside)return i;
        }
        return -1;
    }
    public static int Radius(int grade)=>new[]{145,181,212,237}[grade];
    static Town BuildTown(string name,PointF site,int people,int grade,int seed,Land land,bool capital)
    {
        var r=new Random(seed);
        int radius=Radius(grade);
        string[] places=[capital?(grade<2?"Дом старосты":"Цитадель"):"Ратуша","Торжище",land.Craft,
            grade<2?"Колодец":"Храм", "Казармы", "Гильдия"];
        int n=(grade<2?3:4)+(capital?1:0)+(grade==3?1:0);
        var wards=new List<Ward>{new(places[0],new(485,370))};
        double angle=r.NextDouble()*Math.PI*2;
        for(int j=1;j<n;j++)
        {
            double theta=angle+(j-1)*Math.PI*2/(n-1);
            float dist=radius*r.Next(59,76)/100f;
            wards.Add(new(places[j],new(485+1.55f*dist*(float)Math.Cos(theta),370+dist*(float)Math.Sin(theta))));
        }
        List<PointF> homes=[];
        int target=12+grade*19+(capital?7:0)+r.Next(6);
        for(int j=0;j<6000 && homes.Count<target;j++)
        {
            PointF p=new(485+r.Next(-370,371),370+r.Next(-230,231));
            if(Math.Pow((p.X-485)/1.55,2)+Math.Pow(p.Y-370,2)>Math.Pow(radius-20,2))continue;
            if(wards.Any(w=>w.At.D2(p)<44*44)||homes.Any(h=>h.D2(p)<28*28))continue;
            if(Math.Abs(p.Y-370)<18) continue;
            bool street=false;
            foreach(var w in wards.Skip(1))
            {
                var c=wards[0].At;
                float t=Math.Clamp(((p.X-c.X)*(w.At.X-c.X)+(p.Y-c.Y)*(w.At.Y-c.Y))/c.D2(w.At),0,1);
                if(c.Mix(w.At,t).D2(p)<18*18){street=true;break;}
            }
            if(!street)homes.Add(p);
        }
        return new(name,site,people,grade,seed,wards.ToArray(),homes.ToArray());
    }
}
