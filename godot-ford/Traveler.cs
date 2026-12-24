using Godot;
using static Godot.Mathf;

public partial class Ford
{
    sealed class Walker
    {
        public Node3D Body,Root,Cloak;
        public Node3D[] Leg=new Node3D[2],Shin=new Node3D[2],Arm=new Node3D[2];
        float phase,weight;
        public void Pose(Vector3 velocity,float dt,float clock)
        {
            float speed=velocity.Length();
            weight=MoveToward(weight,Clamp(speed*.65f,0,1),dt*8);
            phase+=dt*(5+speed*2.35f);
            if(speed>.05f)Root.Rotation=new(0,LerpAngle(Root.Rotation.Y,Atan2(velocity.X,velocity.Z),1-Exp(-dt*17)),0);
            for(int i=0;i<2;i++)
            {
                float a=phase+i*Pi;
                Leg[i].Rotation=new(weight*(-.53f*Sin(a)-.11f),0,0);
                Shin[i].Rotation=new(weight*.78f*Max(0,Cos(a)),0,0);
                Arm[i].Rotation=new(weight*.47f*Sin(a)-.13f,0,(i==0?-1:1)*.11f);
            }
            Body.Position=new(0,.92f+.012f*Sin(3*clock)+.046f*weight*Abs(Cos(phase)),0);
            Body.Rotation=new(weight*.09f,weight*.1f*Sin(phase),0);
            Cloak.Rotation=new(.18f+weight*.39f+.06f*Sin(clock*5),0,0);
        }
    }
    Walker Person(bool watch)
    {
        var a=new Walker();var root=a.Root=Group(this,Vector3.Zero);
        var body=a.Body=Group(root,P(0,.92f,0));
        string cloth=watch?"993b27":"217278",metal="84919a",boots="402d26";
        Part(body,"skirt",P(0,-.013f,0),P(.63f,.38f,.46f),cloth);
        Part(body,"skirt",P(0,.31f,0),P(.62f,.60f,.41f),"54453d",P(Pi,0,0));
        Part(body,"cyl",P(0,.12f,0),P(.51f,.11f,.399f),boots);
        Part(body,"box",P(0,.12f,.2f),P(.135f,.108f,.041f),"d3a454");
        Part(body,"box",P(.008f,.377f,.196f),P(.09f,.64f,.051f),"965735",P(0,0,.81f));
        Part(body,"stone",P(.29f,.08f,0),P(.2f,.25f,.2f),"a86234");
        Part(body,"cyl",P(0,.77f,.022f),P(.35f,.38f,.34f),"d09962");
        Part(body,"stone",P(0,.66f,.098f),P(.356f,.28f,.33f),"462e23");
        Part(body,"box",P(0,.777f,.192f),P(.073f,.072f,.067f),"bf8051");
        foreach(float x in new[]{-.073f,.073f})Part(body,"box",P(x,.825f,.177f),P(.045f,.029f,.031f),"30241e");
        Part(body,"stone",P(0,.95f,-.022f),P(.452f,.367f,.452f),watch?"5a4232":metal);
        Part(body,"cyl",P(0,.886f,0),P(.466f,.067f,.457f),watch?cloth:"404b52");
        Part(body,"cyl",P(0,.59f,0),P(.535f,.164f,.45f),cloth);
        Part(body,"stone",P(.213f,.608f,.166f),P(.108f,.102f,.087f),"dfb562");
        var cape=a.Cloak=Group(body,P(0,.6f,-.18f));
        Part(cape,"skirt",P(0,-.509f,0),P(.79f,1.04f,.18f),cloth);
        Part(cape,"box",P(0,-.54f,-.091f),P(.134f,.134f,.034f),"e9bf6f",P(0,0,.785f));
        for(int i=0;i<2;i++)
        {
            int s=i==0?-1:1;
            var leg=a.Leg[i]=Group(root,P(s*.134f,.87f,0));
            Part(leg,"cyl",P(0,-.225f,0),P(.208f,.46f,.234f),"423e38");
            var shin=a.Shin[i]=Group(leg,P(0,-.41f,0));
            Part(shin,"skirt",P(0,-.198f,0),P(.221f,.41f,.232f),boots,P(Pi,0,0));
            Part(shin,"box",P(0,-.38f,.056f),P(.2f,.159f,.344f),boots);
            Part(shin,"cyl",P(0,-.114f,0),P(.237f,.071f,.233f),"855331");
            var arm=a.Arm[i]=Group(body,P(s*.319f,.487f,0));
            Part(arm,"cyl",P(0,-.245f,0),P(.17f,.52f,.193f),"5f4834");
            Part(arm,"stone",P(0,.016f,0),P(.295f,.25f,.347f),metal);
            Part(arm,"cyl",P(0,-.399f,0),P(.195f,.19f,.216f),"634230");
            Part(arm,"stone",P(0,-.55f,.038f),P(.18f,.217f,.205f),"372921");
        }
        var sword=Group(body,P(-.32f,.11f,.14f));sword.Rotation=P(1.05f,0,.14f);
        Part(sword,"box",P(0,-.44f,0),P(.084f,.98f,.102f),"3b3030");
        Part(sword,"box",P(0,.16f,0),P(.07f,.258f,.07f),"613722");
        Part(sword,"box",P(0,.05f,0),P(.11f,.057f,.268f),"cf9e50");
        return a;
    }
}
