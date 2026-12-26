#Requires -Version 7.0
$ErrorActionPreference='Stop'
$source=Get-Content (Join-Path $PSScriptRoot 'src/Plugin.cs') -Raw
$start=$source.IndexOf('private void ReadPlayer(Player p,Camera cam)')
$end=$source.IndexOf('private void ReadPlayerDetails(', $start)
$playerMethod=$source.Substring($start,$end-$start)
$start=$source.IndexOf('private void ReadOptional(')
$end=$source.IndexOf('private int lastIsland', $start)
$optionalMethod=$source.Substring($start,$end-$start)
$visitFields=$source.Substring($end,$source.IndexOf('private Component[] detailBuildings',$end)-$end)
$start=$source.IndexOf('public void ReadPlayers()')
$readPlayersMethod=$source.Substring($start,$source.IndexOf('private void ReadPlayer(',$start)-$start)
$start=$source.IndexOf('public void ReadWorld()')
$end=$source.IndexOf('public void WriteCensus(', $start)
$worldMethod=$source.Substring($start,$end-$start)
$start=$source.IndexOf('private static bool Prefix(')
$end=$source.IndexOf('internal sealed class GameReader', $start)
$inputMethod=$source.Substring($start,$end-$start).Trim()
# 去掉方法后 OverlayInputPatch 的类型闭合括号。
$inputMethod=$inputMethod.Substring(0,$inputMethod.LastIndexOf('}')).Trim()
$model=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'src/Model.cs'))
Add-Type -TypeDefinition ($model + @"
namespace Test { using System; using System.Collections.Generic; using KingdomAdvisor;
public class Position {public float x,y;public Position position=>this;}
public class Bounds {public Position max=new Position();}
public class Collider {public Bounds bounds=new Bounds();public static implicit operator bool(Collider c)=>c!=null;}
public class World {public static Collider GroundCollider;}
public class ObjectState {public bool activeInHierarchy=true;}
public class Player {public int playerId;public bool hasLocalAuthority;public Position transform=new Position();public ObjectState gameObject=new ObjectState();public static implicit operator bool(Player p)=>p!=null;}
public static class NativeObjectAccess {public static long RejectedHandles=>0;public static bool IsActive(Player p)=>p!=null&&p.gameObject.activeInHierarchy;}
public class Rect {public float x,y,width=1,height=1;}
public class Camera {public bool isActiveAndEnabled=true;public Rect rect=new Rect();public Position WorldToViewportPoint(Position p)=>new Position{x=p.x,y=p.y};public static implicit operator bool(Camera c)=>c!=null;}
public class TestLog {public int warnings;public void LogWarning(string message){warnings++;}}
public class Plugin {public static Plugin Instance=new Plugin();public TestLog Log=new TestLog();}
public class Component {} public class Enemy {}
public class Kingdom {public Player playerOne,playerTwo;public int instance=1;public int GetInstanceID()=>instance;public static implicit operator bool(Kingdom k)=>k!=null;}
public class Level {public static bool isGenerating;public int cachedCurrentLevelSeed;public Collider GroundCollider;public static implicit operator bool(Level l)=>l!=null;}
public class Game {public Camera _mainCameraComponent,_secondCameraComponent;public enum State{Playing,NetworkClientPlaying,Menu,Loading,Quitting};public State state=State.NetworkClientPlaying;public int currentLand;public static implicit operator bool(Game g)=>g!=null;}
public class Managers {public Game game=new Game();public Kingdom kingdom=new Kingdom();public Level level;public static implicit operator bool(Managers m)=>m!=null;}
public class NetworkBigBoss {public static bool IsOnline=true;}
namespace Rewired {public class Player {}}
public class TestController {public int Records;public bool Block;public void RecordInput(int id,Rewired.Player input){Records++;}public bool Blocks(int id)=>Block;public bool ChordHeld(int id)=>false;}
public class AdvisorBehaviour {public static AdvisorBehaviour Active=new AdvisorBehaviour();public TestController Controller=new TestController();public bool InputAvailable=true;}
public class InputProbe {
 $inputMethod
 public static bool Pass(Player p)=>Prefix(p,new Rewired.Player());
}
public class RecoveryProbe {
 public Snapshot State=new Snapshot();public bool FailDetails=true;public int DetailCalls;
 public Managers managers;Managers GetManagers()=>managers;
 readonly Dictionary<string,OptionalReadCircuit> optionalReads=new Dictionary<string,OptionalReadCircuit>();
 readonly Dictionary<int,Tuple<float,float>> Explored=new Dictionary<int,Tuple<float,float>>();
 $optionalMethod
 $playerMethod
 void ReadPlayerDetails(Player p,PlayerInfo info){DetailCalls++;if(FailDetails)throw new NullReferenceException("模拟联机详情未同步");info.Coins=25;}
 public void Read(Player p,Camera cam){State.Players.Clear();ReadPlayer(p,cam);}
 public void Reset(){optionalReads.Clear();}
}
public class WorldProbe {
 public Snapshot State=new Snapshot();public Managers managers=new Managers();public bool FailDetails=true;public int DetailCalls;
 readonly Dictionary<string,OptionalReadCircuit> optionalReads=new Dictionary<string,OptionalReadCircuit>();
 readonly Dictionary<int,Tuple<float,float>> Explored=new Dictionary<int,Tuple<float,float>>();
 public Enemy[] clientEnemies=Array.Empty<Enemy>();public float nextClientEnemyScan;string readContext="";$visitFields public Component[] detailBuildings=Array.Empty<Component>(),specialBuildings=Array.Empty<Component>();public float nextBuildingScan;
 Managers GetManagers()=>managers;public void ResetOptionalReads()=>optionalReads.Clear();
 $optionalMethod
 $worldMethod
 $readPlayersMethod
 $playerMethod
 public int Day=12;public string Campaign="save-a";
 void ReadPlayerDetails(Player p,PlayerInfo info){info.Coins=p.playerId==0?123:456;}
 public void Tick(){ReadWorld();ReadPlayers();}
 void ReadWorldDetails(Managers m,Snapshot s){DetailCalls++;if(FailDetails)throw new NullReferenceException("模拟世界详情未同步");s.Day=Day;s.CampaignKey=Campaign;}
}
}
"@)
$probe=[Test.RecoveryProbe]::new();$local=[Test.Player]@{playerId=2;hasLocalAuthority=$true};$local.transform.x=15
foreach($i in 1..5){$probe.Read($local,$null);if($probe.State.Players.Count -ne 1 -or !$probe.State.Players[0].Local){throw '详情异常导致本机界面入口丢失'};if($probe.State.Players[0].ViewW -ne 1){throw '缺少摄像机未回退到完整视口'}}
if($probe.DetailCalls -ne 3 -or [Test.Plugin]::Instance.Log.warnings -ne 3){throw '连续失败未在三次后停用，或错误未记录'}
$probe.FailDetails=$false;$probe.Read($local,$null);if($probe.DetailCalls -ne 3){throw '停用通道自行无限重试'}
$probe.Reset();$probe.Read($local,$null);if($probe.State.Players[0].Coins -ne 25){throw '显式重试未恢复详情'}
$remote=[Test.Player]@{playerId=1;hasLocalAuthority=$false};$before=$probe.DetailCalls;$probe.Read($remote,$null)
if($probe.DetailCalls -ne $before -or $probe.State.Players[0].Local){throw '查询远端详情或伪造本机控制权'}
$camera=[Test.Camera]::new();$camera.rect.width=0;$probe.Read($local,$camera);if($probe.State.Players[0].ViewW -ne 1){throw '零宽摄像机导致界面隐藏'}
$camera.rect.width=.5;$probe.Read($local,$camera);if($probe.State.Players[0].ViewW -ne .5){throw '有效分屏视口未保留'}
if(![float]::IsNaN($probe.State.Players[0].RoadFraction)){throw '没有地面碰撞体时不能伪造路面坐标'}
[Test.World]::GroundCollider=[Test.Collider]::new();[Test.World]::GroundCollider.bounds.max.y=.4
$probe.Read($local,$camera);if([math]::Abs($probe.State.Players[0].RoadFraction-.6) -gt .001){throw '原生路面投影未转换为顶部起算坐标'}
[Test.World]::GroundCollider=$null;$probe.managers=[Test.Managers]::new();$probe.managers.level=[Test.Level]::new();$probe.managers.level.GroundCollider=[Test.Collider]::new();$probe.managers.level.GroundCollider.bounds.max.y=.3
$probe.Read($local,$camera);if([math]::Abs($probe.State.Players[0].RoadFraction-.7) -gt .001){throw '世界碰撞体缺失时未使用关卡碰撞体'}
$camera.isActiveAndEnabled=$false;$probe.Read($local,$camera);if($probe.State.Players[0].ViewW -ne 1){throw '停用摄像机导致界面隐藏'}
$local.gameObject.activeInHierarchy=$false;$probe.Read($local,$camera);if($probe.State.Players.Count){throw '非活动角色进入界面'}
'通过：生产玩家读取与异常隔离、三次停用、显式恢复、远端隔离、缺失/零宽/停用摄像机、有效分屏及角色消失。'
$world=[Test.WorldProbe]::new()
foreach($i in 1..5){$world.ReadWorld();if(!$world.State.Playing -or !$world.State.Online -or $world.State.State -ne 'NetworkClientPlaying'){throw '世界详情异常阻止加入者基础游玩状态'}}
if($world.DetailCalls -ne 3){throw '世界详情未在三次失败后停用'}
$world.specialBuildings=@([Test.Component]::new());$world.detailBuildings=@([Test.Component]::new())
$world.managers.game.state=[Test.Game+State]::Menu;$world.ReadWorld();if($world.State.Playing){throw '菜单被误判为游玩状态'}
if($world.specialBuildings.Count -or $world.detailBuildings.Count){throw '退出场景后仍保留设施缓存'}
$world.FailDetails=$false;$world.managers.game.state=[Test.Game+State]::NetworkClientPlaying;$world.ReadWorld()
if($world.State.Day -ne 12){throw '重连后可选世界详情未恢复'}
[Test.Level]::isGenerating=$true;$world.ReadWorld();if($world.State.Playing){throw '地图生成期间绕过安全门禁'}
[Test.Level]::isGenerating=$false;$world.managers=$null;$world.ReadWorld();if($world.State.Playing){throw '管理器缺失时仍沿用旧游玩状态'}
'通过：生产世界读取保留加入者基础状态、失败停用、退出及重连恢复、地图生成与管理器缺失门禁。'
$actor=[Test.Player]@{playerId=2;hasLocalAuthority=$false};[Test.AdvisorBehaviour]::Active.Controller.Block=$true
if(![Test.InputProbe]::Pass($actor) -or [Test.AdvisorBehaviour]::Active.Controller.Records){throw '远端输入被阻断或参与本机路由'}
$actor.hasLocalAuthority=$true;if([Test.InputProbe]::Pass($actor)){throw '本机面板焦点未阻断本机玩法输入'}
[Test.AdvisorBehaviour]::Active.InputAvailable=$false;if(![Test.InputProbe]::Pass($actor)){throw '插件故障后未释放玩法输入'}
'通过：生产输入挂钩保留远端输入、本机焦点阻断与故障后放行。'

# 在同一个读取器内交替执行正式 ReadWorld、ReadPlayers 和 ReadPlayer，保留各轮探索区间。
function New-LocalPairProbe {
    $pair=[Test.WorldProbe]::new()
    $pair.FailDetails=$false
    $pair.managers.game.state=[Test.Game+State]::Playing
    $pair.managers.level=[Test.Level]@{cachedCurrentLevelSeed=47}
    $pair.managers.kingdom.playerOne=[Test.Player]@{playerId=0;hasLocalAuthority=$true}
    $pair.managers.kingdom.playerTwo=[Test.Player]@{playerId=1;hasLocalAuthority=$true}
    $pair.managers.kingdom.playerOne.transform.x=-90
    $pair.managers.kingdom.playerTwo.transform.x=90
    $pair.managers.game._mainCameraComponent=[Test.Camera]::new()
    $pair.managers.game._secondCameraComponent=[Test.Camera]::new()
    $pair
}
function Assert-SeparateViews($pair,[string]$name){
    $pair.Tick()
    $p,$q=$pair.State.Players
    if($pair.State.Players.Count -ne 2 -or $p.Coins -ne 123 -or $q.Coins -ne 456){throw "$name 钱袋归属错误"}
    foreach($v in $p,$q){
        if($v.ViewW -le 0 -or $v.ViewH -le 0 -or $v.ViewX -lt 0 -or $v.ViewY -lt 0 -or $v.ViewX+$v.ViewW -gt 1 -or $v.ViewY+$v.ViewH -gt 1){throw "$name 视口越界"}
    }
    if($p.ViewX -lt $q.ViewX+$q.ViewW -and $q.ViewX -lt $p.ViewX+$p.ViewW -and $p.ViewY -lt $q.ViewY+$q.ViewH -and $q.ViewY -lt $p.ViewY+$p.ViewH){throw "$name P1、P2 HUD 视口重叠"}
}
[Test.NetworkBigBoss]::IsOnline=$false
$problems=[Collections.Generic.List[string]]::new()
$pair=New-LocalPairProbe
try{Assert-SeparateViews $pair '共享全屏'}catch{$problems.Add($_.Exception.Message)}
$pair.managers.game._secondCameraComponent.isActiveAndEnabled=$false
try{Assert-SeparateViews $pair '第二台相机停用'}catch{$problems.Add($_.Exception.Message)}
$pair.managers.game._secondCameraComponent=$null
try{Assert-SeparateViews $pair '第二台相机缺失'}catch{$problems.Add($_.Exception.Message)}
$pair=New-LocalPairProbe
$game=$pair.managers.game
$game._mainCameraComponent.rect=[Test.Rect]@{x=.5;width=.5}
$game._secondCameraComponent.isActiveAndEnabled=$false
Assert-SeparateViews $pair '右屏与缺失视口'
if($pair.State.Players[0].ViewX -ne .5 -or $pair.State.Players[1].ViewX -ne 0){throw '右屏归属颠倒'}
$game._secondCameraComponent.isActiveAndEnabled=$true
$game._mainCameraComponent.rect=[Test.Rect]@{y=.375;height=.625}
$game._secondCameraComponent.rect=[Test.Rect]@{height=.375}
Assert-SeparateViews $pair '原生不等高分屏'
if($pair.State.Players[0].ViewH -ne .625 -or $pair.State.Players[1].ViewH -ne .375){throw '有效分屏不应被重新分配'}
$game._mainCameraComponent.rect=[Test.Rect]@{y=.25;height=.75}
$game._secondCameraComponent.rect=[Test.Rect]@{height=.75}
Assert-SeparateViews $pair '上下分屏过渡'
if($pair.State.Players[0].ViewY -ne .5 -or $pair.State.Players[1].ViewY -ne 0){throw '上下归属颠倒'}
$game._mainCameraComponent.rect=[Test.Rect]::new()
$game._secondCameraComponent.rect=[Test.Rect]::new()
$pair.managers.kingdom.playerOne.hasLocalAuthority=$false
$pair.Tick()
if($pair.State.Players[1].ViewW -ne 1 -or $pair.State.Players[1].ViewH -ne 1){throw '远端角色错误占用本地二号玩家的视口'}
$pair.managers.kingdom.playerOne.hasLocalAuthority=$true
$pair.managers.kingdom.playerTwo.gameObject.activeInHierarchy=$false
$pair.Tick()
if($pair.State.Players.Count -ne 1 -or $pair.State.Players[0].ViewW -ne 1){throw '第二个角色离开后没有恢复全屏'}
foreach($change in '换日','菜单','加载','相机切换','管理器暂缺','种子暂缺','王国重建','换档','换岛','换种子','未知战役换实例','切换加入者'){
    $pair=New-LocalPairProbe
    $pair.Tick()
    $m=$pair.managers
    $m.kingdom.playerOne.transform.x=-10
    $m.kingdom.playerTwo.transform.x=10
    $pair.Day++
    switch($change){
        '菜单' {$m.game.state=[Test.Game+State]::Menu;$pair.Tick();$m.game.state=[Test.Game+State]::Playing}
        '加载' {$m.game.state=[Test.Game+State]::Loading;$pair.Tick();$m.game.state=[Test.Game+State]::Playing}
        '相机切换' {$m.game._secondCameraComponent=$null}
        '管理器暂缺' {$pair.managers=$null;$pair.Tick();$pair.managers=$m}
        '王国重建' {$m.kingdom.instance++}
        '种子暂缺' {$level=$m.level;$m.level=$null;$pair.Tick();$m.level=$level}
        '换档' {$pair.Campaign='save-b'}
        '未知战役换实例' {$pair.Campaign='';$m.kingdom.instance++}
        '切换加入者' {$m.game.state=[Test.Game+State]::NetworkClientPlaying}
        '换岛' {$m.game.currentLand++}
        '换种子' {$m.level.cachedCurrentLevelSeed++}
    }
    $pair.Tick()
    $ranges=$pair.State.ExploredRanges
    $reset=$change -in '换档','换岛','换种子','未知战役换实例','切换加入者'
    $left=if($reset){-25}else{-105}
    $right=if($reset){25}else{105}
    if($ranges.Count -ne 2 -or $ranges[0].Item1 -ne $left -or $ranges[1].Item2 -ne $right){$problems.Add("$change 探索范围不符，实际 $($ranges[0].Item1) 到 $($ranges[1].Item2)")}
}
if($problems.Count){throw ($problems -join " / ")}
'通过：本地双人钱袋归属与视口隔离、换日和短暂状态切换保留探索、战役与岛屿隔离。'
