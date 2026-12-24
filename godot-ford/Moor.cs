using Godot;
using System;
using static System.MathF;

// A static ground texture, regenerated only on arena change.
internal sealed class Moor
{
    readonly Random rand=new(163);
    readonly int w,h,l,r,t,b;
    readonly byte[] pixels;
    int R(int n)=>rand.Next(n);
    void Dot(int x,int y,int c,float k=1){
        if(x<0||y<0||x>=w||y>=h)return;
        int i=(y*w+x)*4;
        pixels[i]=(byte)Min(255,(c>>16)*k);
        pixels[i+1]=(byte)Min(255,((c>>8)&255)*k);
        pixels[i+2]=(byte)Min(255,(c&255)*k);pixels[i+3]=255;
    }
    void Stroke(int x,int y,int dx,int dy,int c){
        int n=Math.Max(1,Math.Max(Math.Abs(dx),Math.Abs(dy)));
        for(int i=0;i<=n;i++)Dot(x+dx*i/n,y+dy*i/n,c);
    }
    void Oval(int x,int y,int a,int d,int c,float k=1){
        for(int j=-d;j<=d;j++){
            int rad=(int)(a*Sqrt(1f-j*j/(float)(d*d)));
            for(int i=-rad;i<=rad;i++)Dot(x+i,y+j,c,k);
        }
    }
    void Fir(int x,int y,int s){
        Oval(x+7,y,19,6,0x1c2020);
        Stroke(x,y,0,-s,0x281e19);
        for(int i=0;i<6;i++){
            int width=(int)((.32f-.04f*i)*s);
            int top=y-s*(48+i*11)/100;
            for(int j=-width;j<=width;j++){
                int length=(width-Math.Abs(j))*3/4+R(7);
                int start=top+Math.Abs(j)+R(4);
                Stroke(x+j,start,0,length,0x151f21);
                Stroke(x+j,start,0,length/2,j<0?i<3?0x344138:0x435042:0x24302c);
            }
        }
    }
    void Standard(int x,int y,bool red){
        int dir=red?1:-1;
        Oval(x+6,y,10,3,0x352e26);
        Stroke(x,y,0,-66,0x231e19);Stroke(x-1,y,0,-66,0xc3a975);
        for(int i=1;i<=27;i++){
            int u=x+dir*i,v=y-61+(int)(2*Sin(i*.26f));
            for(int j=0;j<20-R(3);j++)Dot(u,v+j,j==0||j==17||Abs(i-12)+Abs(j-9)<5?0xd4ac62:red?0x9d3021:0x246585,.79f+.2f*Sin(i*.37f));
        }
        Oval(x,y-66,2,4,0xecc17b);
    }
    public Moor(Clash game){
        int n=game.Count;
        int unit=Unit(n);
        r=(int)(game.Half.X*unit);b=(int)(game.Half.Y*unit*.58f);
        l=480;t=194;w=2*(r+l);h=2*(b+t);r+=w/2;b+=h/2;
        pixels=new byte[w*h*4];
        var noise=new FastNoiseLite{Seed=81,Frequency=.019f,FractalOctaves=4};
        int stride=w/4+2;
        float[] grid=new float[stride*(h/4+2)];
        for(int i=0;i<grid.Length;i++)grid[i]=noise.GetNoise2D(i%stride*4,i/stride*6.88f);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int index=y/4*stride+x/4;
            float dx=x%4*.25f,dy=y%4*.25f;
            float v=(grid[index]*(1-dx)+grid[index+1]*dx)*(1-dy)+(grid[index+stride]*(1-dx)+grid[index+stride+1]*dx)*dy;
            float road=Abs(y-h*.5f+Sin(x*.011f)*17+(x-w*.5f)*.13f);
            float k=.87f+.34f*v+.009f*R(16);
            int c=n==100?0x797041:0x55613d;
            if(road<42+v*58||v<-.32f)c=0x856548;
            if(Abs(road-17)<2+v*3)k*=.72f;
            if(n==1&&x>=l&&x<=r&&y>=t&&y<=b){
                int a=(x+2*y+2048),d=x-2*y+2048;
                int tile=(a/46*317+d/46*151)%13;
                k+=tile*.013f;c=0x70685a;
                if(a%46<2||d%46<2)k*=.55f;
                else if(a%46<4||d%46<4)k*=1.24f;
            }
            if(x<l||x>r||y<t||y>b)k*=.63f;
            Dot(x,y,c,k);
        }
        noise.Dispose();
        for(int i=0;i<w*h/56;i++){
            int x=R(w),y=R(h);
            if(n==1&&x>l&&x<r&&y>t&&y<b&&R(20)!=0)continue;
            if(Math.Abs(y-h*.5f+Sin(x*.011f)*17+(x-w*.5f)*.13f)<33&&R(6)!=0)continue;
            int c=R(5)==0?0x998956:0x737542;
            Stroke(x-2,y,4,0,0x514f32);
            for(int j=0;j<3;j++)Stroke(x+R(4),y,R(5)-2,-R(6),c);
            if(R(21)==0)Oval(x,y,2,1,0x968a6d);
        }
        for(int i=0;i<220;i++){
            int x=R(w),y=R(h);
            if(x>l-16&&x<r+16&&y>t-8&&y<b+42)continue;
            int a=5+R(16);
            Oval(x,y,a+4,a/2,0x272622);Oval(x,y-3,a,a/2,0x494945);Oval(x-2,y-5,a-3,a/3,0x777368);
        }
        for(int y=0;y<h;y+=12)for(int x=R(45);x<w;x+=32+R(36)){
            if(x>l-48&&x<r+48&&y>t-30&&y<b+115)continue;
            Fir(x,y,49+R(62));
        }
        foreach(int y in new[]{t-6,b+11}){
            for(int x=l-5;x<r+7;x+=34){
                if(Abs(x-w/2)<50)continue;
                Stroke(x,y-5,33,0,0x36231a);Stroke(x,y-6,33,0,0x92734c);
                for(int j=-2;j<3;j++)Stroke(x+j,y,0,-13,j<0?0xab8554:0x3a271b);
            }
        }
        foreach(int x in new[]{l-14,r+14}){
            for(int y=t;y<=b;y+=22){
                if(Abs(y-h/2)<35)continue;
                Oval(x,y,5,3,0x2a211e);Oval(x,y-4,4,3,0x97795a);
            }
            Standard(x,t+8,x>l);Standard(x,b-4,x>l);
        }

    }
    public static int Unit(int count)=>count==100?26:42;
    public Image ImageData()=>Image.CreateFromData(w,h,false,Image.Format.Rgba8,pixels);
}
