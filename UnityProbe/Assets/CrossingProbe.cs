using UnityEngine;

// A tap moves the pawn on the actual 3D surface, including the raised walkway.
public sealed class CrossingProbe : MonoBehaviour
{
    Camera eye;
    Transform pawn;
    Vector3 goal;
    static GameObject Block(Vector3 pos, Vector3 size, Color color)
    {
        var obj = GameObject.CreatePrimitive(PrimitiveType.Cube);
        obj.transform.position = pos;
        obj.transform.localScale = size;
        obj.GetComponent<Renderer>().material.color = color;
        return obj;
    }
    void Start()
    {
        Application.targetFrameRate = 60;
        eye = new GameObject("View").AddComponent<Camera>();
        eye.orthographic = true;
        eye.orthographicSize = 6;
        eye.transform.position = new Vector3(10,12,-10);
        eye.transform.LookAt(Vector3.zero);
        eye.clearFlags = CameraClearFlags.SolidColor;
        eye.backgroundColor = new Color(.09f,.14f,.18f);
        var sun = new GameObject("Sun").AddComponent<Light>();
        sun.type = LightType.Directional;
        sun.transform.rotation = Quaternion.Euler(55,-30,0);
        sun.shadows = LightShadows.Soft;
        RenderSettings.ambientLight = Color.gray;
        Block(new Vector3(0,-.55f,0),new Vector3(14,1,9),new Color(.21f,.4f,.31f));
        for (int i=0;i<6;i++)
            Block(new Vector3(i-2,0,0),new Vector3(1,.24f*(i+1),3),new Color(.67f,.55f,.39f));
        pawn = GameObject.CreatePrimitive(PrimitiveType.Capsule).transform;
        pawn.GetComponent<Collider>().enabled = false;
        pawn.GetComponent<Renderer>().material.color = new Color(.96f,.45f,.13f);
        pawn.position = goal = new Vector3(-4,.95f,0);
    }
    void Update()
    {
        if (Input.GetMouseButtonDown(0) && Physics.Raycast(eye.ScreenPointToRay(Input.mousePosition),out var hit))
            goal = hit.point;
        var pos = pawn.position;
        pos.y = goal.y;
        pos = Vector3.MoveTowards(pos,goal,4*Time.deltaTime);
        if (Physics.Raycast(new Vector3(pos.x,6,pos.z),Vector3.down,out var floor))
            pawn.position = floor.point + Vector3.up;
    }
    void OnGUI()
    {
        GUI.skin.label.fontSize = Mathf.Max(18,Screen.height/32);
        GUI.Label(new Rect(30,18,Screen.width-60,80),"EIRDAN  /  Unity 6    •    Tap to move");
    }
}
