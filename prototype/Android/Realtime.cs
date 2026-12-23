using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Microsoft.Xna.Framework.Input.Touch;
using G=Android.Graphics;
using V=System.Numerics.Vector2;

namespace Eirdan;
public partial class Client
{
    Arena arena;
    string arenaBack,arenaOrigin;
    Texture2D meadow,disc,solid;
    static readonly Vector2[] Keys=[new(1292,558),new(1084,604),new(1102,425),new(1287,345)];
    static readonly Vector2 Pad=new(193,540);
    Vector2 stick;
    int finger=-1,overlay=-1;
    void ArenaMenu(string from){arenaOrigin=from;Go("arenaMenu");}
    void ArenaOptions()
    {
        Text(265,45,"Полевая тренировка",32,Gold);
        Btn(943,15,235,"Назад",()=>Go(arenaOrigin));
        Box(52,119,1336,454);
        Text(720,184,"Старая застава",45,Gold,true);
        Text(720,266,"Воин с мечом и щитом   •   Тренировка не изменяет кампанию",27,White,true);
        Text(720,338,"Левый стик — бег. Остановись для автоповорота к ближайшей цели.",25,Muted,true);
        Text(720,395,"Красный замах — пора уклоняться. Рывок даёт краткую неуязвимость.",25,Muted,true);
        Text(720,489,"Выбери число противников или исследуй поляну без боя",26,White,true);
        int[] counts=[0,1,3,5,10];
        for(int i=0;i<5;i++)
        {
            int n=counts[i];
            Btn(52+i*270,602,255,n==0?"Прогулка":"Врагов   "+n,()=>EnterArena(n,"arenaMenu"),n==0?Gold:Blue,78);
        }
    }
    void EnterArena(int count,string previous)
    {
        arena=new(count);arenaBack=previous;overlay=-1;stick=Vector2.Zero;finger=-1;
        Journal.Write("INFO arena start enemies="+count);Go("arena");
    }
    static Vector2 Iso(V v)=>new(.7071f*(v.X-v.Y),.45f*(v.X+v.Y));
    static V Plane(Vector2 v)
    {
        var d=new V(v.X*.7071f+v.Y/.9f,v.Y/.9f-v.X*.7071f);
        return d.LengthSquared()<.001f?V.Zero:V.Normalize(d)*Math.Min(1,v.Length());
    }
    void ArenaInput(float dt)
    {
        if(viewport.Width<=0)return;
        int act=-1;
        var touches=TouchPanel.GetState();
        bool found=false;
        foreach(var t in touches)
        {
            var p=new Vector2((t.Position.X-viewport.X)*W/viewport.Width,(t.Position.Y-viewport.Y)*H/viewport.Height);
            if(t.State==TouchLocationState.Pressed)
            {
                if(p.Y<93&&p.X>1220){Go(arenaBack);return;}
                if(p.Y<93&&p.X>1000&&!arena.Over){arena.Paused=!arena.Paused;finger=-1;stick=Vector2.Zero;return;}
                if(arena.Over||arena.Paused)
                {
                    if(p.X is >522 and <918 && p.Y is >370 and <465)
                    {if(arena.Over)EnterArena(arena.Count,arenaBack);else arena.Paused=false;}
                    continue;
                }
                if(arena.Nearby && p.X is >=535 and <=905 && p.Y is >=570 and <=672){arena.Light();continue;}
                if(Vector2.Distance(p,Pad)<175 && finger<0)finger=t.Id;
                for(int i=0;i<4;i++)if(Vector2.Distance(p,Keys[i])<(i==0?92:77))act=i;
            }
            if(t.Id==finger && t.State!=TouchLocationState.Released)
            {
                found=true;stick=(p-Pad)/87;
                if(stick.LengthSquared()>1)stick.Normalize();
                if(stick.LengthSquared()<.012f)stick=Vector2.Zero;
            }
        }
        if(!found){finger=-1;stick=Vector2.Zero;}
        bool over=arena.Over;
        arena.Step(dt,Plane(stick),act);
        if(!over&&arena.Over)Journal.Write($"INFO arena end hp={arena.Hero.Hp} seconds={arena.Time:F1}");
    }
    Texture2D Upload(G.Bitmap src)
    {
        int w=src.Width,h=src.Height;
        int[] data=new int[w*h];
        src.GetPixels(data,0,w,0,0,w,h);
        for(int i=0;i<data.Length;i++)
        {
            int p=data[i];
            data[i]=(p&unchecked((int)0xff00ff00))|((p&255)<<16)|((p>>16)&255);
        }
        var result=new Texture2D(GraphicsDevice,w,h);result.SetData(data);return result;
    }
    static readonly Vector2 Origin=new(1060,746);
    void PrepareGround()
    {
        solid=new Texture2D(GraphicsDevice,1,1);solid.SetData(new[]{Color.White});
        using var disk=G.Bitmap.CreateBitmap(96,96,G.Bitmap.Config.Argb8888);
        using var circle=new G.Canvas(disk);
        ink.Color=C(0xffffff);circle.DrawCircle(48,48,47,ink);
        disc=Upload(disk);
        using var image=G.Bitmap.CreateBitmap(2120,1492,G.Bitmap.Config.Argb8888);
        using var terrain=new G.Canvas(image);
        var original=canvas;canvas=terrain;
        try
        {
            terrain.DrawColor(C(0x182e30));
            PointF Coord(float x,float y){var p=Origin+Iso(new(x,y));return new(p.X,p.Y);}
            Polygon([Coord(-655,-458),Coord(655,-458),Coord(655,458),Coord(-655,458)],0x516745,0x948158,9);
            var rng=new Random(873);
            for(int i=0;i<2800;i++)
            {
                float x=rng.Next(-645,646),y=rng.Next(-449,450);
                var p=Coord(x,y);
                int color=Math.Abs(y-50*Math.Sin(x*.008))<62?0x9b865e:0x43583e;
                if(i%3==0)color+=0x0d0e09;
                Box(p.X-11,p.Y-5,rng.Next(9,43),rng.Next(5,18),color,8);
                if(i%5==1)Line(p,new(p.X+3,p.Y-6),2,0xa0ae63);
            }
            for(int j=0;j<320;j++)
            {
                int x=rng.Next(-960,961),y=rng.Next(-760,761);
                if(Math.Abs(x)<702&&Math.Abs(y)<509)continue;
                var p=Coord(x,y);Dot(p.X,p.Y,46,0x162e29);Dot(p.X,p.Y-23,36,0x284739);Dot(p.X-6,p.Y-38,25,0x36563e);
            }
            meadow=Upload(image);
        }
        finally{canvas=original;}
    }
    static Color Tint(int c)=>new((byte)(c>>16),(byte)(c>>8),(byte)c);
    void Oval(Vector2 p,float w,float h,int c,float opacity=1)=>batch.Draw(disc,p,null,Tint(c)*opacity,0,new(48,48),new Vector2(w/96,h/96),SpriteEffects.None,0);
    void Stroke(Vector2 a,Vector2 b,float width,int c)
    {
        var delta=b-a;
        batch.Draw(solid,a,null,Tint(c),MathF.Atan2(delta.Y,delta.X),new(0,.5f),new Vector2(delta.Length(),width),SpriteEffects.None,0);
    }
    void Meter(Vector2 p,float width,float value,int c)
    {
        Stroke(p,p+new Vector2(width,0),12,Bg);
        Stroke(p,p+new Vector2(width*Math.Clamp(value,0,1),0),8,c);
    }
    void PaintFighter(Arena.Fighter f,Vector2 p,bool hero)
    {
        var d=Iso(f.Face);d.Normalize();
        float wave=MathF.Sin(f.Stride);
        int coat=f.Flash>0?White:hero?0x298886:0xa53e30;
        Oval(p,65,28,0x13231a,.6f);
        if(f.Wind>0&&!hero)
        {
            Oval(p,148,94,0xec6b48,.24f);
            Stroke(p,p+d*84,6,0xff815a);
        }
        if(hero && arena.Sweep>0)Oval(p,292,184,0xffcf6a,.34f);
        var body=p+new Vector2(0,-29-Math.Abs(wave)*3);
        for(int k=-1;k<=1;k+=2)
        {
            var toe=p+new Vector2(k*10,0)+d*(wave*9*k);
            Stroke(body,toe,11,0x392d29);Oval(toe,15,9,0x241e1b);
        }
        Oval(body,48,46,Bg);Oval(body,42,40,coat);
        Stroke(body-new Vector2(16,-9),body+new Vector2(16,9),6,0x593d29);
        var head=body-new Vector2(0,27);
        Oval(head,36,39,0x33262b);Oval(head+d*3,30,32,hero?Skin[gear.Look/12%4]:0xc68a62);
        Oval(head-new Vector2(0,10),35,18,hero?Hair[gear.Look/2%6]:0x402827);
        for(int k=-1;k<=1;k+=2)Oval(head+d*7+new Vector2(k*5,2),4,5,Bg);
        float angle=MathF.Atan2(d.Y,d.X);
        var shield=body+new Vector2(-d.Y,d.X)*21+d*9;
        Oval(shield,25,32,Gold);Oval(shield,19,26,0x603827);
        if(hero&&arena.Guard>0)Oval(body,94,107,0x67dafe,.42f);
        float swing=hero?arena.Sweep>0?arena.Sweep*15:arena.Cool[0]>.13f?(arena.Cool[0]-.30f)*8:-.63f:f.Wind>0?-1.4f:f.Recover>.6f?.5f:-.5f;
        angle+=swing;
        var blade=new Vector2(MathF.Cos(angle),MathF.Sin(angle));var perp=new Vector2(-blade.Y,blade.X);
        var hand=body+new Vector2(d.Y,-d.X)*17+blade*15;
        Stroke(body,hand,10,coat);Stroke(hand,hand+blade*48,9,Bg);
        Stroke(hand,hand+blade*48,6,0xe3ece2);Stroke(hand-perp*9,hand+perp*9,5,Gold);
        if(!hero)Meter(head-new Vector2(27,30),54,f.Hp/70f,0xeb765b);
    }
    void DrawArena(float scale)
    {
        if(meadow==null)PrepareGround();
        var a=arena;
        int state=a.Over?a.Hero.Hp<=0?2:3:a.Paused?1:0;
        int key=state+(a.Nearby?4:0)+(a.Lit?8:0);
        if(overlay!=key)
        {
            overlay=key;bitmap.EraseColor(G.Color.Transparent);buttons.Clear();
            Box(28,16,450,86,Bg);Text(49,42,"ОЗ",19);Text(49,76,"Силы",19);
            Box(1010,15,190,67,Bg);Text(1105,49,"Пауза",26,White,true);
            Box(1220,15,195,67,Bg);Text(1318,49,"Выйти",26,White,true);
            Box(556,19,338,53,Bg);Text(725,46,a.Count==0?"Старая застава":"Тренировка   /   "+a.Count,23,Gold,true);
            for(int i=0;i<4;i++)
            {
                var p=Keys[i];Dot(p.X,p.Y,i==0?85:67,Bg);Dot(p.X,p.Y,i==0?80:62,i==0?Red:Blue);
                Text(p.X,p.Y-6,new[]{"Удар","Рывок","Вихрь","Блок"}[i],i==0?31:24,White,true);
            }
            if(state==0&&a.Nearby)
            {
                Box(535,578,370,84,Gold);Text(720,620,a.Lit?"Потушить костёр":"Зажечь костёр",26,Bg,true);
            }
            if(state!=0)
            {
                Box(388,222,664,265,Bg);Text(720,301,new[]{"","Пауза","Поражение","Победа"}[state],46,Gold,true);
                Box(524,371,392,87,Blue);Text(720,413,state==1?"Продолжить":"Заново",30,White,true);
            }
            bitmap.GetPixels(pixels,0,W,0,0,W,H);
            for(int i=0;i<pixels.Length;i++){int p=pixels[i];pixels[i]=(p&unchecked((int)0xff00ff00))|((p&255)<<16)|((p>>16)&255);}
            texture.SetData(pixels);
        }
        GraphicsDevice.Clear(Tint(0x182e30));
        batch.Begin(transformMatrix:Matrix.CreateScale(scale)*Matrix.CreateTranslation(viewport.X,viewport.Y,0));
        var center=new Vector2(720,383)-Iso(a.Hero.Pos);
        batch.Draw(meadow,center-Origin,Color.White);
        foreach(var (pos,r) in a.Props)
        {
            var p=center+Iso(pos);
            Oval(p,r*2.35f,r*1.35f,0x293d32);
            Oval(p-new Vector2(0,15),r*2,r*1.57f,0x4d5651);
            Oval(p-new Vector2(4,27),r*1.8f,r*1.12f,0x909881);
            Oval(p-new Vector2(10,34),r,r*.48f,0xb8b899);
        }
        if(a.Count==0)
        {
            Vector2 fire=center+Iso(Arena.Hearth);
            Oval(fire,98,61,0x423e35);
            for(int i=0;i<10;i++)
            {
                var off=new Vector2(44*MathF.Cos(.628f*i),27*MathF.Sin(.628f*i));
                Oval(fire+off,21,17,0xb7ae9c);
            }
            Stroke(fire-new Vector2(25,11),fire+new Vector2(25,11),11,0x70371d);
            Stroke(fire-new Vector2(25,-11),fire+new Vector2(25,-11),11,0x864724);
            if(a.Lit)
            {
                Oval(fire,209,127,0xffac33,.25f);
                for(int i=0;i<7;i++)
                {
                    float t=(a.Time*1.35f+i/7f)%1;
                    Oval(fire+new Vector2(12*MathF.Sin(t*8+i),-t*54),28*(1-t),37*(1-t),i%2==0?Gold:0xff6826);
                }
            }
        }
        foreach(var f in a.Foes)if(f.Hp>0)PaintFighter(f,center+Iso(f.Pos),false);
        PaintFighter(a.Hero,center+Iso(a.Hero.Pos),true);
        Oval(Pad,241,241,Bg,.55f);Oval(Pad,170,170,Soft,.68f);Oval(Pad+stick*87,98,98,Gold,.91f);
        batch.Draw(texture,Vector2.Zero,Color.White);
        Meter(new(124,42),326,a.Hero.Hp/100f,0xe06445);Meter(new(124,76),326,a.Energy/100,0x73c898);
        for(int i=0;i<4;i++)Meter(Keys[i]+new Vector2(-34,29),68,1-a.Cool[i]/(i switch{0=>.44f,1=>1.35f,2=>3f,_=>1.7f}),Gold);
        batch.End();
    }
}
