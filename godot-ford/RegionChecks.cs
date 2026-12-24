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
