using Godot;
using System;
using static Godot.Mathf;

internal sealed class Clash
{
    internal enum Order { Charge, March, Hold, Follow }
    internal sealed class Man
    {
        public Vector2 P,Slot,Goal;
        public Man Target,Victim;
        public bool Red,Moving;
        public float Pace,Angle,Stride,Cooldown,Swing,Hit,Death,Parry;
        public int Hp=100;
        public bool Alive=>Hp>0;
    }
    public readonly Man[] Men;
    public readonly int Count;
    public readonly Vector2 Half;
    public readonly Man Hero;
    public int Blue,Red;
    public bool Over=>Blue==0||Red==0;
    public float Time,Guard,GuardDelay;
    public Order Orders;
    public Vector2 Flag;
    public int GroupCount=>Blue-(Hero?.Alive==true?1:0);
    readonly Random dice;
    bool walking;
    Vector2 destination;
    Man focus;
    float rethink;
    public Clash(int count,bool personal,int seed){
        Count=Red=Blue=count;
        Half=count==1?new(6,5):count==10?new(11,9):new(23,18);
        Men=new Man[2*count];
        dice=new(seed);
        int ranks=count==1?1:count==10?2:5;
        for(int i=0;i<Men.Length;i++){
            int side=i<count?1:-1,k=i%count;
            int row=(k/ranks+count/ranks/2)%(count/ranks);
            Vector2 offset=new(((ranks-1)*.5f-k%ranks)*1.24f*side,(row-(count/ranks-1)*.5f)*1.25f);
            Men[i]=new(){P=offset-new Vector2(side*Half.X*.59f,0),Slot=offset,Red=side<0,
                Pace=2.37f+dice.NextSingle()*.36f,Angle=side>0?0:Pi,Stride=dice.NextSingle()*8,Cooldown=dice.NextSingle()*.45f};
        }
        if(personal)Hero=Men[0];
    }
    Vector2 Limit(Vector2 p)=>p.Clamp(-Half,Half);
    public void Command(Order o,Vector2 point=default){
        if(GroupCount==0)return;
        Orders=o;
        Vector2 margin=Count==100?new(2.5f,11.9f):Count==10?new(.63f,2.51f):Vector2.Zero;
        Flag=point.Clamp(-Half+margin,Half-margin);
        foreach(var m in Men){
            if(m==Hero||m.Red)continue;
            if(o==Order.Hold)m.Goal=m.P;
            if(o==Order.March)m.Goal=(Flag+m.Slot).Clamp(-Half,Half);
        }
    }
    public void Move(Vector2 point,Man enemy=null){
        if(Hero?.Alive!=true)return;
        destination=Limit(point);walking=true;focus=enemy;
    }
    public Vector2? Destination=>walking?(focus?.P??destination):null;
    public void Block(){
        if(Hero?.Alive==true&&GuardDelay<=0&&Hero.Swing<=0){
            Guard=.85f;GuardDelay=1.6f;
        }
    }
    public Man Nearest(Man m){
        Man target=null;float best=float.MaxValue;
        int start=m.Red?0:Count;
        for(int i=start;i<start+Count;i++){
            var t=Men[i];if(!t.Alive)continue;
            float d=m.P.DistanceSquaredTo(t.P);
            if(d<best){best=d;target=t;}
        }
        return target;
    }
    public void Attack(){
        if(Hero?.Alive!=true||Guard>0||Over)return;
        Man t=focus?.Alive==true?focus:Nearest(Hero);
        if(t==null)return;
        if(t.P.DistanceTo(Hero.P)>1.65f){Move(t.P,t);return;}
        if(Hero.Cooldown>0||Hero.Swing>0)return;
        walking=false;focus=null;StartSwing(Hero,t);
    }
    static void StartSwing(Man m,Man t){
        if(m.Cooldown>0||m.Swing>0)return;
        m.Angle=(t.P-m.P).Angle();m.Swing=.57f;m.Victim=t;
    }
    void Strike(Man m){
        var t=m.Victim;
        if(!t.Alive||m.P.DistanceSquaredTo(t.P)>3.25f)return;
        bool blocked=t==Hero?Guard>0:dice.Next(6)==0;
        if(blocked){t.Parry=.25f;return;}
        t.Hit=.23f;t.Hp-=dice.Next(17,32);
        if(!t.Alive){
            if(t.Red)Red--;else Blue--;
            t.Hp=0;
            if(t==Hero){walking=false;if(Orders==Order.Follow)Command(Order.Charge);}
        }
    }
    public void Tick(float dt){
        if(Over)return;
        Time+=dt;Guard=Max(0,Guard-dt);GuardDelay=Max(0,GuardDelay-dt);
        rethink-=dt;bool scan=rethink<=0;if(scan)rethink=.16f;
        foreach(var m in Men){
            m.Moving=false;
            m.Hit-=dt;m.Parry-=dt;m.Cooldown-=dt;
            if(!m.Alive){m.Death+=dt;continue;}
            if(m.Swing>0){
                float old=m.Swing;m.Swing-=dt;
                if(old>.235f&&m.Swing<=.235f)Strike(m);
                if(m.Swing<=0)m.Cooldown=.38f+dice.NextSingle()*.64f;
                continue;
            }
            if(scan||m.Target?.Alive!=true)m.Target=Nearest(m);
            if(m.Target==null)continue;
            var t=m.Target;
            float d=m.P.DistanceTo(t.P);
            Vector2 goal=t.P;
            bool manual=m==Hero;
            if(manual){
                if(focus!=null&&!focus.Alive){focus=null;walking=false;}
                if(!walking){m.Angle=(t.P-m.P).Angle();continue;}
                goal=focus?.P??destination;
                if(focus!=null&&goal.DistanceTo(m.P)<1.49f){Attack();continue;}
                if(goal.DistanceTo(m.P)<.06f){walking=false;continue;}
            }else if(d<=1.49f){
                m.Angle=(t.P-m.P).Angle();StartSwing(m,t);continue;
            }else if(!m.Red&&m!=Hero&&Orders!=Order.Charge){
                goal=Orders==Order.Follow?Limit(Hero.P+m.Slot-new Vector2(Count==100?4:2,0)):m.Goal;
                if(goal.DistanceTo(m.P)<.09f)continue;
            }
            Vector2 delta=goal-m.P;
            float speed=manual?3.7f:m.Pace;
            m.P=Limit(m.P+delta.LimitLength(dt*speed));
            m.Angle=delta.Angle();m.Moving=true;m.Stride=(m.Stride+dt*11)%8;
        }
        for(int i=0;i<Men.Length;i++){
            Man a=Men[i];if(!a.Alive)continue;
            for(int j=i+1;j<Men.Length;j++){
                Man b=Men[j];if(!b.Alive)continue;
                Vector2 v=a.P-b.P;
                float sq=v.LengthSquared();
                if(sq>=.86f)continue;
                Vector2 push=sq<.00001f?new Vector2(0,.15f):v*(.46f/Sqrt(sq)-.5f);
                a.P=Limit(a.P+push);b.P=Limit(b.P-push);
            }
        }
    }
}
