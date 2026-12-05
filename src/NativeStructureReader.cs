using System;
using System.Collections.Generic;
using System.Linq;
using Il2CppInterop.Runtime;
using UnityEngine;
namespace KingdomAdvisor
{
    // 只检查对象本体，不遍历父级/子树，避免把附近或被携带对象当成所属设施。
    internal static class NativeStructureReader
    {
        internal static readonly Type[] KnownTypes=new Type[]{
            typeof(MtOlympusGates),
            typeof(ChariotPuzzlePillar),typeof(BunnyStatue),typeof(EggMound),typeof(GreedGolem),typeof(PushableStatue),
            typeof(Monument),typeof(MonumentVolcano),typeof(SpringEdictMonument),typeof(WorldEatingSerpentWeakPoint),
            typeof(MtOlympusStatue),typeof(PayableCrownStatue),
            typeof(LokiPuzzleStaff),typeof(HeimdallPuzzleHorn),typeof(HeimdallPuzzlePillar),
            typeof(ThorPuzzleHammer),typeof(ThorPuzzlePillar),typeof(ThorPuzzleStatue),typeof(HelPuzzleItem),typeof(HelPuzzlePillar),
            typeof(HermesDock),typeof(GiantGoldenAppleTree),typeof(AthenaFarmhouse),typeof(ArtemisCage),typeof(PersephoneCage),typeof(HephaestusForge),
            typeof(TrojanHorseSummoningBell),typeof(ChangeItemOfPowerShop),typeof(ChangeRulerShop),typeof(UnlockNewRulerStatue),typeof(MasonShrine),
            typeof(Oracle),typeof(CerberusPuzzlePillar),typeof(PayableFishingRod),typeof(GreedBuybackTrader),typeof(PayableShieldWallActivator),
            typeof(PayableBorderBanner),typeof(Signpost),typeof(Snowman),typeof(BunnyTholos),typeof(ItemOfPowerReward),
            typeof(Shipyard),typeof(TrojanHorse),typeof(SerpentLevelTrojanHorse),typeof(Lighthouse)
        }.Concat(Catalog.OptionalStructureTypes.Select(name=>typeof(Payable).Assembly.GetType(name,false))
            .Where(type=>type!=null&&typeof(MonoBehaviour).IsAssignableFrom(type))).ToArray();
        // 只查询已核实的可选类型；旧游戏没有此类型时不引用、不调用。
        private static readonly Type javelinType=typeof(Payable).Assembly.GetType("JavelinThrower",false);
        public static bool IsJavelin(Component unit,bool requireEnabled)
        {
            if(javelinType==null)return false;
            var obj=NativeObjectAccess.GameObject(unit);if(ReferenceEquals(obj,null))return false;
            var component=obj.GetComponent(Il2CppType.From(javelinType));
            if(!NativeObjectAccess.IsAlive(component))return false;
            var behaviour=component.TryCast<Behaviour>();
            return NativeObjectAccess.IsAlive(behaviour)&&(!requireEnabled||behaviour.isActiveAndEnabled);
        }
        // 背景纪念碑参与视差/镜头动画，不是道路上的设施。保留图鉴身份，但不扫描为地点。
        internal static readonly Type[] DiscoveryTypes=KnownTypes.Where(t=>!typeof(Payable).IsAssignableFrom(t)&&Catalog.ResolveStructureType(t.Name)?.Key!="monument").ToArray();
        public static Entry Resolve(GameObject obj)
        {
            if(!NativeObjectAccess.IsAlive(obj))return null;
            // 明确原生组件优先于可能重复或误导的预制体名称。
            Entry background=null;
            foreach(var component in obj.GetComponents(Il2CppType.Of<MonoBehaviour>()))
            {
                if(!NativeObjectAccess.IsAlive(component))continue;
                var entry=Catalog.ResolveStructureType(component.GetIl2CppType().Name);
                if(entry?.Key=="monument")background=entry;
                else if(entry!=null)return entry;
            }
            return background;
        }
        // 扫描与消费缓存时均检查，拾取/挂载后不能继续把角色附属物当地点。
        public static bool IsWorldStructure(Component component)=>NativeObjectAccess.IsActive(component)
            &&!component.gameObject.GetComponentInParent(Il2CppType.Of<Player>())
            &&!component.gameObject.GetComponentInParent(Il2CppType.Of<Steed>());
        public static IEnumerable<Component> Discover()
        {
            var seen=new HashSet<int>();
            foreach(var type in DiscoveryTypes)
            {
                // 所有Payable子类由游戏交互注册表覆盖；此处补非Payable专用设施。
                foreach(var component in DiscoverType(type))
                {
                    if(seen.Add(component.gameObject.GetInstanceID()))yield return component;
                }
            }
        }
        public static IEnumerable<Component> DiscoverType(Type type)
        {
            foreach(var obj in UnityEngine.Object.FindObjectsOfType(Il2CppType.From(type)))
            {
                if(!NativeObjectAccess.IsAlive(obj))continue;
                var component=obj.TryCast<Component>();
                if(IsWorldStructure(component))yield return component;
            }
        }
        public static string Evidence(GameObject obj)=>!NativeObjectAccess.IsAlive(obj)?"":string.Join(",",obj.GetComponents(Il2CppType.Of<MonoBehaviour>()).Where(c=>NativeObjectAccess.IsAlive(c)).Select(c=>c.GetIl2CppType().Name));
    }
}
