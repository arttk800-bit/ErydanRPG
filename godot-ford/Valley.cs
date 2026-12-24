using Godot;
using System.Linq;
using static Godot.Mathf;

public partial class Valley:Control
{
    const string File="user://valley.cfg";
    readonly Region world=new();
    Texture2D chart;
    Ford local;
    int selected=-1,touch=-1;
    float zoom=1,elapsed;
    Vector2 pan,start,origin;
    bool dragged,checking;
    static readonly Vector2 Paper=new(1774,887);
    static readonly Color Ink=new("162325"),Dark=new("172022ed"),Gold=new("ebbd70"),Ivory=new("fff0cf"),Green=new("215952");
    float Bar=>Size.Y-104;
    float ScaleMap=>Min(Size.X/Paper.X,Bar/Paper.Y)*zoom;
    Vector2 Center=>new(Size.X*.5f,Bar*.5f);
    Vector2 At(Vector2 p)=>Center+pan+(p-Paper*.5f)*ScaleMap;
    Vector2 Reverse(Vector2 p)=>Paper*.5f+(p-Center-pan)/ScaleMap;
    public override void _Ready()
    {
        Engine.MaxFps=60;
        chart=GD.Load<Texture2D>("res://Valley.png");
        checking=OS.GetCmdlineUserArgs().Contains("--region-test");
        if(checking)CallDeferred(nameof(CheckRegion));else world.Load(File);
        GetTree().AutoAcceptQuit=false;
        GetTree().QuitOnGoBack=false;
        Resized+=LimitPan;
        QueueRedraw();
    }
    void Save()
    {
        local?.Record();if(checking)return;
        world.Save(File);elapsed=0;
    }
    public override void _Notification(int what)
    {
        if(!IsNodeReady())return;
        if(what==NotificationApplicationPaused||what==NotificationApplicationFocusOut)
        {world.Speed=0;touch=-1;Save();QueueRedraw();}
        if(what==NotificationWMGoBackRequest)
        {
            if(local!=null)Back();
            else if(selected>=0){selected=-1;QueueRedraw();}
            else{Save();GetTree().Quit();}
        }
        if(what==NotificationWMCloseRequest){Save();GetTree().Quit();}
    }
    void Enter(int n)
    {
        if(local!=null||(n<0?!world.AtCamp:world.Here!=n))return;
        world.Speed=0;world.Path.Clear();world.Destination=-1;selected=-1;Save();
        OpenArea(n);
    }
    void Leave()
    {
        if(local==null)return;
        Save();CloseArea();
        Show();QueueRedraw();
    }
    public override void _Process(double delta)
    {
        float dt=Min((float)delta,.15f);
        if(local!=null){world.Minutes+=dt;elapsed+=dt;if(elapsed>5)Save();return;}
        if(world.Speed==0)return;
        elapsed+=dt;
        bool arrived=world.Advance(dt);
        if(zoom>1&&!dragged)Follow();
        if(arrived){selected=world.Here;Save();}
        else if(elapsed>4)Save();
        QueueRedraw();
    }
    void LimitPan()
    {
        var limit=(Paper*ScaleMap*.5f-Center).Max(Vector2.Zero);
        pan=pan.Clamp(-limit,limit);QueueRedraw();
    }
    void Follow(){pan=(Paper*.5f-world.Pos)*ScaleMap;LimitPan();}
    public override void _Input(InputEvent e)
    {
        if(local!=null){local._Input(e);return;}
        if(e is InputEventScreenTouch t)
        {
            if(t.Pressed&&touch<0){touch=t.Index;start=t.Position;origin=pan;dragged=false;}
            else if(!t.Pressed&&touch==t.Index)
            {
                touch=-1;if(!dragged&&!t.Canceled)Tap(t.Position);dragged=false;
            }
        }
        if(e is InputEventScreenDrag d&&d.Index==touch&&d.Position.DistanceTo(start)>12)
        {dragged=true;pan=origin+d.Position-start;LimitPan();}
    }
    bool HasName(int i)=>zoom>1||i is 0 or 1 or 2 or 3 or 4 or 6 or 7;
    Rect2 Tag(int i)
    {
        var p=At(Region.Sites[i].P);
        float w=ThemeDB.FallbackFont.GetStringSize(Region.Sites[i].Name,HorizontalAlignment.Left,-1,20).X+22;
        return new Rect2(Clamp(p.X-w/2,4,Size.X-w-4),p.Y+13,w,32);
    }
    void Tap(Vector2 p)
    {
        QueueRedraw();
        if(p.Y>=Bar)
        {
            float x=p.X-Size.X;
            if(x>=-180){zoom=zoom==1?1.65f:zoom<2?2.45f:1;Follow();}
            else if(x>=-375)Follow();
            else if(x>=-480){world.Speed=3;selected=-1;}
            else if(x>=-585){world.Speed=1;selected=-1;}
            else if(x>=-730)world.Speed=0;
            else if(x>=-955)
            {
                selected=-1;
                if(!world.HasCamp)world.CampAt=world.Pos;
                if(world.AtCamp)Enter(-1);
                else world.Go(world.CampAt);
            }
            else if(world.Here>=0){selected=world.Here;world.Speed=0;}
            Save();return;
        }
        if(selected>=0&&p.Y>=Bar-135)
        {
            if(p.X>Size.X-130){selected=-1;return;}
            if(p.X>Size.X-390)
            {
                if(world.Here==selected)Enter(selected);
                else{world.Go(Region.Sites[selected].P,selected);selected=-1;Save();}
            }
            return;
        }
        int nearest=Enumerable.Range(0,Region.Sites.Length).MinBy(i=>At(Region.Sites[i].P).DistanceSquaredTo(p));
        Vector2 v=Reverse(p);
        int tag=Enumerable.Range(0,Region.Sites.Length).FirstOrDefault(i=>HasName(i)&&Tag(i).HasPoint(p),-1);
        if(tag>=0)nearest=tag;
        if(tag>=0||At(Region.Sites[nearest].P).DistanceTo(p)<43)
        {selected=nearest;world.Speed=0;}
        else if(selected>=0)selected=-1;
        else if(v.X>=0&&v.Y>=0&&v.X<Paper.X&&v.Y<Paper.Y){world.Go(v);Save();}
    }
    void Label(Vector2 p,string s,int size,Color c,float width=-1)
    {
        DrawString(ThemeDB.FallbackFont,p,s,width<0?HorizontalAlignment.Left:HorizontalAlignment.Center,width,size,c);
    }
    void Button(float x,float y,float w,string s,bool active=false)
    {
        var rect=new Rect2(x,y,w,66);
        DrawRect(rect,active?Green:Dark);DrawRect(rect.Grow(-2),active?Gold:new Color("746748"),false,2);
        Label(new(x,y+42),s,24,active?Gold:Ivory,w);
    }
    public override void _Draw()
    {
        if(local!=null)return;
        DrawRect(new Rect2(Vector2.Zero,Size),Ink);
        DrawTextureRect(chart,new Rect2(At(Vector2.Zero),Paper*ScaleMap),false,new Color("c2b9ae"));
        if(world.Minutes%1440 is <360 or >=1200)DrawRect(new Rect2(Vector2.Zero,Size),new Color("11264742"));
        if(world.Path.Count>0)
        {
            var line=world.Path.Prepend(world.Pos).Select(At).ToArray();
            DrawPolyline(line,Ink,6,true);DrawPolyline(line,Gold,3,true);
            DrawArc(line[^1],16,0,Tau,36,Ivory,3,true);
        }
        for(int i=0;i<Region.Sites.Length;i++)
        {
            var s=Region.Sites[i];var p=At(s.P);
            if(p.X<0||p.X>Size.X||p.Y<0||p.Y>Bar)continue;
            DrawCircle(p,10,Ink);DrawCircle(p,6,(world.Visits&(1<<i))!=0?Gold:Ivory);
            if(i==selected)DrawArc(p,22,0,Tau,48,Green,4,true);
            if(HasName(i))
            {
                var tag=Tag(i);
                DrawRect(tag,Dark);Label(tag.Position+new Vector2(0,23),s.Name,20,i==1?Gold:Ivory,tag.Size.X);
            }
        }
        if(world.HasCamp)
        {
            var c=At(world.CampAt)+new Vector2(18,-23);
            DrawColoredPolygon([c+new Vector2(-17,11),c+new Vector2(0,-14),c+new Vector2(17,11)],Ink);
            DrawPolyline([c+new Vector2(-14,10),c+new Vector2(0,-10),c+new Vector2(14,10)],Gold,3);
        }
        var hero=At(world.Pos);
        DrawCircle(hero,17,Ink);DrawCircle(hero,13,Gold);
        DrawColoredPolygon([hero+new Vector2(0,-10),hero+new Vector2(8,7),hero+new Vector2(0,4),hero+new Vector2(-8,7)],Ink);
        DrawRect(new Rect2(28,16,337,75),Dark);
        Label(new(46,47),"ДОЛИНА ИРМЫ",23,Gold);
        Label(new(46,76),world.Clock+"    •    "+world.Coins+" мед.",20,Ivory);
        if(world.Mail>=0)
        {
            DrawRect(new Rect2(Size.X-394,16,364,55),Dark);
            Label(new(Size.X-394,52),"Письмо • "+Region.Sites[world.Mail].Name,21,Gold,364);
        }
        if(selected>=0)
        {
            var s=Region.Sites[selected];float top=Bar-135;
            DrawRect(new Rect2(0,top,Size.X,135),Dark);
            Label(new(48,top+49),s.Name,30,Gold);
            Label(new(48,top+96),s.Info,22,Ivory);
            Button(Size.X-390,top+34,250,world.Here==selected?"Войти":"Отправиться",true);
            Button(Size.X-125,top+34,85,"×");
        }
        DrawRect(new Rect2(0,Bar,Size.X,104),Ink);
        DrawLine(new(0,Bar),new(Size.X,Bar),Gold,2);
        string status=world.Destination>=0?"В пути • "+Region.Sites[world.Destination].Name:world.Path.Count>0?"В пути":world.Here>=0?Region.Sites[world.Here].Name:"Долина Ирмы";
        Label(new(42,Bar+43),status,25,Gold);
        Label(new(42,Bar+78),world.Here>=0&&world.Path.Count==0?"Коснись названия, чтобы войти":"Выбери место на карте",20,Ivory);
        float yb=Bar+19,b=Size.X;
        Button(b-955,yb,213,!world.HasCamp?"Разбить лагерь":world.AtCamp?"В лагерь":"К лагерю",world.AtCamp);
        Button(b-730,yb,135,"Пауза",world.Speed==0);Button(b-585,yb,94,"×1",world.Speed==1);
        Button(b-480,yb,94,"×3",world.Speed==3);Button(b-375,yb,183,"К герою");
        Button(b-180,yb,144,zoom>=2?"Обзор":"+ Карта");
    }
}
