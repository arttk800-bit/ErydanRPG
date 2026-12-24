using Godot;
using System.Linq;
public partial class Valley
{
    public void CheckRegion()
    {
        void Check(bool ok,string s){if(!ok)throw new System.Exception(s);}
        try
        {
            Check(chart.GetWidth()==1774&&chart.GetHeight()==887,"map size");
            for(int i=0;i<Region.Sites.Length;i++)
            for(int j=0;j<Region.Sites.Length;j++)
            {
                if(i==j)continue;
                world.Pos=Region.Sites[i].P;world.Go(Region.Sites[j].P,j);
                Check(world.Path.Count>0,$"no route {i} to {j}");
                if((world.Pos.X<820&&Region.Sites[j].X>910)||(world.Pos.X>910&&Region.Sites[j].X<820))
                    Check(world.Path.Any(p=>p.DistanceTo(Region.Sites[0].P)<14),"missed bridge");
                world.Speed=3;
                for(int n=0;n<1000&&world.Speed!=0;n++)world.Advance(.1f);
                Check(world.Speed==0&&world.Here==j,"arrival");
            }
            GD.Print("156 journeys OK");
            world.Pos=Region.Sites[0].P;world.Minutes=480;
            Tap(At(world.Pos));Check(selected==0,"select");Tap(new Vector2(Size.X-200,Bar-70));
            Check(local!=null,"enter");
            local.CheckLocal();Leave();
            for(int i=1;i<Region.Sites.Length;i++)
            {
                world.Pos=Region.Sites[i].P;Enter(i);local.CheckLocal();Leave();
                Check(world.Mail>=0||world.Coins>0,"letter");
                GD.Print("OK ",Region.Sites[i].Name);
            }
            Check(world.Coins==24,"mail payment");
            world.Go(Region.Sites[1].P,1);world.Advance(.5f);
            const string backup="user://test-route.cfg";
            world.Save(backup);world.Save(backup);
            var copy=new Region();copy.Load(backup);
            Check(copy.Speed==0&&copy.Pos.DistanceTo(world.Pos)<.005f&&copy.Coins==world.Coins&&copy.Path.Count==world.Path.Count&&copy.Beacon&&copy.Oil&&copy.Mail==world.Mail,"restore");
            Check(copy.Minutes>480,"time");
            VerifyLife();
            GD.Print("VALLEY_PASS");GetTree().Quit();
        }
        catch(System.Exception e){GD.PushError(e.ToString());GetTree().Quit(1);}
    }
}
public partial class Ford
{
    public void CheckLocal()
    {
        if(!hero.Player.HasAnimation("Running_A")||!guard.Player.HasAnimation("Idle")||!panel.IsVisibleInTree())throw new System.Exception("models or HUD");
        if(Site==0)
        {
            pos=Chest+Vector3.Right;Use();pos=Beacon+Vector3.Right;Use();
            if(!lit)throw new System.Exception("beacon");
            return;
        }
        Travel(Clerk+Vector3.Back);
        for(int i=0;i<300&&route.Count>0;i++)Simulate(.016f);
        if(!NearClerk()||ActionName()=="")throw new System.Exception("clerk");
        Use();
    }
}

public partial class Valley
{
    void VerifyLife()
    {
        void Assert(bool ok,string s){if(!ok)throw new System.Exception(s);}
        var campButton=new Vector2(Size.X-865,Bar+35);
        world.Minutes=520;Tap(campButton);
        Assert(local.Site<0&&stage.Size.Y==288&&local.ValidViewport(Size),"camp view");
        local.RunFor(14);
        Assert(world.Stock>0&&world.Ore>0,"workers");
        local.ActAt(new(0,0,2.6f),"Забрать");
        Assert(world.Wood>8&&world.Stone>4&&world.Stock==0,"collected");
        local.ActAt(new(-6,0,3.8f),"Рубить");
        local.ActAt(new(6,0,3.8f),"Добыть");
        for(int i=0;i<3;i++)
        {
            float x=(i-1)*6.5f;
            local.ActAt(new(x,0,-1.45f),"Строить");
            if(i==2){world.Wood+=16;world.Stone+=12;}
            local.SelectBuild(new Vector2(Size.X/2,233+i*102));
            Assert(world.Plots[i]==i+1,"plot "+i);
        }
        local.ActAt(new(2.07f,0,-1.53f),"Улучшить");
        Assert(world.Level(2)==2,"mill level");
        local.ActAt(new(0,0,-1.35f),"Войти");
        Assert(local.Inside&&local.Room==1&&local.Plot==1,"mill interior");
        int paid=world.Coins;local.ActAt(new(-2.51f,0,.33f),"Ковать");
        Assert(world.Coins==paid+8,"work pay");
        local.ActAt(new(4.62f,0,.33f),"Спать");
        local.ActAt(new(0,0,3.6f),"Выйти");
        Assert(!local.Inside&&local.Site<0,"exit");
        Leave();world.Pos=Region.Sites[1].P;Enter(1);local.TestVeil();
        local.RunFor(14);
        Assert(world.Deliveries[1]>0,"stock delivery");
        int stone=world.Stone;
        local.ActAt(new(5.28f,0,2.31f),"2 камня");
        Assert(world.Stone==stone+2,"materials sold");
        local.ActAt(new(0,0,-1.34f),"Войти");
        Assert(local.Inside,"hall");
        local.ActAt(new(4.96f,0,1.32f),"Ремонт");
        Assert(world.Improvements[1]==1,"improvements");Back();Leave();
        world.Save("user://test-haven.cfg");
        var copy=new Region();copy.Load("user://test-haven.cfg");
        Assert(copy.HasCamp&&copy.Improvements[1]==1&&copy.Level(2)==2&&copy.Coins==paid+6,"save camp");
        GD.Print("HAVEN_PASS");
    }
}
public partial class Ford
{
    public bool ValidViewport(Vector2 expected) { GD.Print("HUD ",panel.Size," expected ",expected," view ",panel.GetViewport().GetVisibleRect());return panel.Size.DistanceTo(expected)<2;}
    public void RunFor(float seconds){for(int i=0;i<seconds*30;i++)Simulate(1f/30);}
    public void ActAt(Vector3 goal,string label)
    {
        Travel(goal);
        for(int i=0;i<1500&&route.Count>0;i++)Simulate(1f/60);
        if(!ActionName().StartsWith(label))throw new System.Exception(label+" got "+ActionName()+" at "+pos);
        _Input(new InputEventScreenTouch{Position=panel.Size-new Vector2(189,81),Index=0,Pressed=true});
    }
    public void TestVeil()
    {
        var b=buildings[0].model;
        pos=b.Position+Vector3.Forward*4.05f;VillageStep(.01f);
        if(!b.Visible||!faded.ContainsKey(b)||faded[b].Count==0||Open(pos,b.Position))throw new System.Exception("occlusion");
        pos=new(0,0,2.4f);VillageStep(.01f);
        if(faded.ContainsKey(b))throw new System.Exception("restore material");
    }
}
