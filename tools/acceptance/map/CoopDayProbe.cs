using System;
using System.IO;
using UnityEngine;

namespace KingdomAdvisor
{
    // 仅在 -CheckCoopAndDay 的独立地图试验中使用。模拟对象只交给 Draw，绝不写回游戏。
    internal static class CoopDayProbe
    {
        private static double start=-1,nextVisit,nextMap;
        private static bool simulating;
        private static int layoutCase;
        private static string FileAt(string name)=>Path.Combine(MapTrial.Folder,name+".csv");

        internal static Snapshot Display(Snapshot real)
        {
            simulating=false;
            if(!Application.isFocused||!real.Playing||real.Online||real.Players.Count!=1||
               !real.Players[0].Local||real.Points.Count==0)return real;
            double now=Time.realtimeSinceStartupAsDouble;
            if(start<0)
            {
                start=now;
                File.WriteAllText(FileAt("wallet"),"frame,scene,player,coins,x,y,width,height,screenW,screenH\n");
            }
            if(now-start>=6)return real;
            layoutCase=(int)((now-start)/2);
            var copy=new Snapshot{Playing=true,Island=real.Island,Day=real.Day,CampaignKey=real.CampaignKey,
                Season=real.Season,Clock=real.Clock,Left=real.Left,Right=real.Right};
            var p1=new PlayerInfo{Id=0,Local=true,Coins=1234,RoadFraction=.52f};
            var p2=new PlayerInfo{Id=1,Local=true,Coins=5678,RoadFraction=.52f};
            // 共享全屏、P1 保持右半屏而 P2 摄像机缺失、原生左右分屏。
            if(layoutCase==1){p1.ViewX=.5f;p1.ViewW=.5f;}
            if(layoutCase==2){p1.ViewW=p2.ViewW=.5f;p2.ViewX=.5f;}
            PlayerInfo.SeparateLocalViews(p1,p2);
            copy.Players.Add(p1);copy.Players.Add(p2);
            simulating=true;
            return copy;
        }

        internal static void Label(int player,Vector2 origin,Rect area,string text)
        {
            if(!simulating||(text!="1234"&&text!="5678"))return;
            File.AppendAllText(FileAt("wallet"),FormattableString.Invariant(
                $"{Time.frameCount},{layoutCase},{player},{text},{origin.x+area.x},{origin.y+area.y},{area.width},{area.height},{Screen.width},{Screen.height}\n"));
        }

        internal static void Visit(Snapshot s)
        {
            if(!Application.isFocused||!s.Playing||s.Online||s.Players.Count!=1||s.ExploredRanges.Count!=1)return;
            double t=Time.realtimeSinceStartupAsDouble;
            if(t<nextVisit)return;
            if(nextVisit==0)File.WriteAllText(FileAt("visit"),"frame,island,day,x,min,max,full\n");
            nextVisit=t+.5;
            var range=s.ExploredRanges[0];
            File.AppendAllText(FileAt("visit"),FormattableString.Invariant(
                $"{Time.frameCount},{s.Island},{s.Day},{s.Players[0].X},{range.Item1},{range.Item2},{Plugin.Instance.Settings.FullMap.Value}\n"));
        }

        internal static void Map(Snapshot s,PreparedMapLayout layout)
        {
            if(simulating||!Application.isFocused||s.ExploredRanges.Count!=1)return;
            var t=Time.realtimeSinceStartupAsDouble;
            if(t<nextMap)return;
            if(nextMap==0)File.WriteAllText(FileAt("visible"),"frame,day,x,min,max,count,outside,far\n");
            nextMap=t+.5;
            var r=s.ExploredRanges[0];float x=s.Players[0].X;
            int outside=0,far=0;
            foreach(var point in layout.Points){
                if(point.X<r.Item1||point.X>r.Item2)outside++;
                if(Math.Abs(point.X-x)>15)far++;
            }
            File.AppendAllText(FileAt("visible"),FormattableString.Invariant(
                $"{Time.frameCount},{s.Day},{x},{r.Item1},{r.Item2},{layout.Points.Length},{outside},{far}\n"));
        }
    }
}
