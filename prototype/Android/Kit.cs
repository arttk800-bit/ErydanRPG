namespace Eirdan;

public partial class Client
{
    Equipment gear=new(0);
    int picked;
    Identity IdentityOf(Person p)=>new(p.Class,unchecked(atlas.Seed+p.Id*127));
    static readonly int[] Hair=[0x302320,0x793f2a,0xd18c45,0x9a4933,0xd1cac0,0x41384b];
    static readonly int[] Skin=[0xe4b38a,0xa26548,0xce9063,0xf2c8a9];
    void Portrait(float x,float y,float s,int look,int cloth)
    {
        bool longHair=look%2==1;
        int hair=Hair[look/2%Hair.Length],skin=Skin[look/12%4],style=look/48%4;
        void D(float a,float b,float r,int c)=>Dot(x+a*s,y+b*s,r*s,c);
        void B(float a,float b,float w,float h,int c,float r=4)=>Box(x+a*s,y+b*s,w*s,h*s,c,r*s);
        B(-48,15,96,36,Bg,19);B(-45,17,90,30,cloth,16);
        B(-15,8,30,24,skin);
        if(longHair)B(-36,-30,72,65,hair,16);
        B(-29,-39,58,60,skin,style==1?10:21);
        B(-30,-45,60,20,hair,10);
        if(style==0)D(-13,-31,17,hair);
        if(style==1)D(12,-44,14,hair);
        if(style==2)for(int j=-2;j<=2;j++)D(j*11,-35,12,hair);
        if(style==3)B(-31,-41,12,39,hair);
        if(!longHair&&look/192%2==1){B(-24,4,48,21,hair,9);B(-9,6,18,4,skin);}
        for(int i=-1;i<=1;i+=2)
        {
            B(i*12-7,-18,14,4,hair);D(i*12,-8,4,White);D(i*12,-8,2.7f,Bg);
            D(i*29,28,5,Gold);
        }
        B(-7,9,14,2,Bg);B(-3,24,6,16,Gold);
    }
    void Kit()
    {
        Text(265,46,"Снаряжение",30,Gold);
        Btn(946,15,240,"К герою",()=>Go("hero"));
        Box(30,99,430,595);
        Portrait(245,193,1.5f,gear.Look,Blue);
        Btn(49,281,170,gear.Look%2==0?"Мужской":"Женский",()=>{gear.Look^=1;SaveRoad();});
        Btn(233,281,206,"Внешность",()=>{gear.Look=Random.Shared.Next(50000)*2+gear.Look%2;SaveRoad();});
        var stats=new Identity(road.ClassId,0,true);
        for(int j=0;j<8;j++)
        {
            Text(55,377+39*j,Identity.Names[j],23,Muted);
            Text(399,377+39*j,stats.Values[j].ToString(),24,Gold,true);
        }
        string[] labels=["Сумка","Отряд","Сундук","Правая","Левая"];
        for(int i=0;i<8;i++)
        {
            int k=i;
            var w=Equipment.Items[i];
            Btn(485+i%2*466,103+i/2*82,451,w.Name+"   /   "+(w.Both&&gear.Slots[i]==3?"Обе руки":labels[gear.Slots[i]]),()=>picked=k,picked==i?Gold:gear.Slots[i]>=3?Blue:Soft,70);
        }
        var item=Equipment.Items[picked];
        Text(494,462,$"{item.Name}   •   Урон {item.Damage}   •   Дальность {item.Reach}   •   "+(item.Both?"2 руки":"1 рука"),25);
        var role=stats.Armed(road.ClassId,gear);
        Text(494,505,$"В бою   /   {gear.Attack.Name}    Урон {role.Power}    Броня {role.Armor}    Дальность {role.Reach}",24,Gold);
        for(int i=0;i<labels.Length;i++)
        {
            int k=i;
            Btn(485+i*186,546,177,labels[i],()=>{gear.Move(picked,k);SaveRoad();},i>=3?Blue:Soft);
        }
        Text(491,646,"Выбери предмет и куда его переместить. Парное оружие усиливает удар.",22,Muted,false,922);
    }
}
