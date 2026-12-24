using Godot;
public partial class FordPanel: Control
{
    public Ford Area;
    public int Site;
    string resources="";
    public Region RegionState;
    public Vector2 Pad=>new(167,Size.Y-155);
    static readonly Color Ink=new("131c21eb"),Ivory=new("fff0cb"),Gold=new("e8bb6f"),Teal=new("266060ed");
    Vector2 stick,marker;
    bool night,opened,lit;
    string action="",note="";
    public void UpdateView(Vector2 v,bool dark,string act,bool oil,bool beacon,string toast,Vector2 dest)
    {
        var state=RegionState;
        string stats=state==null?"":$"Дерево {state.Wood}   Камень {state.Stone}   Медь {state.Coins}"+(Site<0&&!Area.Inside?$"   •   У огня {state.Stock+state.Ore}":"");
        if(stats==resources&&v==stick&&dark==night&&act==action&&oil==opened&&lit==beacon&&toast==note&&marker==dest)return;
        resources=stats;stick=v;night=dark;action=act;opened=oil;lit=beacon;note=toast;marker=dest;
        QueueRedraw();
    }
    void Plate(float x,float y,float w,float h,Color c)
    {
        var box=new Rect2(x,y,w,h);
        DrawRect(box,c);DrawRect(box.Grow(-3),new Color(Gold,.68f),false,1.7f);
    }
    void Words(float x,float y,string value,int size,Color color,float width=-1)
    {
        DrawString(ThemeDB.FallbackFont,new Vector2(x,y),value,width>0?HorizontalAlignment.Center:HorizontalAlignment.Left,width,size,color);
    }
    public override void _Draw()
    {
        float w=Size.X,h=Size.Y;
        Plate(34,24,Site<0?504:413,97,Ink);
        Words(56,62,Area.Title.ToUpperInvariant(),24,Gold);
        Words(56,96,Site!=0?Area.Hint:lit?"Маяк зажжён":opened?"Зажги маяк на высоте":"Найди масло у палатки",20,Ivory);
        Plate(w-225,24,190,69,Ink);Words(w-225,68,Area.Inside?"Наружу":RegionState!=null?"На карту":night?"Рассвет":"Сумерки",24,Ivory,190);
        if(RegionState!=null)
        {
            Plate(34,124,Site<0?504:413,47,Ink);
            Words(49,155,resources,19,Gold);
            Plate(w-485,24,237,69,Ink);
            Words(w-485,68,night?"Ждать рассвета":"Ждать сумерек",23,Gold,237);
        }
        if(marker.X>0)DrawArc(marker,17,0,Mathf.Tau,32,Gold,3,true);
        DrawCircle(Pad,108,new Color("111c226e"));
        DrawArc(Pad,104,0,Mathf.Tau,64,new Color("eeddb985"),3,true);
        DrawCircle(Pad+stick*76,43,new Color("efd6a8b0"));
        if(action.Length>0){Plate(w-354,h-127,312,91,Teal);Words(w-354,h-72,action,22,Ivory,312);}
        if(note.Length>0){Plate(w/2-307,h-110,614,68,Ink);Words(w/2-307,h-67,note,23,Ivory,614);}
        if(Area.BuildMenu>=0)
        {
            DrawRect(new Rect2(Vector2.Zero,Size),new Color("080b0f99"));
            float x=w*.5f-395;
            Plate(x-15,94,820,510,Ink);
            Words(x+20,139,"Площадка "+(Area.BuildMenu+1)+"   /   Выбери постройку",26,Gold);
            Words(x+20,177,"Цена: 4 дерева и 2 камня    •    Улучшение: 6 и 4",21,Ivory);
            for(int i=1;i<=3;i++)
            {
                float y=200+102*(i-1);
                Plate(x,y,790,92,RegionState.Level(i)>0?Ink:Teal);
                Words(x+24,y+37,Ford.Projects[i]+(RegionState.Level(i)>0?"   •   уже есть":""),24,Gold);
                Words(x+24,y+69,Ford.Effects[i],20,Ivory);
            }
            Words(x,565,"Отмена",25,Gold,790);
        }
    }
}
