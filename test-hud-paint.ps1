#Requires -Version 7.0
$ErrorActionPreference='Stop'
$view=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'src/View.cs'))
function Read-ViewSection([string]$first,[string]$next) {
    $start=$view.IndexOf($first,[StringComparison]::Ordinal)
    if($start -lt 0){throw "找不到绘制入口 $first"}
    $end=$view.IndexOf($next,$start,[StringComparison]::Ordinal)
    if($end -le $start){throw "找不到绘制边界 $next"}
    $view.Substring($start,$end-$start)
}
$fill=Read-ViewSection 'private void Fill(' 'private void PanelFill('
$labels=Read-ViewSection 'private void HudLabel(' 'private HudTextPage[] HudPages('
$icons=Read-ViewSection 'private void HudIcon(' 'private void EnemyIcon('
$catalog=Read-ViewSection 'private void CatalogIcon(' 'private static string On('
$patterns=Read-ViewSection 'string[] pattern=kind switch' 'var color=kind=='
$kinds=([regex]::Matches($patterns,'"[^"]+"(?=\s*=>)').Value -join ',')
$types='Model','CatalogPresentation','Localization' | ForEach-Object {
    [regex]::Replace([IO.File]::ReadAllText((Join-Path $PSScriptRoot "src/$_.cs")),'(?m)^using [^;]+;\r?\n','')
}
# 执行视图的实际填色、文字和图标方法。用每个像素的颜色叠加顺序比较阴影和前景。
$probe=@"
namespace PaintTests {
 public record struct Color(float r,float g,float b,float a=1);
 public record struct Rect(float x,float y,float width,float height);
 public class GUIStyle {
    public GUIStyle normal=>this;
    public Color textColor;
    public void Draw(Rect rect,bool hover,bool active,bool on,bool focus)=>GUI.Paint(rect,GUI.color);
 }
 public static class GUIContent { public static object none=>null; }
 public static class GUI {
    public static Color color=new(.1f,.2f,.3f,.4f);
    public static int boxes,draws;
    public static string[] pixels=new string[40*20];
    public static List<(Rect,string,Color)> labels=new();
    public static void Box(Rect rect,object content,GUIStyle style){boxes++;Paint(rect,color);}
    public static void Label(Rect rect,string text,GUIStyle style)=>labels.Add((rect,text,style.normal.textColor));
    public static void Paint(Rect rect,Color c){
        draws++;
        string layer=c.ToString();
        for(int y=(int)rect.y;y<rect.y+rect.height;y++)for(int x=(int)rect.x;x<rect.x+rect.width;x++)
            pixels[y*40+x]+=layer;
    }
 }
 public class Probe {
    public bool repaint;
    GUIStyle fillStyle=new();
    Color gold=new(1,1,0),green=new(0,1,0);
    Color MarkerColor(string category)=>category=="人口"?green:gold;
    $fill
    $labels
    $icons
    $catalog
    static void Check(bool ok,string why){if(!ok)throw new Exception(why);}
    public string Run(){
        var original=GUI.color;
        var labelStyle=new GUIStyle{textColor=green};
        var area=new Rect(4,5,80,19);
        repaint=false;
        HudIcon(2,1,"coin");CatalogIcon(2,1,Catalog.Entries.First());
        Fill(new Rect(2,1,4,4),gold);HudLabel(area,"金币",labelStyle);
        int skipped=GUI.draws+GUI.labels.Count;
        repaint=true;
        GUI.labels.Clear();HudLabel(area,"金币",labelStyle);
        var shadow=new Color(0,0,0,.85f);
        Check(GUI.labels.SequenceEqual(new[]{(new Rect(5,6,80,19),"金币",shadow),(area,"金币",green)})&&labelStyle.textColor==green,"文字阴影位置或颜色变化");
        int Compare(string key,string[] mask,Color foreground,bool shaded,Action draw){
            GUI.pixels=new string[40*20];GUI.draws=0;
            for(int row=0;row<mask.Length;row++)for(int col=0;col<mask[row].Length;col++)if(mask[row][col]=='1'){
                int x=2+col*3,y=1+row*3;
                if(shaded)GUI.Paint(new Rect(x+1,y+1,3,3),shadow);
                GUI.Paint(new Rect(x,y,3,3),foreground);
            }
            var expected=GUI.pixels;int count=GUI.draws;
            GUI.pixels=new string[40*20];GUI.draws=0;draw();
            Check(GUI.color==original&&expected.SequenceEqual(GUI.pixels),"像素或全局颜色变化 "+key);
            Check(GUI.draws<=count,"绘制量增加 "+key);
            return count;
        }
        int hudBefore=0,hudAfter=0,catalogBefore=0,catalogAfter=0;
        var kinds=new[]{$kinds,"other"};
        foreach(var kind in kinds){
            $patterns
            var tint=kind=="gem"?new Color(.77f,.56f,.86f):kind=="wheat"?green:gold;
            hudBefore+=Compare(kind,pattern,tint,true,()=>HudIcon(2,1,kind));hudAfter+=GUI.draws;
        }
        foreach(var entry in Catalog.Entries){
            catalogBefore+=Compare(entry.Key,CatalogIcons.Pattern(CatalogIcons.Kind(entry)),MarkerColor(entry.Category),false,()=>CatalogIcon(2,1,entry));
            catalogAfter+=GUI.draws;
        }
        string result="HUD "+kinds.Length+" 种 "+hudBefore+" -> "+hudAfter+"，图鉴 "+Catalog.Entries.Count()+" 种 "+catalogBefore+" -> "+catalogAfter+"，非重绘事件绘制 "+skipped;
        Check(skipped==0&&GUI.boxes==0,"纯装饰不应在非重绘事件绘制或申请控件编号。"+result);
        Check(hudAfter<hudBefore&&catalogAfter<catalogBefore,"未减少图标绘制。"+result);
        return result;
    }
 }
}
"@
Add-Type -TypeDefinition ("using System;using System.Linq;using System.Collections.Generic;using System.Text.RegularExpressions;using KingdomAdvisor;"+($types -join [Environment]::NewLine)+$probe)
[PaintTests.Probe]::new().Run()
