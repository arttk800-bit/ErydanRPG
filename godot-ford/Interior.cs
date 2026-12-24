using Godot;
using static Godot.Mathf;

public partial class Ford
{
    public int Plot=-1;
    int Rank=>Site<0?(Plot>=0&&State.Plots[Plot]>3?2:1):1+State.Improvements[Site];
    void Table(float x,float z,float w)
    {
        Solid(P(x,.76f,z),P(w,.12f,1.03f),"815238");
        foreach(float dx in new[]{-.4f,.4f})foreach(float dz in new[]{-.37f,.37f})
            Box(P(x+w*dx,.37f,z+dz),P(.105f,.76f,.105f),"402820");
        for(int i=0;i<4;i++)Part(null,"cyl",P(x+R(-w*.4f,w*.4f),.92f,z+R(-.26f,.26f)),P(.16f,.2f,.16f),i%2==0?"bf955e":"52443d");
    }
    void Interior()
    {
        // The camera faces the two far walls. A partition separates the bedchamber.
        Box(P(0,-.42f,0),P(60,.5f,60),"161419");
        for(int i=0;i<25;i++)
        {
            float z=-4.8f+.4f*i;
            Box(P(0,-.065f,z),P(14,.14f,.39f),i%3==0?"624636":i%3==1?"6c503e":"73543b");
            for(int j=0;j<3;j++)Box(P(-5+j*4+i%3,.012f,z),P(.023f,.009f,.4f),"332423");
        }
        for(int i=0;i<6;i++)for(int j=0;j<18;j++)
        {
            var c=(j+i)%3==0?"655b52":"57524c";
            Box(P(-6.7f+j*.79f,i*.53f+.26f,-4.95f),P(.77f,.51f,.35f),c);
            if(j<13)Box(P(-6.99f,i*.53f+.26f,-4.66f+j*.79f),P(.37f,.51f,.77f),c);
        }
        for(int i=0;i<5;i++)
        {
            float x=-6.72f+i*3.35f;
            Box(P(x,1.7f,-4.68f),P(.25f,3.4f,.3f),"36241f");
            if(i%2==1)
            {
                Box(P(x+1.4f,1.86f,-4.7f),P(1.46f,1.87f,.1f),"273444");
                for(int k=-1;k<=1;k++)Box(P(x+1.4f+k*.45f,1.86f,-4.58f),P(.073f,1.91f,.1f),"15161b");
                Box(P(x+1.4f,1.81f,-4.53f),P(1.5f,.08f,.1f),"15161b");
            }
        }
        Box(P(0,3.15f,-4.75f),P(14,.27f,.47f),"3b2721");
        foreach(float z in new[]{-3.1f,3.35f})
        {
            var wall=Group(this,P(2.4f,0,z));blockers.Add((wall,1.65f));
            for(int i=0;i<11;i++)Part(wall,"box",P(0,1.17f,-1.47f+i*.29f),P(.15f,2.4f,.28f),i%2==0?"513a2c":"684534");
            furniture.Add((wall.Position,P(.2f,2.4f,3.2f)));
        }
        foreach(float x in new[]{-4f,4f})Box(P(x,.21f,4.92f),P(5.9f,.42f,.27f),"42332a");
        Box(P(6.88f,.21f,0),P(.23f,.42f,10),"42332a");
        Box(P(0,.025f,4.39f),P(2,.056f,.94f),"b7925b");
        StationAt(P(0,0,4.43f),"Выйти",()=>Return?.Invoke(),1.42f);
        Box(P(-1.3f,.025f,0),P(3.54f,.03f,5.25f),Room==3?"24404a":"722e2c");
        foreach(float x in new[]{-2.94f,.34f})Box(P(x,.047f,0),P(.045f,.017f,5.12f),"bd9859");
        Solid(P(4.86f,.29f,-2.61f),P(2.05f,.58f,3.42f),"402721");
        Box(P(4.86f,.65f,-2.61f),P(1.92f,.27f,3.25f),"98846a");
        Box(P(4.86f,.82f,-2.14f),P(1.94f,.18f,2.1f),Rank>1?"793631":"3d5650");
        Box(P(4.86f,.85f,-3.63f),P(1.48f,.19f,.72f),"d3c4a4");
        Light(P(4,2,-3.8f),3,5);
        StationAt(P(4.88f,0,-.7f),"Спать до утра",()=>{
            double now=State.Minutes%1440;State.Minutes+=now<360?360-now:1800-now;
            note="Наступило утро";
        },1.8f);
        Solid(P(-3.55f,1.06f,-4.32f),P(2.65f,2.12f,1),"393434");
        Box(P(-3.55f,.81f,-3.78f),P(1.85f,1.59f,.16f),"171515");
        Box(P(-3.55f,2.08f,-4.13f),P(3.09f,.2f,1.34f),"695349");
        Hearth(P(-3.55f,0,-3.43f));Light(P(-5.96f,1.94f,2.1f),3.7f,6);
        Table(-4.75f,.15f,2.94f);
        if(Room==0)
        {
            Table(-4.33f,3.28f,2.31f);
            for(int i=0;i<3;i++)Part(null,"cyl",P(-6.3f,.55f,-3.31f+i*.81f),P(.75f,1.1f,.75f),"6b452f");
        }
        if(Room==1)
        {
            Box(P(-4.7f,1.05f,.17f),P(.6f,.51f,.55f),"383834");
            Box(P(-4.7f,1.35f,.17f),P(1.42f,.23f,.59f),"555456");
            for(int i=0;i<4;i++)Box(P(-6.64f,1.1f,i*.48f-.65f),P(.14f,1.88f,.15f),"aab4af");
        }
        if(Room==3)
            for(int i=0;i<4;i++)Box(P(-4.88f+i*.21f,.865f,.15f),P(.75f,.02f,.55f),"d7bb88",P(0,i*.16f,0));
        if(Room==2)
            for(int i=0;i<5;i++)Box(P(-4.7f,.91f+i*.13f,.19f),P(1.3f,.12f,.58f),i%2==0?"645948":"aa9a73");
        if(Rank>1)
        {
            Table(.15f,-3.43f,2.3f);Light(P(.3f,1.36f,-3.4f));
            for(int j=0;j<3;j++)Box(P(.47f,1.14f+j*.225f,-4.58f),P(1.09f,.16f,.15f),"bc904a");
        }
        string job=Room switch{0=>"Сварить похлёбку",1=>"Ковать скобы",2=>"Шить",_=>"Сверить опись"};
        StationAt(P(-3.12f,0,.17f),job,()=>{
            int pay=Rank*4;if(Site<0&&Plot>=0&&State.Plots[Plot]%3==0)pay+=3;
            State.Coins+=pay;State.Minutes+=40;note=job+"  •  +"+pay+" мед.";
        },2.1f);
        Solid(P(5.52f,.48f,2.52f),P(1.8f,.96f,.9f),"724527");
        for(int i=0;i<2;i++)Box(P(4.99f+i, .52f,2.52f),P(.14f,1,.95f),"393735");
        if(Site>0&&Rank==1)
            StationAt(P(5.52f,0,2.52f),"Ремонт • 4 + 2",()=>{
                if(!Spend(4,2))return;
                State.Improvements[Site]=1;Restart();
            },2.12f);
        else StationAt(P(5.52f,0,2.52f),"Проверить запасы",()=>note=$"Древесина {State.Wood} • камень {State.Stone} • монеты {State.Coins}",2.12f);
    }
}
