using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Microsoft.Xna.Framework.Input.Touch;
using G=Android.Graphics;
using V=System.Numerics.Vector2;

namespace Eirdan;
public partial class Client
{
    Arena field;
    string arenaOrigin;
    Texture2D ground,sprites,disc,solid,diamond;
    static readonly Vector2 Pad=new(159,554);
    Vector2 stick;
    int finger=-1;
    bool bringBow=true,bringSpear=true,quiet,strong;
    float thinkDelay,fordTime;
    string hud;
    HashSet<Arena.Tile> reachable=[];
    void ArenaMenu(string from){arenaOrigin=from;Go("arenaMenu");}
    void ArenaOptions()
    {
        Text(265,45,"Старая переправа",32,Gold);
        Btn(943,15,235,"Назад",()=>Go(arenaOrigin));
        Box(52,119,1336,454);
        Text(720,180,"Кого взять с собой?",40,Gold,true);
        Btn(232,233,460,bringBow?"Лучница   •   в отряде":"+   Лучница",()=>bringBow=!bringBow,bringBow?Blue:Soft,78);
        Btn(748,233,460,bringSpear?"Копейщик   •   в отряде":"+   Копейщик",()=>bringSpear=!bringSpear,bringSpear?Blue:Soft,78);
        Text(720,373,"Иди стиком или касанием. При сближении с врагом начнётся бой.",26,White,true);
        Text(720,435,"Шаг стоит 1 ОД. Нажми на врага для удара. Защита завершает ход.",26,White,true);
        Text(720,512,"Пробная локация • состав и потери не влияют на кампанию",24,Muted,true);
        Btn(232,602,460,"Прогулка",()=>EnterFord(true),Blue,78);
        Btn(748,602,460,"Засада",()=>EnterFord(false),Gold,78);
    }
    void EnterFord(bool peace)
    {
        PrepareFord();
        quiet=peace;field=new(bringBow,bringSpear,peace);
        hud=null;strong=false;finger=-1;stick=Vector2.Zero;thinkDelay=0;
        Journal.Write($"INFO ford peaceful={peace} bow={bringBow} spear={bringSpear}");
        Go("arena");
    }
    void ArenaInput(float dt)
    {
        if(viewport.Width<=0)return;
        var a=field;
        fordTime+=dt;
        bool found=false;
        foreach(var t in TouchPanel.GetState())
        {
            var p=new Vector2((t.Position.X-viewport.X)*W/viewport.Width,(t.Position.Y-viewport.Y)*H/viewport.Height);
            if(t.State==TouchLocationState.Pressed)
            {
                if(p.Y<88&&p.X>1250){Go("arenaMenu");return;}
                if(a.Lost||a.Won)
                {
                    if(p.Y>600&&p.X>1110){EnterFord(quiet);return;}
                    if(a.Lost)continue;
                }
                if(!a.Fighting&&p.X<320&&p.Y>400)finger=t.Id;
                else if(!a.Fighting&&!a.Won&&!quiet&&p.X>1160&&p.Y>610)a.Start();
                else if(!a.Fighting)
                {
                    var c=a.Near(new(p.X,p.Y));
                    if(V.Distance(c.P,new(p.X,p.Y))<53)a.Move(c);
                }
                else if(!a.Actor.Enemy&&!a.Moving&&a.Impact==0)
                {
                    if(p.Y>=624)
                    {
                        if(p.X>=1130)a.End();
                        else if(p.X>=880)a.End(true);
                        else if(p.X>=580)strong=!strong;
                        else strong=false;
                    }
                    else
                    {
                        var v=new V(p.X,p.Y);
                        var target=a.Team.Where(u=>u.Enemy&&u.Hp>0&&Math.Abs(u.Pos.X-p.X)<39&&p.Y>=u.Pos.Y-99&&p.Y<=u.Pos.Y+12)
                            .MinBy(u=>V.DistanceSquared(u.Pos-new V(0,40),v));
                        var c=a.Near(v);
                        if(target!=null){if(a.Hit(target,strong))strong=false;}
                        else if(V.Distance(c.P,v)<45)a.Move(c);
                    }
                }
            }
            if(t.Id==finger&&t.State!=TouchLocationState.Released&&!a.Fighting)
            {
                found=true;stick=(p-Pad)/92;
                if(stick.Length()>1)stick.Normalize();
            }
        }
        if(!found){finger=-1;stick=Vector2.Zero;}
        a.Walk(new(stick.X,stick.Y));
        a.Step(dt);
        if(a.Fighting&&!a.Moving&&a.Impact==0)
        {
            if(a.AP==0){a.End();strong=false;}
            if(a.Actor.Enemy)
            {
                strong=false;thinkDelay-=dt;
                if(thinkDelay<=0){a.Think();thinkDelay=.35f;}
            }
            else thinkDelay=.5f;
        }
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
    static Color Tint(int c)=>new((byte)(c>>16),(byte)(c>>8),(byte)c);
    void Oval(Vector2 p,float w,float h,int c,float opacity=1)=>batch.Draw(disc,p,null,new Color(Tint(c),opacity),0,new(48,48),new Vector2(w/96,h/96),SpriteEffects.None,0);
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
    void PrepareFord()
    {
        if(ground!=null)return;
        Texture2D Load(string name)
        {
            using var stream=typeof(Client).Assembly.GetManifestResourceStream(name+".png")??throw new IOException(name);
            using var image=G.BitmapFactory.DecodeStream(stream);
            return Upload(image);
        }
        solid=new Texture2D(GraphicsDevice,1,1);solid.SetData(new[]{Color.White});
        using var disk=G.Bitmap.CreateBitmap(96,96,G.Bitmap.Config.Argb8888);
        using var circle=new G.Canvas(disk);
        ink.Color=C(0xffffff);circle.DrawCircle(48,48,47,ink);
        disc=Upload(disk);
        disk.EraseColor(G.Color.Transparent);
        using var path=new G.Path();
        path.MoveTo(0,24);path.LineTo(48,0);path.LineTo(96,24);path.LineTo(48,48);path.Close();
        circle.DrawPath(path,ink);diamond=Upload(disk);
        sprites=Load("party");ground=Load("ford");
    }
    void FordHud()
    {
        var a=field;var u=a.Fighting?a.Actor:a.Hero;
        string key=$"{u.Id} {u.Cell.P} {u.Hp} {u.Energy} {a.AP} {strong} {a.Message} {a.Fighting}";
        if(key==hud)return;
        hud=key;
        Journal.Write("INFO ford "+a.Message);
        if(a.Fighting)reachable=a.Routes(u,a.AP).Keys.ToHashSet();
        bitmap.EraseColor(G.Color.Transparent);buttons.Clear();
        void Label(int x,int y,int w,string s,bool active=false)
        {
            Box(x,y,w,65,active?Gold:0xab8858,9);
            Box(x+2,y+2,w-4,61,active?0x30534d:0x211d1a,8);
            Text(x+w/2,y+32,s,24,active?Gold:White,true,w-18);
        }
        Label(1260,14,160,"Выйти");
        Label(18,14,310,$"{u.Name}   •   {u.Hp} ОЗ");
        Label(389,14,675,a.Message,true);
        if(a.Fighting)
        {
            Label(18,637,305,$"ОД {a.AP}/8   •   Силы {u.Energy}");
            if(!u.Enemy)
            {
                Label(336,637,228,u.Bow?"Выстрел   3":"Удар   3",!strong);
                Label(582,637,280,u.Bow?"Мощный выстрел   5":"Мощный удар   5",strong);
                Label(882,637,229,"Защита   2");
                Label(1130,637,290,"Конец хода");
            }
            else Label(580,637,280,"Ход врага");
        }
        else if(a.Won||a.Lost)Label(1120,629,300,"Заново",true);
        else if(!quiet)Label(1170,629,250,"Начать бой");
        bitmap.GetPixels(pixels,0,W,0,0,W,H);
        for(int i=0;i<pixels.Length;i++){int p=pixels[i];pixels[i]=(p&unchecked((int)0xff00ff00))|((p&255)<<16)|((p>>16)&255);}
        texture.SetData(pixels);
    }
    void DrawArena(float scale)
    {
        var a=field;
        FordHud();
        GraphicsDevice.Clear(Color.Black);
        batch.Begin(blendState:BlendState.NonPremultiplied,transformMatrix:Matrix.CreateScale(scale)*Matrix.CreateTranslation(viewport.X,viewport.Y,0));
        batch.Draw(ground,new Rectangle(0,0,W,H),Color.White);
        Vector2 At(V v)=>new(v.X,v.Y);
        if(a.Fighting)
        foreach(var c in a.Tiles)
        {
            var p=At(c.P);
            bool target=a.On(c)?.Enemy==true&&!a.Actor.Enemy&&a.Range(a.Actor,c);
            bool free=reachable.Contains(c)&&!a.Actor.Enemy;
            var col=target?Red:c==a.Actor.Cell?Gold:free?0x30b6bb:White;
            batch.Draw(diamond,p-new Vector2(48,24),new Color(Tint(col),target?.67f:free?.36f:.07f));
            var h=new Vector2(48,0);var v=new Vector2(0,24);
            int edge=target?0xff7350:free?0x87ddd3:0x968e7c;
            Stroke(p-h,p-v,1.3f,edge);Stroke(p-v,p+h,1.3f,edge);
            Stroke(p+h,p+v,1.3f,edge);Stroke(p+v,p-h,1.3f,edge);
        }
        foreach(var u in a.Team.Where(t=>t.Hp>0).OrderBy(t=>t.Pos.Y))
        {
            var p=At(u.Pos);
            if(u==(a.Fighting?a.Actor:a.Hero))Oval(p,77,32,Gold);
            Oval(p,72,28,0x15120f,.75f);
            var offset=u.Path.Count>0?Math.Abs(MathF.Sin(fordTime*15))*5:0;
            if(a.Impact>0&&u.Pos==a.Source)p+=(At(a.Target)-p)*(.12f*MathF.Sin(a.Impact*9.8f));
            var crop=new Rectangle(u.Id%3*512,u.Id/3*512,512,512);
            bool flip=u.Path.TryPeek(out var next)&&(next.P.X<u.Pos.X)!=u.Enemy;
            batch.Draw(sprites,p-new Vector2(0,offset),crop,a.Impact>0&&u.Pos==a.Target?Color.Salmon:Color.White,
                0,new Vector2(256,u.Id<3?464:438),.245f,flip?SpriteEffects.FlipHorizontally:SpriteEffects.None,0);
            if(a.Fighting||u.Hp<Arena.Pawn.Life(u.Id))
                Meter(p-new Vector2(32,105),64,u.Hp/(float)Arena.Pawn.Life(u.Id),u.Guard?Gold:u.Enemy?0xed6049:0x64dbc1);
        }
        if(a.Impact>0)
            Stroke(At(a.Source)-new Vector2(0,51),At(a.Target)-new Vector2(0,51),3,Gold);
        if(!a.Fighting&&!a.Lost)
        {
            Oval(Pad,216,216,0x17140f,.54f);
            Oval(Pad+stick*68,84,84,0xd7b782,.77f);
        }
        batch.Draw(texture,Vector2.Zero,Color.White);
        batch.End();
    }
}
