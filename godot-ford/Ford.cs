using System.Linq;
using Godot;
using System.Collections.Generic;
using static Godot.Mathf;

public partial class Ford: Node3D
{
    Walker hero,guard;
    Camera3D eye;
    DirectionalLight3D sun;
    Godot.Environment sky;
    FordPanel panel;
    public CanvasLayer Hud;
    bool opened,lit,night;
    float lidAge,time,toastTime;
    string note="";
    Vector3 pos=new(0,0,2.4f),velocity;
    readonly Queue<Vector3> route=new();
    Vector3 destination;
    int finger=-1;
    Vector2 stick;
    const float Speed=3.85f;
    public override void _Ready()
    {
        Engine.MaxFps=60;
        sky=new Godot.Environment{BackgroundMode=Godot.Environment.BGMode.Color,BackgroundColor=new("526872"),
            AmbientLightSource=Godot.Environment.AmbientSource.Color,AmbientLightColor=new("e0edff"),AmbientLightEnergy=.54f};
        AddChild(new WorldEnvironment{Environment=sky});
        sun=new DirectionalLight3D{RotationDegrees=P(-48,-35,0),LightEnergy=1.14f,LightColor=new("ffe0b6"),
            ShadowEnabled=true,DirectionalShadowMaxDistance=46,DirectionalShadowMode=DirectionalLight3D.ShadowMode.Parallel2Splits};
        AddChild(sun);
        eye=new Camera3D{Projection=Camera3D.ProjectionType.Orthogonal,Size=10.4f,Current=true};
        AddChild(eye);
        if(Inside){eye.Size=10.6f;Interior();}
        else if(Site<0){eye.Size=12.8f;Encampment();}
        else if(Site==0)
        {
            Forest();Camp();
            if(State!=null)
            {
                opened=State.Oil;lit=State.Beacon;flame.Visible=State.Fire;
                beaconFlame.Visible=lit;lidAge=1;
            }
        }
        else{eye.Size=13.8f;Village();}
        if(Site>0&&!Inside)Doors();
        Bake();
        SetMood();
        if(State!=null&&State.Minutes%1440 is <360 or >=1200)Night();
        hero=Person(false);guard=Person(true);
        PrepareWorkers();
        Hud=new CanvasLayer();
        if(GetViewport() is SubViewport) GetViewport().GetParent().AddChild(Hud);else AddChild(Hud);
        panel=new FordPanel{Site=Site,RegionState=State,Area=this};Hud.AddChild(panel);
        panel.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
        Simulate(0);
        if(OS.GetCmdlineUserArgs().Contains("--test"))CallDeferred(nameof(TestScene));
    }
    Vector3 Grid(Vector2I k)=>P(k.X*.33f,Height(k.X*.33f,k.Y*.33f),k.Y*.33f);
    static Vector2I Key(Vector3 v)=>new(RoundToInt(v.X/.33f),RoundToInt(v.Z/.33f));
    static readonly Vector2I[] Directions=[new(1,0),new(-1,0),new(0,1),new(0,-1),new(1,1),new(-1,1),new(1,-1),new(-1,-1)];
    void Travel(Vector3 goal)
    {
        route.Clear();
        var start=Key(pos);var best=start;
        float score=pos.DistanceTo(goal);
        var prev=new Dictionary<Vector2I,Vector2I>{{start,start}};
        var q=new Queue<Vector2I>();q.Enqueue(start);
        while(q.TryDequeue(out var a))
        {
            var p=a==start?pos:Grid(a);
            float d=p.DistanceTo(goal);
            if(d<score){score=d;best=a;if(d<.24f)break;}
            foreach(var off in Directions)
            {
                var b=a+off;
                if(prev.ContainsKey(b))continue;
                var t=Grid(b);
                if(!Open(p,t)||!Open(p,p.Lerp(t,.5f)))continue;
                if(off.X!=0&&off.Y!=0&&(!Open(p,P(t.X,0,p.Z))||!Open(p,P(p.X,0,t.Z))))continue;
                prev[b]=a;q.Enqueue(b);
            }
        }
        destination=Grid(best);
        var path=new Stack<Vector3>();
        for(var t=best;t!=start;t=prev[t])path.Push(Grid(t));
        foreach(var p in path)route.Enqueue(p);
    }
    Vector3 GroundPoint(Vector2 screen)
    {
        var a=eye.ProjectRayOrigin(screen);var dir=eye.ProjectRayNormal(screen);
        for(float t=0;t<60;t+=.06f)
        {
            var p=a+t*dir;
            if(p.Y<=Height(p.X,p.Z))return p;
        }
        return pos;
    }
    public override void _Input(InputEvent e)
    {
        if(e is InputEventScreenTouch t)
        {
            if(!t.Pressed||t.Canceled){if(finger==t.Index){finger=-1;stick=default;}return;}
            var p=t.Position;var s=panel.Size;
            if(BuildMenu>=0){SelectBuild(p);return;}
            if(State!=null&&p.Y<105&&p.X>s.X-493&&p.X<=s.X-245)
            {
                double now=State.Minutes%1440;
                State.Minutes+=now<360?360-now:now<1200?1200-now:1800-now;
                Night();Changed?.Invoke();return;
            }
            if(p.Y<105&&p.X>s.X-245){if(Return!=null)Return();else Night();return;}
            if(p.Y>s.Y-150&&p.X>s.X-370&&ActionName()!=""){Use();Changed?.Invoke();return;}
            if(p.DistanceTo(panel.Pad)<154){finger=t.Index;Steer(p);return;}
            Travel(GroundPoint(p*PixelRatio));
        }
        if(e is InputEventScreenDrag d&&finger==d.Index&&BuildMenu<0)Steer(d.Position);
    }
    void Steer(Vector2 p){route.Clear();stick=((p-panel.Pad)/87).LimitLength();}
    public override void _Notification(int what)
    {
        if(what==NotificationApplicationFocusOut){finger=-1;stick=default;route?.Clear();}
    }
    void Night()
    {
        night=!night;
        sun.LightEnergy=night?.22f:1.14f;sun.LightColor=new(night?"739acc":"ffe0b6");
        SetMood();
    }
    string ActionName()
    {
        if(Spot()!=null)return Spot().Label();
        if(Inside||Site<0)return "";
        if(Site!=0)return NearClerk()?MailAction():"";
        if(pos.DistanceTo(Chest)<1.86f)return opened?"Осмотреть сундук":"Открыть сундук";
        if(pos.DistanceTo(Beacon)<2)return lit?"Осмотреть огонь":"Зажечь маяк";
        if(pos.DistanceTo(Fire)<2)return flame.Visible?"Потушить костёр":"Разжечь костёр";
        if(NearClerk())return State==null?"Дозорный":MailAction();
        return "";
    }
    void Use()
    {
        route.Clear();velocity=Vector3.Zero;toastTime=3;
        hero.Player.Play("Interact",.12);
        var use=Spot();if(use!=null){use.Do();return;}
        if(Inside||Site<0)return;
        if(Site!=0){if(NearClerk())note=State.Courier(Site);return;}
        if(pos.DistanceTo(Chest)<1.86f)
        {
            if(!opened){opened=true;lidAge=0;note="В сундуке нашлась фляга масла";}
            else note="Сундук пуст";
        }
        else if(pos.DistanceTo(Beacon)<2)
        {
            if(lit)note="Сигнал виден за рекой";
            else if(!opened)note="Нужно масло из сундука у палатки";
            else {beaconFlame.Visible=lit=true;note="Маяк зажжён. Переправа под охраной";}
        }
        else if(pos.DistanceTo(Fire)<2){flame.Visible=!flame.Visible;note=flame.Visible?"Костёр разгорелся":"Угли погасли";}
        else if(NearClerk())note=State==null?"Дозорный • охраняет мост":State.Courier(Site);
        else note="Подойди ближе";
    }
    public override void _PhysicsProcess(double delta)=>Simulate((float)delta);
    void Simulate(float dt)
    {
        time+=dt;toastTime-=dt;
        if(State!=null&&night!=(State.Minutes%1440 is <360 or >=1200))Night();
        Vector3 old=pos;
        if(route.TryPeek(out var target))
        {
            pos=pos.MoveToward(target,Speed*dt);
            if(pos.DistanceTo(target)<.001f)route.Dequeue();
            velocity=Vector3.Zero;
        }
        else
        {
            var v=stick.Length()<.12f?Vector2.Zero:stick;
            var dir=P(v.X+v.Y,0,v.Y-v.X)*.707107f;
            velocity=velocity.MoveToward(dir*Speed,dt*26);
            Vector3 x=pos+P(velocity.X*dt,0,0);if(Open(pos,x))pos=x;
            Vector3 z=pos+P(0,0,velocity.Z*dt);if(Open(pos,z))pos=z;
        }
        pos.Y=Height(pos.X,pos.Z);
        if(pos!=old||dt==0)ClearSight();
        hero.Root.Position=pos;hero.Pose((pos-old)/Max(.001f,dt),dt,time);
        if(!Inside&&Site>=0){
        var watch=Site!=0?Clerk+P(.7f*(1-Cos(time*.42f)),0,.12f*Sin(time*.84f)):P(-3+2.7f*Cos(time*.58f),0,4.7f+.54f*Sin(time*.58f));
        guard.Pose((watch-guard.Root.Position)/Max(.001f,dt),dt,time);guard.Root.Position=watch;
        if(Site!=0){guard.Root.Rotation=P(0,Atan2(pos.X-watch.X,pos.Z-watch.Z),0);VillageStep(dt);}
        }
        WorkerStep(dt);FadeObstacles();
        foreach(var (light,power) in candles)
            light.LightEnergy=power*(1+.064f*Sin(time*10+light.Position.X)+.044f*Sin(time*17));
        var focus=pos+P(0,.65f,0);
        eye.Position=focus+P(13,16,13);eye.LookAt(focus);
        if(Site==0&&!Inside){Animate(dt);foreach(var m in motes)m.Visible=flame.Visible;}
        panel.UpdateView(stick,night,ActionName(),opened,lit,toastTime>0?note:"",route.Count>0?eye.UnprojectPosition(destination)/PixelRatio:new Vector2(-60,-60));
    }
}
