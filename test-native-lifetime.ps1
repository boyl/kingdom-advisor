#Requires -Version 7.0
$ErrorActionPreference='Stop'
$source=Get-Content (Join-Path $PSScriptRoot 'src/NativeObjectAccess.cs') -Raw
$combat=Get-Content (Join-Path $PSScriptRoot 'src/NativeCombatReader.cs') -Raw
$body=($source,$combat|ForEach-Object {[regex]::Replace($_,'(?m)^using [^;]+;\r?\n','')}) -join "`n"
$body=$body.Replace('internal static class','public static class')
$model=Get-Content (Join-Path $PSScriptRoot 'src/Model.cs') -Raw
$plugin=Get-Content (Join-Path $PSScriptRoot 'src/Plugin.cs') -Raw
$start=$plugin.IndexOf('        private void ReadEnemyDetails()');$end=$plugin.IndexOf("}",$plugin.IndexOf("State.EnemiesAvailable=true;",$start))+1
if($start -lt 0 -or $end -le $start){throw '未找到敌人读取逻辑的完整边界'}
$enemyMethod=$plugin.Substring($start,$end-$start)
Add-Type -TypeDefinition ("using UnityEngine;using Il2CppInterop.Runtime;using KingdomAdvisor;`n"+$model+@'
namespace UnityEngine {
 public class Object {public IntPtr m_CachedPtr=new IntPtr(0x10000);public static int NativeReads;static int serial;readonly int id=++serial;public int GetInstanceID()=>id;
  public void NativeRead(){NativeReads++;long p=m_CachedPtr.ToInt64();if(p==0||(p&7)!=0)throw new Exception("native fatal access simulated");}
  public static implicit operator bool(Object v)=>v!=null&&v.m_CachedPtr!=IntPtr.Zero;
  public T TryCast<T>() where T:class=>this as T;
 }
 public class Component:Object {public GameObject Owner=new GameObject();public GameObject gameObject{get{NativeRead();return Owner;}}}
 public class GameObject:Object {public bool Active=true;public Component Attached;public bool activeInHierarchy{get{NativeRead();return Active;}}
  public Component GetComponent(Type t){NativeRead();return Attached;}}
 public class Time {public static float time=5,unscaledTime=5;}
}
namespace Il2CppInterop.Runtime {public static class Il2CppType {public static Type Of<T>()=>typeof(T);}}
public class ItemOfPower:UnityEngine.Component {public enum ItemType {None,ThorItem,HelItem,HeimdalItem,LokiItem,HephaestusHammer,HermesStaff,ArtemisBow,MedusaShield,StaffOfRa,BookOfTheDead,FlailOfAnubus,ScepterOfKhonsu,Total}}
namespace Rulers {public class ItemBasedRulerAbility:UnityEngine.Component {public ItemOfPower.ItemType CurrentItemType;public ItemOfPower CurrentItem=>throw new Exception("must not touch live artifact");}}
public class Player:UnityEngine.Component {public bool IsManualAttackActivable=>false;public bool IsSpitActivable=>false;public ItemOfPower.ItemType equippedItemOfPower=>throw new Exception("old generic lookup");}
public class Steed:UnityEngine.Component {public bool HasSpit,HasManualAttack;public SteedAbility[] steedAbilities;}
public class SteedAbility:UnityEngine.Component {public Steed _steed;public bool IsAutomaticAbility;public bool IsAbilityReady{get{_steed.NativeRead();return true;}}}
public enum EnemyType {TrollWeak,TrollMedium,ToughTroll,Ogre,Squid,Stealer,Archer,Knight,Crusher,Lurker}
public class Damageable:UnityEngine.Object {public int hitPoints=1;}
public class Transform:UnityEngine.Object {public Position position=new Position();}
public class Position {public float x;}
public class Enemy:UnityEngine.Component {public Damageable damageable=new Damageable();public EnemyType Type;public Transform transform=new Transform();public bool IsDespawning{get{NativeRead();return false;}}}
public class Game {public enum State {Playing,NetworkClientPlaying}}
namespace Il2CppInterop.Runtime.InteropTypes.Arrays {public class Il2CppReferenceArray<T> {public T[] Items;public Il2CppReferenceArray(int count){Items=new T[count];}public T[] ToArray()=>Items;}}
public class EnemyCollection {public Enemy[] Items=Array.Empty<Enemy>();public int Count=>Items.Length;public void CopyTo(Il2CppInterop.Runtime.InteropTypes.Arrays.Il2CppReferenceArray<Enemy> target,int index)=>Items.CopyTo(target.Items,index);}
public class EnemyManager {public EnemyCollection AllEnemies=new EnemyCollection();public static implicit operator bool(EnemyManager e)=>e!=null;}
public class Managers {public EnemyManager enemies=new EnemyManager();public static implicit operator bool(Managers m)=>m!=null;}
'@ + $body + @"
public class EnemyProbe {
 public KingdomAdvisor.Snapshot State=new KingdomAdvisor.Snapshot();public Enemy[] clientEnemies=Array.Empty<Enemy>();public float nextClientEnemyScan=100;
 public Managers Manager=new Managers();Managers GetManagers()=>Manager;
 static IEnumerable<T> NativeObjects<T>()=>Array.Empty<T>();
 $enemyMethod
 public void Read(){State.Enemies.Clear();ReadEnemyDetails();}
}
"@ + @'
public static class LifetimeCases {
 public static string Run(){int checks=0;void Check(bool ok,string why){checks++;if(!ok)throw new Exception(why);}
 foreach(long pointer in new long[]{0,1,0x200000001,0x200000019,0x10001,0xFFF8,-1,long.MaxValue}){
  var c=new UnityEngine.Component{m_CachedPtr=new IntPtr(pointer)};int before=UnityEngine.Object.NativeReads;
  Check(!KingdomAdvisor.NativeObjectAccess.IsAlive(c),"invalid pointer accepted");
  Check(!KingdomAdvisor.NativeObjectAccess.IsActive(c),"invalid component read");
  Check(UnityEngine.Object.NativeReads==before,"native getter invoked before guard");
 }
 Check(!KingdomAdvisor.NativeObjectAccess.IsAlive(null),"null accepted");
 var valid=new UnityEngine.Component();Check(KingdomAdvisor.NativeObjectAccess.IsActive(valid),"live object rejected");
 valid.Owner.m_CachedPtr=new IntPtr(0x200000001);Check(!KingdomAdvisor.NativeObjectAccess.IsActive(valid),"destroyed owner read");
 valid.Owner.m_CachedPtr=new IntPtr(0x20000);valid.Owner.Active=false;Check(!KingdomAdvisor.NativeObjectAccess.IsActive(valid),"pooled inactive object accepted");
 foreach(var kind in Enum.GetValues<ItemOfPower.ItemType>().Where(k=>k!=ItemOfPower.ItemType.Total).Concat(new[]{(ItemOfPower.ItemType)99})){
  var player=new Player();var ability=new Rulers.ItemBasedRulerAbility{CurrentItemType=kind};player.Owner.Attached=ability;
  Check(KingdomAdvisor.NativeCombatReader.EquippedArtifact(player)==kind.ToString(),"artifact identity changed: "+kind);
  ability.m_CachedPtr=new IntPtr(0x200000001);Check(KingdomAdvisor.NativeCombatReader.EquippedArtifact(player)=="","destroyed ruler ability read: "+kind);
 }
 var mount=new Steed();var skill=new SteedAbility{_steed=mount};mount.steedAbilities=new[]{skill};
 Check(KingdomAdvisor.NativeCombatReader.MountAbility(mount).Contains("能力就绪"),"live mount status lost");
 skill._steed=new Steed{m_CachedPtr=new IntPtr(0x200000001)};
 Check(!KingdomAdvisor.NativeCombatReader.MountAbility(mount).Contains("能力就绪"),"destroyed ability holder queried");
 foreach(bool client in new[]{false,true})foreach(var kind in Enum.GetValues<ItemOfPower.ItemType>().Where(k=>k!=ItemOfPower.ItemType.Total)){
  var reader=new EnemyProbe();reader.State.State=client?"NetworkClientPlaying":"Playing";
  var live=new Enemy();var destroyed=new Enemy{m_CachedPtr=new IntPtr(0x200000001)};var dead=new Enemy();dead.damageable.hitPoints=0;
  var pooled=new Enemy();pooled.Owner.Active=false;
  var enemies=new[]{live,destroyed,dead,pooled};reader.clientEnemies=enemies;reader.Manager.enemies.AllEnemies.Items=enemies;
  reader.Read();Check(reader.State.Enemies.Count==1,"invalid enemy snapshot after "+kind+" client="+client);
  live.m_CachedPtr=new IntPtr(0x200000019);reader.Read();Check(reader.State.Enemies.Count==0,"destroyed cached enemy revisited after "+kind);
  if(client)Check(reader.clientEnemies.All(e=>e.m_CachedPtr.ToInt64()!=0x200000019&&e.m_CachedPtr.ToInt64()!=0x200000001),"destroyed enemies retained in cache");
 }
 return "通过："+checks+" 项对象生命周期和全部神器状态检查；模拟不代替实机闪退复现。";
 }
}
'@)
[LifetimeCases]::Run()
