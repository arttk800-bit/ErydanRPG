using Godot;
using System.Collections.Generic;
using static Godot.Mathf;

public partial class Valley
{
    SubViewport stage;
    TextureRect surface;
    void OpenArea(int n,int room=-1,Vector3? spawn=null)
    {
        touch=-1;
        var pixels=new Vector2I(RoundToInt(Size.X/Size.Y*288),288);
        stage=new SubViewport{Size=pixels,OwnWorld3D=true,RenderTargetUpdateMode=SubViewport.UpdateMode.Always,
            Msaa3D=Viewport.Msaa.Disabled};
        AddChild(stage);
        surface=new TextureRect{Texture=stage.GetTexture(),TextureFilter=TextureFilterEnum.Nearest,
            ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize,MouseFilter=MouseFilterEnum.Ignore,
            Material=new ShaderMaterial{Shader=GD.Load<Shader>("res://Dusk.gdshader")}};
        AddChild(surface);surface.SetAnchorsAndOffsetsPreset(LayoutPreset.FullRect);
        local=new Ford{Site=n,Room=room,State=world,Return=Back,Changed=Save,Transition=Swap,
            Plot=n<0&&room>=0?Mathf.Clamp(Mathf.RoundToInt(outside.X/6.5f)+1,0,2):-1,PixelRatio=(Vector2)pixels/Size};
        if(spawn.HasValue)local.Spawn(spawn.Value);
        stage.AddChild(local);QueueRedraw();
    }
    void CloseArea()
    {
        RemoveChild(local.Hud);local.Hud.QueueFree();
        local=null;
        RemoveChild(surface);surface.QueueFree();
        RemoveChild(stage);stage.QueueFree();
    }
    Vector3 outside;
    void Swap(int room,Vector3 spawn)
    {
        int n=local.Site;
        if(!local.Inside&&room>=0)outside=local.HeroPosition;
        Save();CloseArea();OpenArea(n,room,spawn);
    }
    void Back()
    {
        if(local==null)return;
        if(local.BuildMenu>=0){local.CancelBuild();return;}
        if(local.Inside)Swap(-1,outside);else Leave();
    }
}
public partial class Ford
{
    public int Room=-1;
    public bool Inside=>Room>=0;
    public Vector2 PixelRatio=Vector2.One;
    public System.Action<int,Vector3> Transition;
    public Vector3 HeroPosition=>pos;
    public void Spawn(Vector3 p)=>pos=p;
    void SetMood()
    {
        sun.LightEnergy=Inside?.22f:night?.24f:.91f;
        sun.LightColor=new(night?"7994bb":"ffd1a2");
        sky.AmbientLightColor=new(Inside?"aca2a7":night?"98acc8":"b9c5cb");
        sky.AmbientLightEnergy=Inside?.43f:night?.39f:.53f;
        sky.FogEnabled=!Inside;
        sky.FogLightColor=new(night?"131f32":"596060");
        sky.FogDensity=night?.014f:.009f;
        sky.FogSunScatter=0;
    }
    readonly Dictionary<Node3D,List<(MeshInstance3D mesh,int index,Material original)>> faded=new();
    void Veil(Node3D b,bool hidden)
    {
        if(!hidden)
        {
            if(faded.Remove(b,out var list))foreach(var (mesh,index,original) in list)
            {
                if(index<0)mesh.MaterialOverride=original;
                else mesh.SetSurfaceOverrideMaterial(index,original);
            }
            return;
        }
        if(faded.ContainsKey(b))return;
        var parts=faded[b]=new();
        void FadeMesh(MeshInstance3D m)
        {
            for(int i=0;i<m.Mesh.GetSurfaceCount();i++)
            {
                if(m.GetActiveMaterial(i) is not BaseMaterial3D src)continue;
                var ghost=(BaseMaterial3D)src.Duplicate();
                ghost.Transparency=BaseMaterial3D.TransparencyEnum.Alpha;
                ghost.AlbedoColor=new Color(src.AlbedoColor,.27f);
                if(m.MaterialOverride!=null)
                {
                    parts.Add((m,-1,m.MaterialOverride));m.MaterialOverride=ghost;break;
                }
                parts.Add((m,i,m.GetSurfaceOverrideMaterial(i)));
                m.SetSurfaceOverrideMaterial(i,ghost);
            }
        }
        if(b is MeshInstance3D part)FadeMesh(part);
        foreach(var child in b.FindChildren("*","MeshInstance3D",true,false))FadeMesh((MeshInstance3D)child);
    }
    readonly List<(Node3D,float)> blockers=new();
    void FadeObstacles()
    {
        foreach(var (obj,r) in blockers)
        {
            var d=obj.Position-pos;
            Veil(obj,d.X+d.Z>0&&Abs(d.X-d.Z)<r*1.95f&&d.X+d.Z<r*3+2);
        }
    }
}
