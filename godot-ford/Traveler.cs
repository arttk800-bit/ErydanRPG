using Godot;
using static Godot.Mathf;

public partial class Ford
{
    sealed class Walker
    {
        public Node3D Root;
        public AnimationPlayer Player;
        public void Pose(Vector3 v,float dt,float clock)
        {
            float speed=v.Length();
            if(speed>.05f)Root.Rotation=new(0,LerpAngle(Root.Rotation.Y,Atan2(v.X,v.Z),1-Exp(-dt*17)),0);
            else if(Player.CurrentAnimation=="Interact"&&Player.IsPlaying())return;
            string action=speed<.08f?"Idle":speed<2.55f?"Walking_A":"Running_A";
            if(Player.CurrentAnimation!=action)Player.Play(action,.16);
        }
    }
    Node3D Model(string name,Vector3 position,float scale)
    {
        var node=GD.Load<PackedScene>($"res://Kit/{name}.glb").Instantiate<Node3D>();
        AddChild(node);node.Position=position;node.Scale=Vector3.One*scale;
        return node;
    }
    Walker Person(bool watch)
    {
        var model=Model(watch?"Knight":"Rogue_Hooded",default,.81f);
        var skeleton=(Skeleton3D)model.FindChildren("*","Skeleton3D",true,false)[0];
        int head=skeleton.FindBone("head");
        if(head>=0)skeleton.SetBonePoseScale(head,Vector3.One*.65f);
        model.Scale=new Vector3(.75f,.98f,.75f);
        var anim=(AnimationPlayer)model.FindChildren("*","AnimationPlayer",true,false)[0];
        foreach(string name in new[]{"Idle","Walking_A","Running_A"})anim.GetAnimation(name).LoopMode=Animation.LoopModeEnum.Linear;
        anim.Play("Idle");
        return new Walker{Root=model,Player=anim};
    }
}
