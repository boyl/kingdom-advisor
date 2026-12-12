using System;
using System.Collections.Generic;
using System.Linq;

namespace KingdomAdvisor
{
    // 仅缓存相对地图几何；原点、鼠标/手柄焦点和玩家位置不进入静态标签缓存。
    public struct MapProjectionKey : IEquatable<MapProjectionKey>
    {
        public Snapshot Snapshot;
        public int Player,FontSize,Revision;
        public float Left,Right,IslandLeft,Width;
        public bool English,FullMap,Trees,Enemies,Nearby;
        public string Hidden,Temporary;
        public bool Equals(MapProjectionKey other)=>ReferenceEquals(Snapshot,other.Snapshot)
            &&Player==other.Player&&FontSize==other.FontSize&&Revision==other.Revision
            &&Left==other.Left&&Right==other.Right&&IslandLeft==other.IslandLeft&&Width==other.Width
            &&English==other.English&&FullMap==other.FullMap&&Trees==other.Trees&&Enemies==other.Enemies&&Nearby==other.Nearby
            &&Hidden==other.Hidden&&Temporary==other.Temporary;
    }
    // 每个玩家的 HUD/面板各持有一份；只保存最新结果，不按历史岛屿或每种配置累积。
    public sealed class MapProjectionCache<T> where T:class
    {
        private MapProjectionKey key;
        private T value;
        private System.Tuple<float,float>[] explored=Array.Empty<System.Tuple<float,float>>();
        public long Hits,Builds;
        public bool TryGet(MapProjectionKey current,IReadOnlyList<System.Tuple<float,float>> ranges,out T result)
        {
            result=null;
            if(value==null||!key.Equals(current))return false;
            if(!current.FullMap){
                if(explored.Length!=ranges.Count)return false;
                for(int i=0;i<explored.Length;i++)if(explored[i].Item1!=ranges[i].Item1||explored[i].Item2!=ranges[i].Item2)return false;
            }
            Hits++;result=value;return true;
        }
        public void Store(MapProjectionKey current,IReadOnlyList<System.Tuple<float,float>> ranges,T result)
        {key=current;value=result;explored=current.FullMap?Array.Empty<System.Tuple<float,float>>():ranges.ToArray();Builds++;}
        public void Clear(){key=default;value=null;explored=Array.Empty<System.Tuple<float,float>>();}
    }
    public readonly struct MapLabelMetrics
    {
        public readonly string Text;
        public readonly float Width, Height;
        public MapLabelMetrics(string text, float width, float height)
        {
            Text = text;
            Width = width;
            Height = height;
        }
    }

    public sealed class PreparedMapLayout
    {
        public MapPoint[] Points;
        public MapPoint[][] Groups;
        public MapLabelMetrics[] Labels;
        public List<MapLabelPlacement> Placements;
        public bool[] Placed;
        private List<MapLabelRequest> requests;
        private float arrangedLeft=float.NaN;
        public static float NearbyLeft(float center,float low,float high)=>Math.Clamp(center-130,low,high-260);
        // 在快照与当前帧间只有可见集合不变时，才可复用地名分组、文字测量和优先级。
        public static bool SameWindow(List<MapPoint> points,float sampled,float left)
        {
            if(sampled==left)return true;
            if(Math.Abs(sampled-left)>=260)return false;
            foreach(var p in points)
                if((p.X>=sampled&&p.X<=sampled+260)!=(p.X>=left&&p.X<=left+260))return false;
            return true;
        }
        public void Position(float left,float length,float width)
        {
            if(arrangedLeft==left)return;
            arrangedLeft=left;
            for(int i=0;i<requests.Count;i++)requests[i].Anchor=(Points[i].X-left)/length*width;
            Placements=MapLabelLayout.Arrange(requests,width,4);
            Array.Clear(Placed,0,Placed.Length);
            foreach(var item in Placements)Placed[item.Index]=true;
        }
        public static bool Explored(Snapshot s,float x)=>s.ExploredRanges.Any(r=>x>=r.Item1&&x<=r.Item2);
        public static PreparedMapLayout Build(Snapshot s,MapProjectionKey key,Func<MapPoint,bool> visible,Func<string,MapLabelMetrics> measure)
        {
            float length=Math.Max(1,key.Right-key.Left);
            var points=s.Points.Where(p=>visible(p)&&p.X>=key.Left&&p.X<=key.Right&&(key.FullMap||Explored(s,p.X)))
                .GroupBy(p=>(p.Name,Math.Round(p.X))).Select(g=>g.First()).OrderBy(p=>p.X);
            var groups=points.GroupBy(p=>(p.Name,MapGrouping.Cell(p.X,key.IslandLeft,length*24/key.Width))).Select(g=>g.ToArray()).ToArray();
            var layout=new PreparedMapLayout{Groups=groups,Points=new MapPoint[groups.Length],Labels=new MapLabelMetrics[groups.Length],Placed=new bool[groups.Length]};
            var requests=new List<MapLabelRequest>(groups.Length);
            for(int i=0;i<groups.Length;i++){
                var point=groups[i][0];layout.Points[i]=point;
                string label=MapText.Label(point,key.Player,groups[i].Length,groups[i].Sum(p=>Math.Max(0,p.CampPeople)));
                var metrics = measure(label);
                layout.Labels[i] = metrics;
                requests.Add(new MapLabelRequest{Index=i,Width=metrics.Width+4,Priority=MapGrouping.Priority(point)});
            }
            layout.requests=requests;
            layout.Position(key.Left,length,key.Width);
            return layout;
        }
    }
}

