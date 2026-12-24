using Godot;
using System;
using System.Linq;
using System.Collections.Generic;
using static Godot.Mathf;

public partial class Battle:Control
{
    Clash fight;
    Clash.Man[] sorted;
    Texture2D ground,atlas;
    SubViewport canvas;
    Node2D field;
    Control hud;
    int groundScale;
    bool setup=true,paused,close,pointOrder,dragged;
    float speed=1,bank,finish;
    readonly Dictionary<int,ImageTexture> terrain=new();
    Vector2 camera,start,origin;
    int finger=-1;
    readonly List<(Rect2 box,Action run)> buttons=new();
    static readonly Color Ink=new("131719ed"),Gold=new("e8bc78"),White=new("f5e9d1"),Blue=new("75d6ff"),Red=new("ff886b");
    float W=>Size.X;
    float H=>Size.Y;
    bool Direct=>fight.Hero?.Alive==true;
    float Pixels=>close?(fight.Count==1?64:42):Min((canvas.Size.X-84)/(fight.Half.X*2),(canvas.Size.Y-82)/(fight.Half.Y*1.16f));
    Vector2 Iso(Vector2 p)=>p*new Vector2(1,.58f)*Pixels;
    Vector2 World(Vector2 p)=>camera+(p-Size/2)*.5f/new Vector2(Pixels,Pixels*.58f);
    Vector2 Screen(Vector2 p)=>(Vector2)canvas.Size/2+Iso(p-camera);
    public override void _Ready(){
        Engine.MaxFps=60;
        var args=OS.GetCmdlineUserArgs();
        if(args.Contains("--bake")){new SoldierBake().Bake();GetTree().Quit();return;}
        atlas=GD.Load<Texture2D>("res://Soldiers.png");
        canvas=new SubViewport{Disable3D=true,RenderTargetUpdateMode=SubViewport.UpdateMode.Always};
        AddChild(canvas);field=new Node2D{TextureFilter=TextureFilterEnum.Nearest};
        canvas.AddChild(field);field.Draw+=Paint;
        var display=new TextureRect{Texture=canvas.GetTexture(),TextureFilter=TextureFilterEnum.Nearest,
            ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize,MouseFilter=MouseFilterEnum.Ignore,
            Material=new ShaderMaterial{Shader=GD.Load<Shader>("res://Dusk.gdshader")}};
        AddChild(display);display.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
        hud=new Control{MouseFilter=MouseFilterEnum.Ignore};
        AddChild(hud);hud.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);hud.Draw+=Panel;
        Resized+=Resize;Resize();New(10,false,true);
        if(args.Contains("--clash-test"))CallDeferred(nameof(CheckClash));
    }
    void Resize()=>canvas.Size=new(Max(2,(int)W/2),Max(2,(int)H/2));
    void New(int count,bool personal,bool menu=false){
        bool replace=fight?.Count!=count;
        fight=new(count,personal,Random.Shared.Next());sorted=(Clash.Man[])fight.Men.Clone();
        if(replace){
            groundScale=Moor.Unit(count);
            if(!terrain.TryGetValue(count,out var texture)){
                using var image=new Moor(fight).ImageData();
                terrain[count]=texture=ImageTexture.CreateFromImage(image);
            }
            ground=texture;
        }
        setup=menu;paused=true;close=personal&&count>1;pointOrder=false;
        speed=1;bank=finish=0;camera=close?fight.Hero.P:Vector2.Zero;
        buttons.Clear();finger=-1;
    }
    public override void _Notification(int what){
        if(what==NotificationApplicationPaused||what==NotificationApplicationFocusOut) {paused=true;finger=-1;}
    }
    public override void _Process(double delta){
        if(fight==null)return;
        float dt=Min((float)delta,.08f);
        if(!setup&&!paused&&!fight.Over){
            bank+=dt*speed;
            while(bank>=1f/30){fight.Tick(1f/30);bank-=1f/30;}
        }
        if(fight.Over)finish+=dt;
        if(!Direct&&fight.Hero!=null&&close&&fight.Hero.Death<.04f)close=false;
        if(!close)camera=Vector2.Zero;
        else if(Direct&&finger<0&&!pointOrder)camera=camera.Lerp(fight.Hero.P,1-Exp(-dt*7));
        field.QueueRedraw();hud.QueueRedraw();
    }
    static int Depth(Clash.Man a,Clash.Man b)=>a.Alive==b.Alive?a.P.Y.CompareTo(b.P.Y):a.Alive?1:-1;
    void Paint(){
        if(fight==null)return;
        var extent=ground.GetSize()*(Pixels/groundScale);
        field.DrawTextureRect(ground,new Rect2(Screen(Vector2.Zero)-extent/2,extent),false);
        if(fight.Orders==Clash.Order.March)Ring(fight.Flag,Blue);
        if(fight.Destination is Vector2 dst){
            Ring(dst,Gold);field.DrawDashedLine(Screen(fight.Hero.P),Screen(dst),Gold,1,5);
        }
        Array.Sort(sorted,Depth);
        foreach(var m in sorted){
            Vector2 p=Screen(m.P);
            if(!m.Alive||p.X< -80||p.Y< -80||p.X>canvas.Size.X+80||p.Y>canvas.Size.Y+100)continue;
            field.DrawLine(p-Vector2.Right*Pixels*.23f,p+Vector2.Right*Pixels*.48f,new Color(0,0,0,.49f),Pixels*.26f);
        }
        foreach(var m in sorted){
            var p=Screen(m.P).Round();float s=Pixels/34;
            if(p.X< -90||p.Y< -90||p.X>canvas.Size.X+90||p.Y>canvas.Size.Y+110)continue;
            bool hero=m==fight.Hero&&m.Alive;
            if(hero)Ring(m.P,fight.Guard>0?Blue:Gold);
            int frame=!m.Alive?Min(19,16+(int)((m.Death+finish)*9)):m.Swing>0?9+Clamp((int)((.57f-m.Swing)*12),0,6):m.Moving?(int)m.Stride:8;
            int row=(RoundToInt(m.Angle*8/Pi)+16)%16+(m.Red?16:0);
            Color tint=!m.Alive?new(.67f,.60f,.55f):m.Hit>.12f?new(1.7f,.63f,.55f):hero?new(1.25f,1.22f,1.12f):Colors.White;
            field.DrawTextureRectRegion(atlas,new Rect2(p-new Vector2(64,87)*s,Vector2.One*128*s),new Rect2(frame*128,row*128,128,128),tint);
            if(!m.Alive)continue;
            if(hero||fight.Count==1||m.Hit>0&&Pixels>19){
                var top=p+Vector2.Up*Pixels*1.87f;
                field.DrawRect(new Rect2(top-Vector2.Right*12,new Vector2(24,4)),Ink);
                field.DrawRect(new Rect2(top-Vector2.Right*11+Vector2.Down,new Vector2(22*m.Hp/100f,2)),hero?Gold:m.Red?Red:Blue);

            }
            if(m.Parry>0||m.Hit>0){
                Vector2 c=p-Vector2.Down*Pixels;
                for(int i=0;i<6;i++){
                    var a=Vector2.Right.Rotated(i*1.05f);
                    float radius=Pixels*(.9f-2*Max(m.Parry,m.Hit));
                    field.DrawLine(c+a*radius,c+a*(radius+3),m.Parry>0?Gold:Red,1);
                }
            }
        }
        if(Direct){
            var arrow=Screen(fight.Hero.P)+Vector2.Up*(Pixels*1.87f+2);
            field.DrawColoredPolygon(new[]{arrow+new Vector2(-6,-8),arrow+new Vector2(6,-8),arrow},Gold);
            if(fight.Guard>0)field.DrawArc(Screen(fight.Hero.P)-Vector2.Down*Pixels*.72f,Pixels*.69f,0,Tau,32,Blue,2);
        }
    }
    void Ring(Vector2 pos,Color c){
        field.DrawSetTransform(Screen(pos),0,new(1,.58f));
        field.DrawArc(Vector2.Zero,Pixels*.63f,0,Tau,32,c,2);
        field.DrawSetTransform(Vector2.Zero);
    }
    public override void _Input(InputEvent e){
        if(fight==null)return;
        if(e is InputEventScreenTouch t){
            if(t.Pressed&&finger==-1){finger=t.Index;start=t.Position;origin=camera;dragged=false;}
            else if(!t.Pressed&&finger==t.Index){
                finger=-1;if(!dragged&&!t.Canceled)Tap(t.Position);
            }
        }
        if(e is InputEventScreenDrag d&&finger==d.Index&&start.DistanceTo(d.Position)>16){
            dragged=true;
            if(close)camera=(origin+(start-d.Position)*.5f/new Vector2(Pixels,Pixels*.58f)).Clamp(-fight.Half,fight.Half);
        }
    }
    void Tap(Vector2 p){
        foreach(var b in buttons)if(b.box.HasPoint(p)){b.run();return;}
        if(setup||fight.Over||p.Y<87||p.Y>H-98)return;
        Vector2 pos=World(p);
        if(pointOrder||!Direct){
            fight.Command(Clash.Order.March,pos);pointOrder=false;return;
        }
        Clash.Man target=null;float best=Max(28,Pixels*.88f);
        foreach(var m in fight.Men){
            if(!m.Red||!m.Alive)continue;
            var center=Screen(m.P)*2-Vector2.Down*Pixels*1.25f;
            float d=p.DistanceTo(center);
            if(d<best){best=d;target=m;}
        }
        fight.Move(pos,target);
    }
    void Label(string str,float x,float y,int size,Color color){
        var font=ThemeDB.FallbackFont;
        var width=font.GetStringSize(str,HorizontalAlignment.Left,-1,size).X;
        hud.DrawString(font,new Vector2(x-width/2,y+size*.34f).Round(),str,HorizontalAlignment.Left,-1,size,color);
    }
    void Box(Rect2 box,Color line){
        hud.DrawRect(box,Ink);hud.DrawRect(box,line,false,2);
    }
    void Btn(string text,float x,float y,float width,Action run,bool chosen=false,int font=24){
        var rect=new Rect2(x-width/2,y-33,width,66);
        Box(rect,chosen?Gold:new("76674f"));
        if(chosen)hud.DrawRect(rect.Grow(-3),new Color("79552caa"));
        Label(text,x,y,font,chosen?Gold:White);
        buttons.Add((rect,run));
    }
    string Arena=>fight.Count==1?"Каменный двор":fight.Count==10?"Лесная дорога":"Вересковое поле";
    void Panel(){
        if(fight==null)return;
        buttons.Clear();
        float mid=W/2,bottom=H-52;
        if(setup){
            Box(new(mid-442,14,884,139),new("997343"));
            Label("Э Й Р Д А Н    /    "+Arena.ToUpperInvariant(),mid,48,26,Gold);
            int i=-1;
            foreach(int n in new[]{1,10,100}){
                Btn(n+"  ×  "+n,mid+i++*264,104,245,()=>New(n,false,true),fight.Count==n,29);
            }
            Box(new(mid-525,H-153,1050,143),new("997343"));
            Label("Выбери режим управления. Бой начнётся на паузе.",mid,H-121,23,White);
            Btn("В бой",mid-318,H-61,285,()=>New(fight.Count,true),true,28);
            Btn("Командовать",mid,H-61,315,()=>New(fight.Count,false),false,27);
            Btn("Карта мира",mid+318,H-61,285,()=>GetTree().ChangeSceneToFile("res://Valley.tscn"));
            return;
        }
        hud.DrawRect(new(0,0,W,88),Ink);
        Btn("Меню",112,44,154,()=>New(fight.Count,false,true));
        Btn(close?"Общий план":"Приблизить",311,44,213,()=>{
            close=!close;if(close)camera=Direct?fight.Hero.P:Vector2.Zero;
        });
        Label("СВОИ   "+fight.Blue,mid-162,40,28,Blue);
        Label("ВРАГ   "+fight.Red,mid+162,40,28,Red);
        Label(TimeSpan.FromSeconds(fight.Time).ToString(@"mm\:ss"),mid,40,25,Gold);
        hud.DrawRect(new(mid-222,67,211f*fight.Blue/fight.Count,4),Blue);
        hud.DrawRect(new(mid+222-211f*fight.Red/fight.Count,67,211f*fight.Red/fight.Count,4),Red);
        Btn("×"+speed,W-330,44,109,()=>speed=speed==1?2:speed==2?.5f:1);
        Btn(paused?(fight.Time==0?"Начать":"Продолжить"):"Пауза",W-152,44,215,()=>paused=!paused,paused,27);
        if(fight.Over){
            if(finish<.58f)return;
            Box(new(mid-339,H/2-115,678,230),Gold);
            Label(fight.Red==0?"ПОБЕДА":"ПОРАЖЕНИЕ",mid,H/2-67,36,Gold);
            Label($"Потери своих   {fight.Count-fight.Blue}     •     Потери врага   {fight.Count-fight.Red}",mid,H/2-14,24,White);
            Btn("Ещё раз",mid-150,H/2+57,274,()=>New(fight.Count,fight.Hero!=null),true);
            Btn("Другой бой",mid+150,H/2+57,274,()=>New(fight.Count,false,true));
            return;
        }
        if(paused||pointOrder){
            string msg=pointOrder?"Укажи, куда вести отряд":Direct?"Касание земли — идти. Враг — подойти и ударить. Удар — ближайшая цель.":"Касание поля — переместить строй. «В атаку» — бойцы сами выберут цели.";
            Box(new(mid-575,96,1150,47),new("786846"));Label(msg,mid,119,23,White);
        }
        hud.DrawRect(new(0,H-100,W,100),Ink);
        if(Direct){
            Label("Жизнь   "+fight.Hero.Hp,W-429,bottom,23,Gold);
            Btn(fight.Guard>0?"Щит поднят":fight.GuardDelay>0?fight.GuardDelay.ToString("0.0"):"Блок",W-269,bottom,154,fight.Block,fight.Guard>0,21);
            Btn(fight.Hero.Swing>0?"Взмах":fight.Hero.Cooldown>0?fight.Hero.Cooldown.ToString("0.0"):"Удар",W-107,bottom,145,fight.Attack,true);
        }else Label(fight.Hero!=null?"Герой пал  •  Командование":"Командование отрядом",W-278,bottom,26,Gold);
        if(fight.GroupCount==0){
            Label("Ты сражаешься один",240,bottom,24,White);return;
        }
        void Order(Clash.Order o){pointOrder=false;fight.Command(o);}
        Btn("В атаку",122,bottom,164,()=>Order(Clash.Order.Charge),fight.Orders==Clash.Order.Charge&&!pointOrder);
        Btn("Стоять",301,bottom,164,()=>Order(Clash.Order.Hold),fight.Orders==Clash.Order.Hold&&!pointOrder);
        Btn("К точке",480,bottom,164,()=>pointOrder=!pointOrder,pointOrder||fight.Orders==Clash.Order.March);
        if(Direct)Btn("За мной",659,bottom,164,()=>Order(Clash.Order.Follow),fight.Orders==Clash.Order.Follow&&!pointOrder);
    }
    public string Probe()=> $"{fight.Count}/{setup}/{paused}/{Direct}/{fight.Orders}/{fight.Guard>0}/{fight.Destination!=null}/{fight.Hero?.Swing>0}";
    void CheckClash(){
        try{
            foreach(int n in new[]{1,10,100}){
                for(int seed=0;seed<12;seed++){
                    var g=new Clash(n,false,seed);
                    for(int i=0;i<30*180&&!g.Over;i++)g.Tick(1f/30);
                    if(!g.Over||g.Blue+g.Red==0||g.Men.Count(m=>m.Alive)!=g.Blue+g.Red)throw new Exception($"stuck {n} {seed} {g.Blue} {g.Red}");
                }
                New(n,true);
                fight.Move(Vector2.Zero);
                fight.Block();
                if(fight.Guard<=0)throw new Exception("block");
                var old=fight.Hero.P;
                for(int i=0;i<10;i++)fight.Tick(1f/30);
                if(fight.Hero.P==old)throw new Exception("walk");
                fight.Command(Clash.Order.Follow);
                fight.Command(Clash.Order.March,Vector2.Zero);
                fight.Command(Clash.Order.Hold);
                fight.Command(Clash.Order.Charge);
                for(int i=0;i<900&&!fight.Over;i++){fight.Attack();fight.Tick(1f/30);}
                GD.Print($"CLASH_PASS {n} x {n}   hero HP {fight.Hero.Hp}");
            }
            GetTree().Quit();
        }catch(Exception e){GD.PrintErr(e);GetTree().Quit(1);}
    }
}
