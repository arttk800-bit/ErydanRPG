using System;
using System.Collections.Generic;
using Godot;
using static Godot.Mathf;

public partial class Ford
{
    sealed record Station(Vector3 P,float Radius,Func<string> Label,Action Do);
    readonly List<Station> stations=new();
    readonly List<(Vector3 center,Vector3 size)> furniture=new();
    Station Spot()
    {
        Station best=null;float d=float.MaxValue;
        foreach(var t in stations)
        {
            float distance=pos.DistanceTo(t.P);
            if(distance<t.Radius&&distance<d){best=t;d=distance;}
        }
        return best;
    }
    void StationAt(Vector3 p,string label,Action use,float radius=1.65f)=>stations.Add(new(p,radius,()=>label,use));
    public int BuildMenu=-1;
    public static readonly string[] Projects=["","Дом","Лесопилка","Кузница"];
    public static readonly string[] Effects=["","Отдых и ночлег","Рабочий приносит брёвна","Изготовление товаров"];
    public static readonly string[] Rooms=["Постоялый двор","Мастерская","Дом","Зал дозора"];
    public string Title=>Inside?Rooms[Room]:Site<0?"Лагерь":Region.Sites[Site].Name;
    public string Hint=>Inside?Rank==2?"Уровень II • двойная оплата":"Работа у стола • сундук справа":Site<0?"Стройка у знаков • ресурсы у огня":Site>0?"Фонари у входов • ящики на торгу":"Старая переправа";
    public void CancelBuild(){BuildMenu=-1;panel.QueueRedraw();}
    public void SelectBuild(Vector2 p)
    {
        int slot=BuildMenu;
        CancelBuild();
        int i=FloorToInt((p.Y-200)/102);
        if(Abs(p.X-panel.Size.X*.5f)>395||i<0||i>2)return;
        int kind=i+1;
        if(State.Level(kind)>0){note="Это здание уже есть";toastTime=3;return;}
        if(!Spend(4,2))return;
        State.Plots[slot]=kind;Restart();
    }
    bool Spend(int wood,int stone)
    {
        if(State.Pay(wood,stone))return true;
        toastTime=3;note=$"Нужно древесины: {wood}  •  камня: {stone}";return false;
    }
    void Restart()=>Transition?.Invoke(Room,pos);
    bool BaseOpen(Vector3 v)
    {
        if(Inside?(Abs(v.X)>6.6f||Abs(v.Z)>4.4f):(Abs(v.X)>10||Abs(v.Z)>7.8f))return false;
        foreach(var (center,size) in furniture)
            if(Abs(v.X-center.X)<size.X*.5f+.25f&&Abs(v.Z-center.Z)<size.Z*.5f+.25f)return false;
        return true;
    }
    void Solid(Vector3 c,Vector3 size,string color)
    {
        Box(c,size,color);furniture.Add((c,size));
    }
    readonly List<(OmniLight3D light,float power)> candles=new();
    void Light(Vector3 p,float power=3.1f,float range=5)
    {
        var light=new OmniLight3D{Position=p,OmniRange=range,LightEnergy=power,LightColor=new("ff933f")};
        AddChild(light);
        candles.Add((light,power));
        Part(this,"stone",p,P(.21f,.33f,.21f),"ffb555");
    }
    void Lantern(Vector3 door)
    {
        var p=door+P(.74f,0,0);
        Box(p+P(0,.82f,0),P(.1f,1.64f,.1f),"382920");
        Box(p+P(0,1.91f,0),P(.37f,.09f,.37f),"292522");
        Light(p+P(0,1.65f,0),2.6f,4);
        Box(door+P(0,.044f,0),P(1.25f,.055f,.62f),"895336");
    }
    void Door(Vector3 at,int type)
    {
        Lantern(at);
        StationAt(at,"Войти • "+Rooms[type],()=>Transition?.Invoke(type,P(0,0,3.55f)),1.9f);
    }
    void Doors()
    {
        foreach(var (b,r) in buildings)
        {
            if(r<1.3f)continue;
            var at=b.Position;
            int type;
            if(Abs(at.X)<1){at.Z+=r+.55f;type=Site switch{3 or 8 or 11=>1,1 or 4 or 5=>3,6 or 9=>0,_=>2};}
            else {at.X-=Sign(at.X)*(r+.55f);type=at.X<0?0:1;}
            Door(at,type);
        }
    }
    void Hearth(Vector3 p)
    {
        for(int i=0;i<12;i++)
        {
            float a=Tau*i/12;
            Part(null,"stone",p+P(.67f*Sin(a),.18f,.67f*Cos(a)),P(.45f,.39f,.39f),"56545a");
        }
        furniture.Add((p,P(1.2f,1,1.2f)));
        for(int j=0;j<6;j++)Part(null,"cone",p+P(.22f*Sin(j),.42f,.22f*Cos(j)),P(.35f,.83f,.34f),j%2==0?"ed672c":"f9b251",P(0,j,.25f));
        Light(p+P(0,.7f,0),4,6);
    }
    void Encampment()
    {
        Box(P(0,-.52f,0),P(45,1,45),"45473c");
        for(int j=0;j<120;j++)
        {
            float x=R(-18,18),z=R(-16,16);
            if(Abs(x)>11||Abs(z)>9)Tree(x,z,R(3,7));
        }
        for(int j=0;j<1600;j++)
        {
            float x=R(-12,12),z=R(-9,9);
            if(Abs(x)<1.6f||Abs(z)<2)Part(null,"cyl",P(x,.001f,z),P(.86f,.03f,.67f),j%2==0?"665241":"705a46");
            else Part(null,"cone",P(x,.052f,z),P(.17f,R(.1f,.42f),.14f),"777849",P(.3f,j,.23f));
        }
        Hearth(P(0,0,1));pos=pos==P(0,0,2.4f)?P(0,0,3.65f):pos;
        for(int i=0;i<3;i++)
        {
            int k=i,code=State.Plots[i];
            float x=(i-1)*6.5f;
            Vector3 at=P(x,0,-2.05f),center=P(x,0,-5);
            furniture.Add((center,P(4.85f,1,4.6f)));
            if(code==0)
            {
                foreach(float dx in new[]{-2.2f,2.2f})foreach(float dz in new[]{-2f,2f})
                    Box(center+P(dx,.43f,dz),P(.15f,.89f,.15f),"aa8350");
                Box(center+P(0,.05f,0),P(4.4f,.08f,4),"64513c");
                Box(at+P(0,.64f,0),P(.1f,1.28f,.1f),"583425");
                Box(at+P(0,1.14f,0),P(1.12f,.42f,.16f),"ae8142");
                Light(at+P(0,1.51f,0),1.2f,3);
                StationAt(at,"Строить",()=>{BuildMenu=k;stick=default;finger=-1;panel.QueueRedraw();},2);
                continue;
            }
            int kind=(code-1)%3+1;
            var model=Model(kind switch{1=>code>3?"home_B":"home_A",2=>"lumbermill",_=>"blacksmith"},center,kind==1?4.25f:3.18f);
            blockers.Add((model,2.5f));
            Door(at,kind==1?2:1);
            var upgrade=at+P(2.07f,0,.2f);
            if(code<=3)
            {
                Box(upgrade+P(0,.42f,0),P(.84f,.84f,.76f),"7a5137");
                Box(upgrade+P(0,.86f,0),P(.85f,.08f,.77f),"c19961");
                StationAt(upgrade,"Улучшить • 6 + 4",()=>{if(Spend(6,4)){State.Plots[k]+=3;Restart();}},1.56f);
            }
            else
            {
                Box(center+P(2,1.6f,2),P(.11f,3.2f,.11f),"594236");
                Box(center+P(2.45f,2.79f,2),P(.92f,.63f,.07f),"873931");
                Light(center+P(-1.82f,1.5f,2.2f));
            }
        }
        for(int i=0;i<6;i++)
        {
            Part(null,"cyl",P(-6,.21f+i%2*.31f,2+i/2*.42f),P(.38f,2.15f,.38f),"825133",P(0,0,Pi/2));
            Part(null,"stone",P(6+R(-.66f,.66f),.35f,2+R(-.4f,.4f)),P(1.1f,R(.8f,1.55f),1),"7d7973");
        }
        furniture.Add((P(-6,0,2.45f),P(2.22f,1,1.35f)));furniture.Add((P(6,0,2.3f),P(2.35f,1,1.4f)));
        StationAt(P(-6,0,2.45f),"Рубить • +3",()=>{State.Wood+=3;State.Minutes+=20;note="Заготовлено 3 бревна";},2.3f);
        StationAt(P(6,0,2.3f),"Добыть • +2",()=>{State.Stone+=2;State.Minutes+=20;note="Добыто 2 камня";},2.3f);
        stations.Add(new(P(0,0,1),2.15f,()=>State.Stock+State.Ore==0?"У костра":"Забрать материалы",()=>{
            if(State.Stock+State.Ore==0){State.Minutes+=60;note="Отдых у огня • прошёл час";return;}
            note=$"Древесина +{State.Stock}  •  камень +{State.Ore}";
            State.Wood+=State.Stock;State.Stone+=State.Ore;State.Stock=State.Ore=0;
        }));
    }
}
