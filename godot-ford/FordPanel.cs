using Godot;
public partial class FordPanel: Control
{
    public int Site;
    public Region RegionState;
    public Vector2 Pad=>new(167,Size.Y-155);
    static readonly Color Ink=new("131c21eb"),Ivory=new("fff0cb"),Gold=new("e8bb6f"),Teal=new("266060ed");
    Vector2 stick,marker;
    bool night,opened,lit;
    string action="",note="";
    public void UpdateView(Vector2 v,bool dark,string act,bool oil,bool beacon,string toast,Vector2 dest)
    {
        if(v==stick&&dark==night&&act==action&&oil==opened&&lit==beacon&&toast==note&&marker==dest)return;
        stick=v;night=dark;action=act;opened=oil;lit=beacon;note=toast;marker=dest;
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
        Plate(34,24,413,97,Ink);
        Words(56,62,Region.Sites[Site].Name.ToUpperInvariant(),24,Gold);
        Words(56,96,Site!=0?"Почта у красного знамени":lit?"Маяк зажжён":opened?"Зажги маяк на высоте":"Найди масло у палатки",23,Ivory);
        Plate(w-225,24,190,69,Ink);Words(w-225,68,RegionState!=null?"На карту":night?"Рассвет":"Сумерки",24,Ivory,190);
        if(RegionState!=null)
        {
            Plate(w-485,24,237,69,Ink);
            Words(w-485,68,night?"Ждать рассвета":"Ждать сумерек",23,Gold,237);
        }
        if(marker.X>0)DrawArc(marker,17,0,Mathf.Tau,32,Gold,3,true);
        DrawCircle(Pad,108,new Color("111c226e"));
        DrawArc(Pad,104,0,Mathf.Tau,64,new Color("eeddb985"),3,true);
        DrawCircle(Pad+stick*76,43,new Color("efd6a8b0"));
        if(action.Length>0){Plate(w-354,h-127,312,91,Teal);Words(w-354,h-72,action,25,Ivory,312);}
        if(note.Length>0){Plate(w/2-307,h-110,614,68,Ink);Words(w/2-307,h-67,note,23,Ivory,614);}
    }
}
