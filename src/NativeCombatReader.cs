using System;
using Il2CppInterop.Runtime;
using UnityEngine;
namespace KingdomAdvisor
{
    internal static class NativeCombatReader
    {
        // 所有神器共用持有者的类型值；不读取正在攻击、替换或销毁的神器实体。
        public static string EquippedArtifact(Player player)
        {
            var obj=NativeObjectAccess.GameObject(player);
            if(ReferenceEquals(obj,null))return "";
            var component=obj.GetComponent(Il2CppType.Of<Rulers.ItemBasedRulerAbility>());
            if(!NativeObjectAccess.IsAlive(component))return "";
            var holder=component.TryCast<Rulers.ItemBasedRulerAbility>();
            return NativeObjectAccess.IsAlive(holder)?holder.CurrentItemType.ToString():"";
        }
        public static string MountAbility(Steed steed)
        {
            string result="";
            if(!NativeObjectAccess.IsAlive(steed))return result;
            var abilities=steed.steedAbilities;if(abilities==null)return result;
            foreach(var ability in abilities)
            {
                if(!NativeObjectAccess.IsAlive(ability)||!NativeObjectAccess.IsAlive(ability._steed)||ability.IsAutomaticAbility)continue;
                result+=(result.Length>0?" · ":"")+(ability.IsAbilityReady?"能力就绪":"能力冷却中");
            }
            return result;
        }
    }
}
