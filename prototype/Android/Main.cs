using Android.App;
using Android.Content;
using Android.Content.PM;
using Android.OS;
using Android.Provider;
using Android.Runtime;
using Microsoft.Xna.Framework;
using Microsoft.Xna.Framework.Graphics;
using Microsoft.Xna.Framework.Input.Touch;
using G=Android.Graphics;
using Path=System.IO.Path;

namespace Eirdan;

[Activity(MainLauncher=true, Exported=true, AlwaysRetainTaskState=true,
    Theme="@android:style/Theme.Material.NoActionBar.Fullscreen",
    LaunchMode=LaunchMode.SingleInstance, ScreenOrientation=ScreenOrientation.SensorLandscape,
    ConfigurationChanges=ConfigChanges.Orientation|ConfigChanges.KeyboardHidden|ConfigChanges.ScreenSize)]
public class MainActivity:AndroidGameActivity
{
    Client game;
    protected override void OnCreate(Bundle state)
    {
        base.OnCreate(state);
        Journal.FileName=Path.Combine(FilesDir.AbsolutePath,"eirdan.log");
        AndroidEnvironment.UnhandledExceptionRaiser+=OnFailure;
        game=new Client(this);
        SetContentView(game.Services.GetService<Android.Views.View>());
        game.Run();
    }
    static void OnFailure(object sender,RaiseThrowableEventArgs e)=>Journal.Write("CRITICAL "+e.Exception);
    protected override void OnDestroy()
    {
        AndroidEnvironment.UnhandledExceptionRaiser-=OnFailure;
        base.OnDestroy();
    }
}

static class Journal
{
    public static string FileName;
    public static string Fault="";
    public static void Write(string line)
    {
        try
        {
            if(new FileInfo(FileName) is {Exists:true,Length:>1000000})
                File.Move(FileName,FileName+".old",true);
            File.AppendAllText(FileName,$"{DateTime.Now:yyyy-MM-dd HH:mm:ss} {line}\n");
        }
        catch(Exception ex){Fault=ex.Message;}
    }
    public static string Read()=>Fault+"\n"+string.Concat(new[]{FileName+".old",FileName}
        .Where(File.Exists).Select(File.ReadAllText));
    public static void Clear(){File.Delete(FileName);File.Delete(FileName+".old");Fault="";}
    public static string Export(ContentResolver resolver)
    {
        var name=$"Eirdan-{DateTime.Now:yyyyMMdd-HHmmss}.txt";
        using var values=new ContentValues();
        values.Put("_display_name",name);
        values.Put("mime_type","text/plain");
        var uri=resolver.Insert(MediaStore.Downloads.ExternalContentUri,values)
            ?? throw new IOException("Нет доступа к Загрузкам");
        using var writer=new StreamWriter(resolver.OpenOutputStream(uri));
        writer.Write(Read());
        return "Загрузки / "+name;
    }
}

public partial class Client:Game
{
    const int W=1440,H=720;
    readonly MainActivity host;
    readonly GraphicsDeviceManager graphics;
    readonly ISharedPreferences prefs;
    readonly int[] roster=[0,1,2,3,4,0,1,2,3,4];
    readonly Vector2 village=new(320,400),camp=new(1000,244);
    Vector2 pos,goal;
    int speed=1,seed=42,rocks=9,page,filter;
    bool cleared,auto,worldFight,paused,dirty=true;
    string screen="map",back="map",notice="",summary="";
    string[] lines=[];
    Battle fight;
    Task<string> job;
    volatile int done;
    int total;
    double delay;
    SpriteBatch batch;
    Texture2D texture;
    Rectangle viewport;
    readonly G.Bitmap bitmap=G.Bitmap.CreateBitmap(W,H,G.Bitmap.Config.Argb8888);
    readonly int[] pixels=new int[W*H];
    readonly G.Paint ink=new(G.PaintFlags.AntiAlias);
    G.Canvas canvas;
    readonly List<(Rectangle box,Action action)> buttons=[];

