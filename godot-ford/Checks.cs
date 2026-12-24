using Godot;
public partial class Ford
{
    public void TestScene()
    {
        void Check(bool ok,string name)
        {
            if(!ok)throw new System.Exception(name+" at "+pos);
            GD.Print("OK ",name);
        }
        void Go(Vector3 dest)
        {
            Travel(dest);
            for(int i=0;i<800&&route.Count>0;i++)
            {
                var old=pos;Simulate(1f/60);
                if(old.DistanceTo(pos)>.12f)throw new System.Exception("step jump "+old+" => "+pos);
            }
            Check(pos.DistanceTo(dest)<.6f,"route to "+dest);
        }
        try
        {
            Check(!Open(P(-5.7f,0,0),P(-6,0,0)),"river blocks walking");
            Check(!Open(P(6,0,-3.95f),P(6,0,-4.05f)),"cliff edge");
            Check(Open(P(-5.6f,0,3),P(-5.9f,0,3)),"bridge");
            var p=panel.Pad+new Vector2(70,0);
            _Input(new InputEventScreenTouch{Position=p,Index=0,Pressed=true});
            var origin=pos;
            for(int i=0;i<20;i++)Simulate(1f/60);
            _Input(new InputEventScreenTouch{Position=p,Index=0,Pressed=false});
            Check(pos.DistanceTo(origin)>.5f&&finger==-1,"stick press and release");
            var point=P(-2.31f,0,1.32f);
            Check(GroundPoint(eye.UnprojectPosition(point)).DistanceTo(point)<.15f,"isometric tap");
            Go(point);Use();Check(opened,"oil collected");
            Go(P(-1.32f,0,1.32f));Use();Check(!flame.Visible,"fire off");Use();
            Go(P(-12,0,3));Go(P(4,0,.33f));Go(P(4,High,-5));
            Go(P(5.28f,High,-5.61f));Use();Check(lit,"signal");
            Night();Check(night,"dusk");Go(P(0,0,2.4f));
            GD.Print("GODOT_FORD_PASS");GetTree().Quit();
        }
        catch(System.Exception ex){GD.PushError(ex.ToString());GetTree().Quit(1);}
    }
}
