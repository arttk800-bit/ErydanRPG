using Godot;
using System.Collections.Generic;
using static Godot.Mathf;

public partial class Ford
{
    static readonly Vector3 Fire=new(-1,0,0), Chest=new(-3.45f,0,1.42f), Beacon=new(5.5f,High,-6.7f);
    Node3D lid,flame,beaconFlame;
    readonly List<Node3D> ripples=new(), motes=new();
    OmniLight3D hearthLight,beaconLight;
    void Camp()
    {
        foreach(int s in new[]{-1,1})
        {
            Box(P(-4+s*.68f,.95f,-1.43f),P(.08f,2.38f,3.2f),"c3a576",P(0,0,s*.60f));
            for(int j=0;j<5;j++)Box(P(-4+s*.715f,.94f,-2.95f+j*.76f),P(.055f,2.42f,.055f),"634634",P(0,0,s*.60f));
            Box(P(-4,1,-1.43f+s*1.56f),P(.11f,2.2f,.11f),"533227");
        }
        Box(P(-4,1.98f,-1.43f),P(.14f,.15f,3.9f),"634536");
        Box(P(-4,.09f,-1.4f),P(2.4f,.08f,2.9f),"6e3532");
        for(int i=0;i<10;i++)
        {
            float a=i*Tau/10;
            Part(null,"stone",Fire+P(.63f*Sin(a),.12f,.63f*Cos(a)),P(.45f,.34f,.39f),"65615b",P(.17f,a,0));
        }
        for(int i=0;i<4;i++)Box(Fire+P(0,.18f+i*.049f,0),P(1.05f,.14f,.16f),"492c20",P(0,i*1.42f,.21f));
        trunks.Add((Flat(Fire),.84f));trunks.Add((Flat(Chest),.83f));
        Box(Chest+P(0,.33f,0),P(1.21f,.62f,.72f),"864523");
        lid=Group(this,Chest+P(0,.65f,-.35f));
        Part(lid,"box",P(0,.1f,.35f),P(1.23f,.23f,.74f),"ac6631");
        foreach(float x in new[]{-.48f,.48f})
        {
            Box(Chest+P(x,.32f,0),P(.103f,.65f,.76f),"353434");
            Part(lid,"box",P(x,.1f,.35f),P(.11f,.26f,.78f),"3f3934");
        }
        Part(lid,"box",P(0,-.013f,.74f),P(.2f,.21f,.05f),"e2b360");
        Box(Chest+P(0,.645f,0),P(1.1f,.035f,.63f),"40251c");
        Box(Chest+P(.08f,.68f,.07f),P(.57f,.05f,.27f),"e6d9ac",P(0,.21f,0));
        for(int i=0;i<3;i++)
        {
            var c=P(-2.2f+i*.57f,0,-3.3f);
            trunks.Add((Flat(c),.52f));
            Part(null,"cyl",c+P(0,.45f,0),P(.61f,.9f,.61f),"8a5231");
            foreach(float y in new[]{.16f,.76f})Part(null,"cyl",c+P(0,y,0),P(.63f,.09f,.63f),"4a413e");
        }
        for(int i=0;i<12;i++)
        {
            float h=.2f*(i+1);
            Box(P(4,h*.5f,-(i+.5f)/3),P(2.6f,h,.334f),i%2==0?"898880":"9a9682");
        }
        Box(P(5,1.18f,-7),P(8,2.36f,6),"66665d");
        for(int i=0;i<8;i++)for(int j=0;j<6;j++)
            Box(P(1.5f+i,2.33f,-4.5f-j),P(.987f,.14f,.984f),i%3==j%2?"99947e":"858571");
        for(int i=0;i<8;i++)for(int j=0;j<4;j++)
        {
            Box(P(1.5f+i,.3f+.6f*j,-4),P(.98f,.58f,.11f),i%3==0?"827d69":"777466");
            if(j<2||i%3==0)Box(P(1.5f+i,2.7f+j*.6f,-9.87f),P(.97f,.57f,.47f),j%2==0?"717567":"888471");
        }
        foreach(float x in new[]{2f,7.8f})
        {
            trunks.Add((new(x,-7),.64f));
            for(int i=0;i<5;i++)Box(P(x,2.72f+i*.66f,-7),P(.68f,.64f,.68f),"8c8672",P(0,i*.029f,0));
            Box(P(x,5.77f,-7),P(.87f,.21f,.87f),"9e987d");
            Box(P(x,4.76f,-6.60f),P(.55f,1.72f,.08f),"953632");
            Box(P(x,4.58f,-6.53f),P(.3f,.3f,.05f),"dfb65e",P(0,0,.785f));
        }
        trunks.Add((Flat(Beacon),.82f));
        Part(null,"skirt",Beacon+P(0,.49f,0),P(1,.98f,1),"534f48");
        Part(null,"skirt",Beacon+P(0,1.09f,0),P(1.18f,.4f,1.18f),"443e38",P(Pi,0,0));
        Node3D MakeFire(Vector3 p,out OmniLight3D light)
        {
            var group=Group(this,p);
            for(int j=0;j<9;j++)
                Part(group,"cone",P(.21f*Sin(j*2.4f),.31f,.21f*Cos(j*2.4f)),P(.35f,R(.62f,1.2f),.35f),j%2==0?"ff8023":"ffcd4a",P(.18f,j,.2f));
            light=new OmniLight3D{LightColor=new("ff9939"),OmniRange=6,Position=P(0,.76f,0),LightEnergy=3};
            group.AddChild(light);return group;
        }
        flame=MakeFire(Fire+P(0,.29f,0),out hearthLight);
        beaconFlame=MakeFire(Beacon+P(0,1.38f,0),out beaconLight);
        beaconFlame.Visible=false;
        for(int i=0;i<19;i++)motes.Add(Part(this,"box",Fire,Vector3.One*.038f,"ffb344"));
        for(int i=0;i<45;i++)
            ripples.Add(Part(this,"box",P(R(-9.85f,-6.15f),-.299f,R(-12,10)),P(.042f,.014f,R(.26f,1.33f)),i%2==0?"8cc6bb":"509fa9"));
    }
    void Animate(float dt)
    {
        lid.Rotation=P(opened?1.66f*(1-Exp(-lidAge*7)):0,0,0);
        lidAge+=dt;
        float flicker=Sin(time*13)*.11f+Cos(time*21)*.07f;
        flame.Scale=P(1,1+flicker,1);beaconFlame.Scale=flame.Scale*1.3f;
        hearthLight.LightEnergy=3+flicker*4;beaconLight.LightEnergy=5+flicker*5;
        for(int i=0;i<motes.Count;i++)
        {
            float f=(time*.48f+i*.273f)%1;
            motes[i].Position=Fire+P(.34f*Sin(f*5+i)+f*f,.72f+f*1.7f,.28f*Cos(f*5+i));
        }
        foreach(var r in ripples)
        {
            var p=r.Position;p.Z+=dt*1.63f;if(p.Z>12)p.Z=-12;r.Position=p;
        }
    }
}