    public Client(MainActivity activity)
    {
        host=activity;
        graphics=new(this){IsFullScreen=true,SupportedOrientations=DisplayOrientation.LandscapeLeft|DisplayOrientation.LandscapeRight};
        TargetElapsedTime=TimeSpan.FromSeconds(1d/30);
        canvas=new(bitmap);
        prefs=host.GetSharedPreferences("world1",FileCreationMode.Private);
        pos=goal=new(prefs.GetFloat("x",320),prefs.GetFloat("y",400));
        cleared=prefs.GetBoolean("clear",false);
        seed=prefs.GetInt("seed",42);
        OpenAtlas();
    }
    protected override void LoadContent()
    {
        batch=new(GraphicsDevice);
        texture=new(GraphicsDevice,W,H);
        dirty=true;
    }
    void Save(){SaveRoad();prefs.Edit().PutFloat("x",pos.X).PutFloat("y",pos.Y)
        .PutBoolean("clear",cleared).PutInt("seed",seed).Apply();}
    protected override void OnDeactivated(object sender,EventArgs args){Save();base.OnDeactivated(sender,args);}
    protected override void OnActivated(object sender,EventArgs args){dirty=true;base.OnActivated(sender,args);}
    void Go(string next){notice="";screen=next;dirty=true;TargetElapsedTime=TimeSpan.FromSeconds(1d/(next=="arena"?60:30));}
    void Logs()
    {
        back=screen;page=0;filter=0;
        lines=Journal.Read().Split('\n',StringSplitOptions.RemoveEmptyEntries).Reverse().ToArray();
        Go("logs");
    }
    void Start(bool watch,bool world=false)
    {
        encounter=null;worldFight=world;
        fight=new(seed,world?[0,1,2,3,4,0,1,2,3,4]:roster,world?9:rocks,Journal.Write);
        auto=watch;paused=false;delay=.45;
        Go("battle");
    }
    void Sim(int count)
    {
        int n=seed,r=rocks;
        int[] team=(int[])roster.Clone();
        total=count;done=0;
        Journal.Write($"INFO серия {count} seed={n} камни={r} состав={string.Join(',',team)}");
        job=Task.Run(()=>Simulation.Run(n,team,r,count,i=>done=i));
    }
    void Tap(int x,int y)
    {
        dirty=true;
        notice="";
        foreach(var b in buttons)
            if(b.box.Contains(x,y)){b.action();return;}
        if(screen=="atlas"){RoadTap(x,y);return;}
        if(screen=="town"){AtlasTap(x,y);return;}
        if(screen=="map" && x is >45 and <1150 && y is >100 and <635)
        {
            Vector2 v=new(x,y);
            goal=Vector2.Distance(v,camp)<88?camp:Vector2.Distance(v,village)<88?village:v;
        }
        if(screen=="battle" && fight.Result<0 && !paused && !auto && fight.Actor.Team==0)
        {
            float Dist(int p){var c=Battle.Center(p);return Vector2.Distance(new(x,y),new(c.X,c.Y));}
            int cell=Enumerable.Range(0,Battle.Count).MinBy(Dist);
            if(Dist(cell)<46 && !fight.Act(cell)) notice="Недоступно. Проверь дистанцию и ОД";
        }
    }
    protected override void Update(GameTime time)
    {
        try
        {
            double dt=time.ElapsedGameTime.TotalSeconds;
            if(screen=="arena"){ArenaInput((float)dt);}
            else if(screen=="atlas"){RoadInput();if(screen=="atlas")RoadUpdate(dt);}
            else foreach(var t in TouchPanel.GetState())
                if(t.State==TouchLocationState.Pressed && viewport.Width>0)
                {
                    Tap((int)((t.Position.X-viewport.X)*W/viewport.Width),(int)((t.Position.Y-viewport.Y)*H/viewport.Height));
                    break;
                }
            if(job!=null)
            {
                dirty=true;
                if(job.IsCompleted)
                {
                    var finished=job;job=null;
                    summary=finished.GetAwaiter().GetResult();
                    Journal.Write("INFO "+summary);
                }
            }
            if(screen=="map" && pos!=goal && speed>0)
            {
                float d=160*speed*(float)dt;
                pos=Vector2.Distance(pos,goal)<=d?goal:pos+Vector2.Normalize(goal-pos)*d;
                if(pos==goal)Save();
                dirty=true;
            }
            if(screen=="battle" && fight.Result<0 && !paused && (auto || fight.Actor.Team==1) && (delay-=dt)<=0)
            {
                fight.Step();delay=auto?.22:.42;dirty=true;
            }
            if(screen=="battle" && fight.Result>=0)
            {
                if(encounter!=null)FinishEncounter();
                if(worldFight && fight.Result==0){cleared=true;Save();}
                Journal.Write($"INFO итог {fight.Result} {fight.Stats(0)} {fight.Stats(1)}");
                Go("result");
            }
        }
        catch(Exception ex){Journal.Write("ERROR "+ex);Go("test");notice=ex.Message;}
        base.Update(time);
    }
    protected override void Draw(GameTime time)
    {
        MonitorFrame();
        var v=GraphicsDevice.Viewport;
        float scale=Math.Min(v.Width/(float)W,v.Height/(float)H);
        viewport=new((v.Width-(int)(W*scale))/2,(v.Height-(int)(H*scale))/2,(int)(W*scale),(int)(H*scale));
        if(screen=="arena"){DrawArena(scale);base.Draw(time);return;}
        if(dirty)
        {
            dirty=false;
            buttons.Clear();
            canvas.DrawColor(C(Bg));
            try{Render();}
            catch(Exception e){Journal.Write("ERROR "+e);buttons.Clear();Btn(40,40,400,"Ошибка • журнал",Logs);}
            bitmap.GetPixels(pixels,0,W,0,0,W,H);
            for(int i=0;i<pixels.Length;i++)
            {
                int p=pixels[i];
                pixels[i]=(p&unchecked((int)0xff00ff00))|((p&255)<<16)|((p>>16)&255);
            }
            texture.SetData(pixels);
        }
        GraphicsDevice.Clear(Color.Black);
        batch.Begin();batch.Draw(texture,viewport,Color.White);batch.End();
        base.Draw(time);
    }
}
