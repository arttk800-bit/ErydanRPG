using Godot;
using System.Collections.Generic;
using static Godot.Mathf;

public partial class Ford
{
    sealed class Job
    {
        public Walker Actor;
        public Node3D Load;
        public Vector3 From,To;
        public bool Carrying;
        public float Pause;
        public int Product;
    }
    readonly List<Job> jobs=new();
    readonly List<Node3D> marketCrates=new();
    void Worker(Walker w,Vector3 from,Vector3 to,int product)
    {
        var load=Group(w.Root,P(0,.95f,.48f));
        for(int i=0;i<3;i++)
            Part(load,product==1?"cyl":"box",P(0,i*.148f,0),product==1?P(.18f,1.13f,.18f):P(.62f,.15f,.46f),product==1?"946240":"bd935d",product==1?P(0,0,Pi/2):default);
        w.Root.Position=from;load.Visible=false;
        jobs.Add(new Job{Actor=w,From=from,To=to,Load=load,Product=product,Pause=1.1f});
    }
    void PrepareWorkers()
    {
        if(Inside)
        {
            Worker(guard,P(-4.65f,0,-1.78f),P(.44f,0,-1.78f),0);
            Worker(Person(false),P(-2.51f,0,2.75f),P(-2.51f,0,-.92f),0);
        }
        else if(Site<0)
        {
            Worker(guard,P(-6,0,1.08f),P(-2,0,1.08f),1);
            Worker(Person(false),P(6,0,1.08f),P(2,0,1.08f),2);
        }
        else if(Site>0)
        {
            Worker(Person(false),P(-5.4f,0,2.38f),P(5.2f,0,2.38f),0);
            Worker(Person(true),P(5.39f,0,4.25f),P(-3.52f,0,4.25f),0);
            bool stone=Site is 1 or 3 or 5 or 7 or 11;
            stations.Add(new(P(5.31f,0,3.36f),1.85f,()=>State.Deliveries[Site]==0?"Ждать поставку":stone?"2 камня • 2 мед.":"3 дерева • 2 мед.",()=>{
                if(State.Deliveries[Site]==0){note=night?"Рабочие вернутся на рассвете":"Рабочие ещё в пути";return;}
                if(State.Coins<2){note="Нужно 2 медяка. Заработай в здании у стола.";return;}
                State.Deliveries[Site]--;State.Coins-=2;
                if(stone)State.Stone+=2;else State.Wood+=3;
                note=stone?"Куплено 2 камня":"Куплено 3 бревна";
            }));
            for(int j=0;j<4;j++)marketCrates.Add(Part(this,"box",P(5.31f+(j%2-.5f)*.58f,.96f+j/2*.38f,3.36f),P(.55f,.36f,.51f),stone?"817c78":"a17143"));
            for(int i=0;i<2;i++)
            {
                float x=i==0?-5.45f:5.31f;
                Box(P(x,.39f,3.36f),P(1.41f,.76f,.77f),"684832");
                trunks.Add((new(x,3.36f),.79f));
            }
        }
    }
    void WorkerStep(float dt)
    {
        foreach(var job in jobs)
        {
            var w=job.Actor;var p=w.Root.Position;
            var target=job.Carrying||night?job.To:job.From;
            if(night)
            {
                job.Carrying=false;job.Load.Visible=false;
                if(p.DistanceTo(target)<.05f){w.Pose(default,dt,time);continue;}
            }
            if(job.Pause>0)
            {
                job.Pause-=dt;w.Pose(default,dt,time);continue;
            }
            var next=p.MoveToward(target,dt*1.52f);
            w.Pose((next-p)/Max(dt,.001f),dt,time);w.Root.Position=next;
            if(next.DistanceTo(target)>.02f||night)continue;
            w.Player.Play("Interact",.12);
            if(job.Carrying&&Site>0&&!Inside&&job==jobs[0])
                State.Deliveries[Site]=Min(4,State.Deliveries[Site]+1+State.Improvements[Site]);
            if(job.Carrying&&Site<0&&!Inside)
            {
                int amount=job.Product==1?1+State.Level(2):1;
                if(job.Product==1)State.Stock=Min(24,State.Stock+amount);else State.Ore=Min(16,State.Ore+1);
            }
            job.Carrying=!job.Carrying;job.Load.Visible=job.Carrying;
            job.Pause=job.Carrying?2.8f:1.55f;
        }
        for(int i=0;i<marketCrates.Count;i++)marketCrates[i].Visible=i<State.Deliveries[Site];
    }
}
