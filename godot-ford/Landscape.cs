using Godot;
using System.Collections.Generic;
using static Godot.Mathf;

public partial class Ford
{
    System.Random rng = new(718);
    float R(float a,float b)=>a+(b-a)*rng.NextSingle();
    readonly Dictionary<string,Mesh> meshes=new();
    readonly Dictionary<string,StandardMaterial3D> colors=new();
    readonly Dictionary<string,List<(Transform3D,Color)>> scenery=new();
    readonly List<(Vector2,float)> trunks=new();
    static Vector3 P(float x,float y,float z)=>new(x,y,z);
    static Vector2 Flat(Vector3 p)=>new(p.X,p.Z);
    static Node3D Group(Node parent, Vector3 pos)
    {
        var g=new Node3D{Position=pos};parent.AddChild(g);return g;
    }
    Mesh Shape(string s)
    {
        if(meshes.TryGetValue(s,out var mesh))return mesh;
        mesh=s switch {
            "box"=>new BoxMesh(),
            "stone"=>new SphereMesh{RadialSegments=7,Rings=3,Radius=.5f,Height=1},
            _=>new CylinderMesh{RadialSegments=s=="cone"?7:10,Height=1,TopRadius=s switch{"cone"=>0,"skirt"=>.32f,_=>.5f},BottomRadius=.5f}
        };
        return meshes[s]=mesh;
    }
    MeshInstance3D Part(Node parent,string shape,Vector3 pos,Vector3 size,string color,Vector3 rot=default)
    {
        var t=new Transform3D(Basis.FromEuler(rot).ScaledLocal(size),pos);
        if(parent==null)
        {
            if(!scenery.ContainsKey(shape))scenery[shape]=new();
            scenery[shape].Add((t,new Color(color)));return null;
        }
        if(!colors.TryGetValue(color,out var mat))
        {
            mat=new StandardMaterial3D{AlbedoColor=new(color),Roughness=.9f};
            if(color.StartsWith("ff")){mat.EmissionEnabled=true;mat.Emission=new(color);mat.EmissionEnergyMultiplier=1.6f;}
            colors[color]=mat;
        }
        var obj=new MeshInstance3D{Mesh=Shape(shape),Transform=t,MaterialOverride=mat};
        parent.AddChild(obj);return obj;
    }
    void Box(Vector3 pos,Vector3 size,string c,Vector3 rot=default)=>Part(null,"box",pos,size,c,rot);
    readonly Dictionary<string,MultiMesh> groups=new();
    sealed class Crown(Vector3 p,float h)
    {
        public readonly Vector3 Base=p;
        public readonly float Height=h;
        public bool Hidden;
        public Node3D Ghost;
        public readonly List<(string,int,Transform3D)> Pieces=new();
    }
    readonly List<Crown> crowns=new();
    void ClearSight()
    {
        foreach(var c in crowns)
        {
            var d=c.Base-pos;
            float depth=(d.X+d.Z)*.7071f;
            bool hide=depth>.1f&&depth*.87f+pos.Y<c.Height&&Abs(d.X-d.Z)*.7071f<c.Height*.24f+.26f;
            if(c.Hidden==hide)continue;
            c.Hidden=hide;
            if(hide&&c.Ghost==null)
            {
                c.Ghost=Group(this,Vector3.Zero);
                foreach(var (key,index,t) in c.Pieces)
                {
                    var color=groups[key].GetInstanceColor(index);
                    var material=new StandardMaterial3D{Transparency=BaseMaterial3D.TransparencyEnum.Alpha,AlbedoColor=new Color(color,.25f)};
                    c.Ghost.AddChild(new MeshInstance3D{Mesh=Shape(key),Transform=t,MaterialOverride=material,CastShadow=GeometryInstance3D.ShadowCastingSetting.Off});
                }
            }
            if(c.Ghost!=null)c.Ghost.Visible=hide;
            foreach(var (shape,id,t) in c.Pieces)
                groups[shape].SetInstanceTransform(id,hide?new Transform3D(t.Basis,t.Origin+Vector3.Down*32):t);
        }
    }
    void Bake()
    {
        var mat=new StandardMaterial3D{VertexColorUseAsAlbedo=true,Roughness=1};
        foreach(var (s,items) in scenery)
        {
            var mm=new MultiMesh{TransformFormat=MultiMesh.TransformFormatEnum.Transform3D,UseColors=true,Mesh=Shape(s),InstanceCount=items.Count};
            for(int i=0;i<items.Count;i++){mm.SetInstanceTransform(i,items[i].Item1);mm.SetInstanceColor(i,items[i].Item2);}
            groups[s]=mm;
            AddChild(new MultiMeshInstance3D{Multimesh=mm,MaterialOverride=mat});
        }
        scenery.Clear();
    }
    const float High=2.4f;
    float Height(float x,float z)
    {
        if(Site!=0||Inside)return 0;
        if(x>=1&&x<=9&&z<=-4&&z>=-10)return High;
        if(x>=2.7f&&x<=5.3f&&z>-4&&z<0)return -z*.6f;
        return 0;
    }
    static bool River(float x)=>x< -6&&x> -10;
    bool Open(Vector3 p,Vector3 to)
    {
        float x=to.X,z=to.Z;
        if(Site<0||Inside)return BaseOpen(to);
        if(Site!=0)return VillageOpen(to);
        if(x< -14||x>10||z< -9.45f||z>8.5f)return false;
        if(x< -5.8f&&x> -10.2f&&Abs(z-3)>1.04f)return false;
        bool OnStairs(float a)=>a>=2.7f&&a<=5.3f;
        if(OnStairs(x)!=OnStairs(p.X)&&Min(z,p.Z)<0&&Max(z,p.Z)>-4)return false;
        if(Abs(Height(x,z)-Height(p.X,p.Z))>.21f)return false;
        if(x> -5.45f&&x< -2.54f&&z> -3.2f&&z<.42f)return false;
        foreach(var (v,r) in trunks)if(Flat(to).DistanceSquaredTo(v)<r*r)return false;
        return true;
    }
    void Tree(float x,float z,float h)
    {
        trunks.Add((new(x,z),.46f));
        Part(null,"cyl",P(x,h*.29f,z),P(.38f,h*.58f,.38f),"543e30");
        var crown=new Crown(P(x,0,z),h);
        crowns.Add(crown);
        crown.Pieces.Add(("cyl",scenery["cyl"].Count-1,scenery["cyl"][^1].Item1));
        int start=scenery.ContainsKey("cone")?scenery["cone"].Count:0;
        int other=scenery.ContainsKey("stone")?scenery["stone"].Count:0;
        if(R(0,1)<.7f)
        {
            string[] greens=["193e36","265447","346650","548161"];
            for(int i=0;i<4;i++)
            {
                float w=h*(.53f-i*.077f);
                Part(null,"cone",P(x,h*(.45f+i*.145f),z),P(w,h*.41f,w),greens[i],P(0,i,0));
            }
        }
        else for(int i=0;i<8;i++)
        {
            var k=R(.28f,.47f)*h;
            Part(null,"stone",P(x+R(-.88f,.88f),h*R(.55f,.85f),z+R(-.88f,.88f)),P(k,k*.95f,k),i%3==0?"d59939":i%3==1?"994124":"ba6221",P(.3f,i,.2f));
        }
        foreach(var (key,first) in new[]{("cone",start),("stone",other)})
            if(scenery.TryGetValue(key,out var items))
                for(int i=first;i<items.Count;i++)crown.Pieces.Add((key,i,items[i].Item1));
    }
    void Forest()
    {
        Box(P(9,-.6f,0),P(30,1.2f,48),"69764b");
        Box(P(-17,-.6f,0),P(14,1.2f,48),"647349");
        Box(P(-8,-.52f,0),P(4,.4f,48),"297580");
        for(int i=0;i<15;i++)
            Box(P(-10.31f+i*.33f,-.085f,3),P(.306f,.20f,R(2.48f,2.7f)),i%2==0?"9a653d":"805333",P(0,R(-.023f,.023f),0));
        foreach(float z in new[]{1.76f,4.24f})
        {
            Box(P(-8,.63f,z),P(5,.11f,.12f),"69422d");
            foreach(float x in new[]{-10.3f,-8,-5.7f})Box(P(x,.3f,z),P(.18f,1.23f,.18f),"5b3827");
        }
        for(int i=0;i<210;i++)
        {
            float x=R(-22,19),z=R(-19,16);
            if(River(x)||x> -15&&x<11&&z> -10.8f&&z<9.5f)continue;
            Tree(x,z,R(3,6.6f));
        }
        foreach(var v in new[]{new Vector2(-5,-5),new(-2,-6),new(0,-8),new(-12,0),new(-13,6),new(-5,7),new(8,3),new(6,7),new(-1,8),new(9,-2)})
            Tree(v.X,v.Y,R(3.2f,4.6f));
        for(int i=0;i<2900;i++)
        {
            float x=R(-17,13),z=R(-13,11);
            if(Height(x,z)>0)continue;
            if(River(x))
            {
                if(Abs(x+8)>1.65f&&Abs(z-3)>1.6f)
                    Part(null,"stone",P(x,-.25f,z),P(.6f,R(.3f,1.1f),.7f),"69706b");
                continue;
            }
            float path=Min(Abs(z-3+.45f*Sin(x)),x>1&&z<3?Abs(x-4):100);
            if(path<R(.65f,1.8f)||Flat(P(x,0,z)).DistanceTo(new(-1,0))<2.1f)
                Part(null,"cyl",P(x,R(-.006f,.009f),z),P(R(.38f,1.2f),.035f,R(.38f,1)),i%2==0?"937856":"9e8563");
            else if(i%4==0)Part(null,"stone",P(x,.02f,z),P(.31f,R(.09f,.25f),.22f),"807e67");
            else for(int j=0;j<3;j++)
                Part(null,"cone",P(x+.05f*j,.069f,z),P(.095f,R(.16f,.45f),.09f),i%5==1?"b9a556":"879640",P(R(-.45f,.45f),0,R(-.6f,.6f)));
        }
        for(int i=0;i<500;i++)
        {
            float x=R(-15,10),z=R(-10,9);
            if(!River(x))Box(P(x,Height(x,z)+.038f,z),P(.09f,.013f,.18f),i%2==0?"d18a33":"92512b",P(.02f,i,.03f));
        }
    }
}
