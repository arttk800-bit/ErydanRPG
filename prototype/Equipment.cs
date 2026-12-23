namespace Eirdan;

public record Weapon(string Name,int Damage,int Reach,bool Both=false);
public class Equipment
{
    public static readonly Weapon[] Items=[
        new("Меч",22,1),new("Топор",26,1),new("Двуручник",36,1,true),new("Лук",19,6,true),
        new("Посох",17,2,true),new("Кинжал",15,1),new("Щит",6,1),new("Кинжал",15,1)];
    public const int Pack=0,Shared=1,Camp=2,Right=3,Left=4;
    public int[] Slots=new int[Items.Length];
    public int Look;
    public Equipment(int job,int look=0)
    {
        Look=look;
        Slots[job switch{1=>3,2=>4,3=>5,_=>0}]=Right;
        if(job==0)Slots[6]=Left;
        if(job==3)Slots[7]=Left;
    }
    public int Hand(int hand)=>Array.IndexOf(Slots,hand);
    public bool Both=>Hand(Right)>=0 && Items[Hand(Right)].Both;
    public void Move(int id,int to)
    {
        if(id<0||id>=Items.Length||to<0||to>Left)return;
        if(to>=Right)
        {
            if(Items[id].Both)to=Right;
            bool clear=Both||Items[id].Both;
            for(int i=0;i<Slots.Length;i++)
                if(Slots[i]==to || clear && Slots[i]>=Right)Slots[i]=Pack;
        }
        Slots[id]=to;
    }
    public string Save()=>string.Join(',',Slots.Append(Look));
    public void Load(string data)
    {
        var a=data.Split(',').Select(int.Parse).ToArray();
        if(a.Length!=9||a.Take(8).Any(v=>v<0||v>Left)||a.Count(v=>v==Right)>1||a.Count(v=>v==Left)>1)return;
        Slots=a[..8];Look=a[8];
    }
    public Weapon Attack
    {
        get
        {
            var weapons=Items.Where((v,i)=>Slots[i]>=Right&&i!=6).OrderByDescending(v=>v.Damage).ToArray();
            if(weapons.Length==0)return new("Кулаки",8,1);
            return weapons[0] with{Damage=weapons[0].Damage+(weapons.Length>1?weapons[1].Damage/3:0)};
        }
    }
}
public class Identity
{
    public static readonly string[] Names=["Сила","Ловкость","Телосложение","Выносливость","Интеллект","Восприятие","Воля","Харизма"];
    static readonly int[][] Base=[
        [15,10,14,14,7,9,12,9],[10,14,10,12,9,16,10,9],[6,9,8,9,17,11,15,10],
        [10,16,10,13,10,13,8,10],[10,10,10,10,10,10,10,10]];
    public readonly int[] Values;
    public int Look;
    public Identity(int job,int seed,bool hero=false)
    {
        var r=new Random(seed);
        Look=r.Next(100000);
        Values=Base[job].Select(v=>v+(hero?0:r.Next(-2,3))).ToArray();
    }
    public Role Armed(int job,Equipment gear)
    {
        var r=Professions.Classes[job];var w=gear.Attack;
        return r with{Power=w.Damage+Values[w.Reach>1?5:0]/3-3,Reach=w.Reach,
            Armor=r.Armor+(gear.Slots[6]>=3?10:0),Speed=Values[1]};
    }
}
