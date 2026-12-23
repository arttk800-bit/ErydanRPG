using V=System.Numerics.Vector2;
namespace Eirdan;

public class Arena
{
    public class Fighter(V pos)
    {
        public V Pos=pos,Face=V.UnitX;
        public float Wind,Recover,Flash,Stride;
        public int Hp=70;
    }
    public readonly Fighter Hero=new(new(0,0)){Hp=100};
    public readonly List<Fighter> Foes=[];
    public readonly (V center,float radius)[] Props=[
        (new(-320,-115),45),(new(90,-248),40),(new(240,130),38),(new(-200,280),46),
        (new(-225,-340),30),(new(425,-110),42),(new(-520,175),48),(new(500,295),28)];
    public readonly float[] Cool=new float[4];
    public readonly int Count;
    public float Energy=100,Dash,Sweep,Guard,Time;
    public bool Paused,Lit;
    public static readonly V Hearth=new(-115,150);
    public bool Nearby=>Count==0 && V.Distance(Hearth,Hero.Pos)<92;
    public void Light(){if(Nearby && !Paused)Lit=!Lit;}
    public bool Over=>Hero.Hp<=0||Count>0&&Foes.All(f=>f.Hp<=0);
    public Arena(int count)
    {
        Count=count;
        for(int i=0;i<count;i++)
        {
            float angle=i*2*MathF.PI/count;
            Foes.Add(new(new(410*MathF.Cos(angle),315*MathF.Sin(angle))));
        }
    }
    static V Dir(V v)=>v.LengthSquared()<.0001f?V.Zero:V.Normalize(v);
    public bool Clear(V a,V b)
    {
        var d=b-a;
        foreach(var (p,r) in Props)
        {
            float t=Math.Clamp(V.Dot(p-a,d)/Math.Max(.01f,d.LengthSquared()),0,1);
            if(V.DistanceSquared(a+d*t,p)<r*r)return false;
        }
        return true;
    }
    void Slide(Fighter f,V move)
    {
        var p=f.Pos+move;
        foreach(var (c,r) in Props)
            if(V.DistanceSquared(c,p)<(r+20)*(r+20))p=c+Dir(p-c)*(r+20);
        void Push(Fighter other)
        {
            if(other!=f&&other.Hp>0&&V.DistanceSquared(p,other.Pos)<44*44)p=other.Pos+Dir(p-other.Pos)*44;
        }
        Push(Hero);foreach(var other in Foes)Push(other);
        f.Stride+=V.Distance(p,f.Pos)*.072f;
        f.Pos=V.Clamp(p,new(-635,-438),new(635,438));
    }
    public void Step(float dt,V input,int action)
    {
        if(Paused||Over)return;
        dt=Math.Clamp(dt,0,.0334f);Time+=dt;
        for(int i=0;i<4;i++)Cool[i]=Math.Max(0,Cool[i]-dt);
        var h=Hero;
        h.Flash-=dt;Sweep-=dt;Guard-=dt;Dash-=dt;
        if(input.LengthSquared()>1)input=Dir(input);
        if(input.LengthSquared()>.01f && Dash<=0 && h.Wind<=0)h.Face=Dir(input);
        if(action is >=0 and <4 && Cool[action]<=0 && Dash<=0 && h.Wind<=0)
        {
            float cost=action switch{0=>9,1=>20,2=>30,_=>18};
            if(Energy>=cost)
            {
                Energy-=cost;Cool[action]=action switch{0=>.44f,1=>1.35f,2=>3f,_=>1.7f};
                if(action==1)Dash=.17f;
                else if(action==3)Guard=.8f;
                else
                {
                    if(input.LengthSquared()<.01f)
                    {
                        var nearest=Foes.Where(f=>f.Hp>0&&Clear(h.Pos,f.Pos)).MinBy(f=>V.DistanceSquared(f.Pos,h.Pos));
                        if(nearest!=null)h.Face=Dir(nearest.Pos-h.Pos);
                    }
                    h.Wind=.11f;Sweep=action==2?.43f:0;
                }
            }
        }
        Slide(h,(Dash>0?h.Face*670:input*(Guard>0?93:206))*dt);
        if(h.Wind>0&&(h.Wind-=dt)<=0)
        {
            foreach(var f in Foes)
            {
                var delta=f.Pos-h.Pos;
                if(f.Hp<=0||delta.Length()>(Sweep>0?147:116)||!Clear(h.Pos,f.Pos))continue;
                if(Sweep<=0&&V.Dot(Dir(delta),h.Face)<.42f)continue;
                f.Hp=Math.Max(0,f.Hp-(Sweep>0?40:26));f.Flash=.17f;
                Slide(f,Dir(delta)*22);
            }
        }
        if(Dash<=0&&Guard<=0&&Cool[0]<.16f)Energy=Math.Min(100,Energy+17*dt);
        foreach(var f in Foes)
        {
            if(f.Hp<=0)continue;
            f.Flash-=dt;f.Recover-=dt;
            V d=h.Pos-f.Pos;
            if(f.Wind>0)
            {
                if((f.Wind-=dt)<=0)
                {
                    f.Recover=.83f;
                    if(d.Length()<108&&V.Dot(Dir(d),f.Face)>.52f&&Dash<=0&&Clear(f.Pos,h.Pos))
                    {h.Hp=Math.Max(0,h.Hp-(Guard>0?2:13));h.Flash=.18f;}
                }
            }
            else
            {
                f.Face=Dir(d);
                if(d.Length()>79||!Clear(f.Pos,h.Pos))
                {
                    var direction=f.Face;
                    if(!Clear(f.Pos,f.Pos+direction*70))direction=new(-direction.Y,direction.X);
                    Slide(f,direction*112*dt);
                }
                else if(f.Recover<=0)f.Wind=.56f;
            }
        }
    }
}
