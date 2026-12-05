using System;
using UnityEngine;
namespace KingdomAdvisor
{
    internal static class NativeObjectAccess
    {
        public static long RejectedHandles {get;private set;}
        public static bool IsAlive(UnityEngine.Object value)
        {
            if(ReferenceEquals(value,null))return false;
            // 使用生成代理的字段访问，不执行 Unity 隐式 bool 或解引用 C++ 对象。
            // 形状检查仅排除已知销毁标签/无效地址，不能证明任意地址均安全。
            long pointer=value.m_CachedPtr.ToInt64();
            bool valid=pointer>=0x10000&&pointer<=0x00007FFFFFFEFFFF&&(pointer&7)==0;
            if(!valid&&pointer!=0)RejectedHandles++;
            return valid;
        }
        public static GameObject GameObject(Component value)
        {
            if(!IsAlive(value))return null;
            var obj=value.gameObject;
            return IsAlive(obj)?obj:null;
        }
        public static bool IsActive(Component value)
        {
            var obj=GameObject(value);
            return !ReferenceEquals(obj,null)&&obj.activeInHierarchy;
        }
    }
}
