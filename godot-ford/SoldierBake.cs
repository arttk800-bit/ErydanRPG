using Godot;
using System;
using static System.MathF;

// Offline orthographic rasterizer. Local X forward, Y shield side, Z up.
internal sealed class SoldierBake
{
    const int S=128;
    readonly float[] depth=new float[S*S];
    readonly int[] ink=new int[S*S];
    float ca,sa,fall;
    Vector3 Project(Vector3 v){
        float x=v.X*Cos(fall)+v.Z*Sin(fall);
        float y=x*sa+v.Y*ca, z=v.Z*Cos(fall)-v.X*Sin(fall);
        return new(64+34*(x*ca-v.Y*sa),87+34*(.58f*y-.815f*z),.815f*y+.58f*z);
    }
    void Face(Vector3 a,Vector3 b,Vector3 c,int color){
        Vector3 u=b-a,v=c-a;
        float den=u.X*v.Y-u.Y*v.X;
        if(Abs(den)<.002f)return;
        Vector3 n=new Vector3(u.X/34,u.Y/34,u.Z).Cross(new(v.X/34,v.Y/34,v.Z)).Normalized()*Sign(den);
        float light=Max(0,n.Dot(new(-.51f,-.79f,.34f)));
        float k=.44f+.82f*light;
        float spec=color==Steel||color==Bright||color==Iron?125*Pow(Max(0,n.Dot(new(-.314f,-.49f,.81f))),15):0;
        int Tone(int ch)=>Math.Clamp((int)((ch&255)*k+spec),0,255);
        int rgb=(Tone(color>>16)<<16)|(Tone(color>>8)<<8)|Tone(color);
        for(int y=MaxI(a.Y,b.Y,c.Y);y>=MinI(a.Y,b.Y,c.Y);y--)
        for(int x=MaxI(a.X,b.X,c.X);x>=MinI(a.X,b.X,c.X);x--){
            float dx=x-a.X,dy=y-a.Y,l=(dx*v.Y-dy*v.X)/den,m=(u.X*dy-u.Y*dx)/den;
            if(l<0||m<0||l+m>1)continue;
            int i=y*S+x;
            float d=a.Z+u.Z*l+v.Z*m;
            if(d<=depth[i])continue;
            depth[i]=d;ink[i]=rgb;
        }
    }
    static int MaxI(float a,float b,float c)=>(int)Min(S-1,Max(a,Max(b,c)));
    static int MinI(float a,float b,float c)=>(int)Max(0,Min(a,Min(b,c)));
    void Rod(Vector3 a,Vector3 b,float r,float end,int color,float oval=1,int sides=10){
        Vector3 axis=(b-a).Normalized(),u=axis.Cross(Abs(axis.Z)>.9f?Vector3.Right:Vector3.Back).Normalized(),v=axis.Cross(u)*oval;
        Vector3 ring=u;
        for(int i=1;i<=sides;i++){
            float t=2*PI*i/sides;
            Vector3 next=u*Cos(t)+v*Sin(t);
            var p=Project(a+ring*r);var q=Project(a+next*r);var h=Project(b+ring*end);var j=Project(b+next*end);
            Face(p,q,h,color);Face(q,h,j,color);Face(Project(a),p,q,color);Face(Project(b),h,j,color);
            ring=next;
        }
    }
    const int Iron=0x505463,Steel=0x9ca6ae,Bright=0xe0e0cb,Leather=0x503329,Black=0x211c22,Gold=0xc99343;
    void Pose(int team,int frame){
        int cloth=team==0?0x227eac:0xc03726,trim=team==0?0x71d2e0:0xff9f58;
        float step=frame<8?Sin(frame*PI/4):0, swing=frame>=9&&frame<=15?(frame-9)/6f:0;
        float lift=Sin(PI*swing),cut=Max(0,Sin(PI*(swing-.34f)*1.55f));
        fall=Max(0,frame-15)*PI/8;
        Vector3 z=Vector3.Back,x=Vector3.Right,y=Vector3.Up;
        Vector3 hip=z*(.91f-.055f*Abs(step)-.08f*cut)+x*.08f*cut;
        Vector3 chest=hip+z*.51f+x*(.04f+.13f*cut);
        foreach(int s in new[]{-1,1}){
            Vector3 foot=x*(.28f*step*s+.14f*s)+y*s*.15f+z*(.09f+.15f*Max(0,s*step));
            Vector3 knee=(foot+hip+y*s*.13f)*.5f+x*(.13f+.09f*Max(0,s*step));
            Rod(foot-x*.08f,foot+x*.19f,.095f,.07f,Leather);
            Rod(foot,knee,.075f,.096f,Iron);Rod(knee-z*.07f,knee+z*.06f,.102f,.118f,Steel);
            Rod(knee,hip+y*s*.11f,.092f,.127f,Black);
        }
        Rod(hip-z*.23f,hip+z*.1f,.30f,.205f,cloth,.75f);
        Rod(hip-z*.245f,hip-z*.21f,.31f,.30f,trim,.75f);
        Rod(hip,chest,.19f,.284f,Steel,.76f);
        Rod(hip,hip+z*.096f,.236f,.226f,Leather,.82f);
        Rod(hip+x*.18f,hip+x*.18f+z*.085f,.046f,.046f,Gold);
        Rod(chest-z*.06f,chest+z*.095f,.24f,.151f,cloth,.86f);
        Vector3 head=chest+z*.122f+x*.03f;
        Rod(head,head+z*.24f,.118f,.15f,Iron);
        Rod(head+z*.1f,head+z*.145f,.155f,.155f,Black);
        Rod(head+z*.15f,head+z*.23f,.186f,.14f,Steel);
        Rod(head+z*.224f,head+z*.281f,.14f,.049f,Steel);
        Rod(head+x*.15f+z*.037f,head+x*.17f+z*.186f,.019f,.021f,Bright);
        Rod(head+z*.28f,head+z*.33f-x*.11f,.045f,.055f,trim);
        Rod(head+z*.33f-x*.11f,head+z*.23f-x*.32f,.055f,.012f,cloth);
        Vector3 hand=chest+y*.34f+x*(.37f-.25f*lift+.52f*cut-.1f*step)+z*(-.23f+.58f*lift-.44f*cut);
        Vector3 guard=chest-y*.30f+x*.34f-z*.19f;
        foreach(int s in new[]{-1,1}){
            Vector3 shoulder=chest+y*.276f*s;
            Vector3 palm=s>0?hand:guard,elbow=(palm+shoulder)*.5f-z*(.21f-.13f*cut)-x*.106f+y*s*.074f;
            Rod(shoulder,elbow,.116f,.083f,cloth);Rod(elbow,palm,.094f,.06f,Steel);
            Rod(palm-z*.063f,palm+z*.062f,.077f,.076f,Leather);
            Rod(shoulder-z*.08f,shoulder+z*.059f,.152f,.111f,Steel);
            Rod(shoulder-z*.1f,shoulder-z*.073f,.154f,.154f,Gold);
        }
        Vector3 dir=(z*(.79f-.99f*cut)+x*(.58f-1.08f*lift+1.5f*cut)+y*.09f).Normalized();
        Vector3 cross=new(dir.Z,0,-dir.X),basePt=hand+dir*.145f;
        Rod(hand-dir*.185f,basePt,.029f,.029f,Gold);
        Rod(basePt-cross*.143f,basePt+cross*.143f,.026f,.027f,Gold);
        Rod(basePt,basePt+dir*.76f,.048f,.025f,Bright,1,4);
        Rod(basePt+dir*.76f,basePt+dir*.91f,.025f,0,Bright,1,4);
        Vector3 normal=(x-y*.53f).Normalized(),hub=guard+normal*.093f;
        Rod(hub,hub+normal*.061f,.365f,.365f,Steel,1,16);
        hub+=normal*.061f;
        Rod(hub,hub+normal*.022f,.33f,.328f,cloth,1,16);
        hub+=normal*.029f;
        Rod(hub-z*.31f,hub+z*.31f,.036f,.036f,trim);
        Rod(hub,hub+normal*.112f,.135f,.054f,Gold);
    }
    public void Bake(){
        var pixels=new byte[S*S*20*32*4];
        for(int row=0;row<32;row++)for(int f=0;f<20;f++){
            Array.Fill(depth,-100f);Array.Clear(ink);
            ca=Cos(row*PI/8);sa=Sin(row*PI/8);Pose(row/16,f);
            for(int i=S;i<ink.Length-S;i++){
                int c=ink[i];if(c==0){
                    if((ink[i-1]|ink[i+1]|ink[i-S]|ink[i+S])==0)continue;
                    c=0x171820;
                }
                int j=((row*S+i/S)*20*S+f*S+i%S)*4;
                pixels[j]=(byte)(c>>16);pixels[j+1]=(byte)(c>>8);pixels[j+2]=(byte)c;pixels[j+3]=255;
            }
        }
        Image.CreateFromData(S*20,S*32,false,Image.Format.Rgba8,pixels).SavePng("res://Soldiers.png");
    }
}
