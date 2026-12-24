using Godot;
using System.Collections.Generic;
using static Godot.Mathf;
public partial class Ford
{
    public int Site;
    public Region State;
    public System.Action Return,Changed;
    readonly List<(Node3D model,float radius)> buildings=new();
    Node3D sails;
    static readonly Vector3 Clerk=new(-1.3f,0,.8f);
    public void Record()
    {
        if(State==null||Site!=0)return;
        State.Oil=opened;State.Beacon=lit;State.Fire=flame.Visible;
    }
    bool VillageOpen(Vector3 v)
    {
        if(Abs(v.X)>10||v.Z>7||v.Z< -9)return false;
        if(Flat(v).DistanceTo(Flat(Clerk))<.61f)return false;
        foreach(var (b,r) in buildings)
        {
            var d=Flat(v-b.Position);
            if(Abs(d.X)<r&&Abs(d.Y)<r)return false;
        }
        foreach(var (p,r) in trunks)if(Flat(v).DistanceSquaredTo(p)<r*r)return false;
        return true;
    }
    void Village()
    {
        rng=new(874+Site);
        string main=Region.Sites[Site].Model;
        bool port=Site==6,rock=Site is 3 or 5 or 7;
        Box(P(0,-.52f,-1),P(48,1,44),rock?"77765e":"687441");
        if(port)
        {
            Box(P(0,0,14),P(42,.1f,13),"26687a");
            for(int i=0;i<32;i++)Box(P(i*.68f-10,.06f,7),P(.65f,.14f,1.58f),i%2==0?"946645":"875632");
            for(int i=0;i<11;i++)Box(P(i*2-10,.44f,7.68f),P(.24f,1.6f,.24f),"543628");
        }
        for(int i=0;i<100;i++)
        {
            float x=R(-18,18),z=R(-16,14);
            if(Abs(x)<11&&z> -10&&z<8||port&&z>=7)continue;
            Tree(x,z,R(3,6));
        }
        for(int i=0;i<1000;i++)
        {
            float x=R(-11,11),z=R(-10,7);
            if(Abs(z-2)<1.9f||Abs(x)<2.13f)
                Part(null,"cyl",P(x,R(-.013f,0),z),P(R(.42f,1.3f),.044f,R(.4f,1.3f)),i%2==0?"9f8b6a":"ad956d");
            else if(rock||i%4==0)
                Part(null,"stone",P(x,.01f,z),P(.4f,R(.08f,.31f),.32f),"777462");
            else Part(null,"cone",P(x,.06f,z),P(.13f,R(.16f,.48f),.12f),"8d9d4c",P(0,0,R(-.46f,.46f)));
        }
        void House(string n,float x,float z,float k,float r,float yaw=0)
        {
            var b=Model(n,P(x,0,z),k);b.Rotation=P(0,yaw,0);
            buildings.Add((b,r));
            if(n=="windmill")sails=b.FindChild("*fan*",true,false) as Node3D;
        }
        if(main=="ruins")
        {
            for(int i=0;i<14;i++)
            {
                float x=i*.77f-5;
                for(int j=0;j<(i%5==1?7:i%3+1);j++)Box(P(x,j*.63f+.31f,-5),P(.76f,.61f,.93f),"827e71",P(0,R(-.08f,.08f),0));
                trunks.Add((new(x,-5),.72f));
            }
            House("tower_A",-7,-5,2.4f,1.65f);
        }
        else
        {
            House(main,0,-5.7f,Site==1?3.15f:Site==6?3.7f:5,Site is 1 or 3 or 6 or 8?3.75f:3.1f);
            if(Site!=3)House(Site switch{1=>"barracks",2=>"home_A",5=>"barracks",6=>"tavern",8=>"home_A",11=>"market",_=>"home_B"},-7,-3.3f,4.2f,2.97f,Pi/2);
            if(Site is not (5 or 12))House(Site switch{1=>"market",2=>"well",4=>"home_A",6=>"home_B",_=>"home_A"},7,-3.3f,Site==1?3.4f:4.7f,3.01f,-Pi/2);
            if(Site is 1 or 2 or 4 or 9 or 11)House("well",-6.6f,4.4f,2.1f,1.02f);
        }
        Box(P(-2.2f,1.37f,.55f),P(.12f,2.77f,.12f),"5f3924");
        Box(P(-2.2f,2.2f,.55f),P(1.05f,.82f,.12f),"983629");
        Box(P(-2.2f,2.2f,.63f),P(.38f,.38f,.04f),"e6be65",P(0,0,.785f));
        trunks.Add((new(-2.2f,.55f),.38f));
        AddChild(new OmniLight3D{Position=P(-1,2.4f,1.7f),LightColor=new("ffd08b"),LightEnergy=1.5f,OmniRange=6});
    }
    void VillageStep(float dt)
    {
        sails?.RotateZ(dt*.67f);
        foreach(var (b,r) in buildings)
        {
            var d=b.Position-pos;
            Veil(b,d.X+d.Z>=0&&Abs(d.X-d.Z)<=r*1.98f&&d.X+d.Z<=r*4.5f);
        }
    }
    bool NearClerk()=>pos.DistanceTo(guard.Root.Position)<2.18f;
    string MailAction()=>State.Mail<0?"Взять письмо":State.Mail==Site?"Отдать письмо":"Уточнить адрес";
}
