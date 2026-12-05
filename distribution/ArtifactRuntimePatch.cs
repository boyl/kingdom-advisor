using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Mono.Cecil;
using Mono.Cecil.Cil;

// 离线构建工具：不加载游戏或 Runtime，不改写已安装副本。
public static class ArtifactRuntimePatch
{
    public const string HookType = "Il2CppInterop.Runtime.Injection.Hooks.Class_GetFieldDefaultValue_Hook";
    public const string WidePatternHex = "48895C24084889742410574881EC00000000488B7910488BD9488BF2482B9F";
    public const string WideMask = "xxxxxxxxxxxxxx????xxxxxxxxxxxxx";
    public sealed class Signature
    {
        public string Pattern;
        public string Mask;
    }
    public static Signature WideSignature() => new Signature {
        Pattern = new string(Convert.FromHexString(WidePatternHex).Select(b => (char)b).ToArray()), Mask = WideMask
    };
    public static Signature[] Read(string path)
    {
        using (var assembly = AssemblyDefinition.ReadAssembly(path)) return Read(assembly);
    }
    static Signature[] Read(AssemblyDefinition assembly)
    {
        var method = assembly.MainModule.GetType(HookType).Methods.Single(m => m.Name == ".cctor");
        var values = method.Body.Instructions.Where(i => i.OpCode == OpCodes.Ldstr).Select(i => (string)i.Operand).ToArray();
        if (values.Length % 2 != 0) throw new InvalidDataException("签名字符串不是成对的 pattern/mask");
        var result = new List<Signature>();
        for (int i = 0; i < values.Length; i += 2) {
            if (values[i].Length != values[i + 1].Length) throw new InvalidDataException("签名长度不匹配");
            result.Add(new Signature { Pattern = values[i], Mask = values[i + 1] });
        }
        return result.ToArray();
    }
    public static int[] Matches(byte[] image, Signature signature)
    {
        if (signature.Pattern.Length == 0 || signature.Pattern.Length != signature.Mask.Length) throw new ArgumentException("无效签名");
        var result = new List<int>();
        for (int i = 0; i <= image.Length - signature.Pattern.Length; i++) {
            bool matched = true;
            for (int j = 0; j < signature.Pattern.Length; j++) {
                if (signature.Mask[j] != '?' && image[i + j] != (byte)signature.Pattern[j]) { matched = false; break; }
            }
            if (matched) result.Add(i);
        }
        return result.ToArray();
    }
    public static int Select(byte[] image, Signature[] signatures)
    {
        foreach (var signature in signatures) { var matches = Matches(image, signature); if (matches.Length != 0) return matches[0]; }
        return -1; // 原框架此时进入既有 xref 回退；本工具不执行原生回退。
    }
    public static void Write(string input, string output)
    {
        if (File.Exists(output)) throw new IOException("目标已存在，不覆盖");
        using (var assembly = AssemblyDefinition.ReadAssembly(input)) {
            if (assembly.Name.HasPublicKey) throw new InvalidDataException("不支持签名程序集");
            var signatures = Read(assembly);
            if (signatures.Length != 6) throw new InvalidDataException("仅接受已核对的六签名原版");
            var type = assembly.MainModule.GetType(HookType);
            var method = type.Methods.Single(m => m.Name == ".cctor");
            var arrayField = type.Fields.Single(f => f.Name == "s_Signatures");
            var element = ((ArrayType)arrayField.FieldType).ElementType;
            var originalFields = method.Body.Instructions.Where(i => i.OpCode == OpCodes.Stfld).Select(i => (FieldReference)i.Operand).ToArray();
            var patternField = originalFields.First(f => f.Name == "pattern");
            var maskField = originalFields.First(f => f.Name == "mask");
            var xrefField = originalFields.First(f => f.Name == "xref");
            if (originalFields.Any(f => f.Name != "pattern" && f.Name != "mask" && f.Name != "xref")) throw new InvalidDataException("存在未审核签名字段");
            signatures = new[] { WideSignature() }.Concat(signatures).ToArray();
            method.Body = new MethodBody(method) { InitLocals = true, MaxStackSize = 5 };
            var local = new VariableDefinition(element);
            method.Body.Variables.Add(local);
            var il = method.Body.GetILProcessor();
            il.Emit(OpCodes.Ldc_I4, signatures.Length); il.Emit(OpCodes.Newarr, element);
            for (int index = 0; index < signatures.Length; index++) {
                il.Emit(OpCodes.Dup); il.Emit(OpCodes.Ldc_I4, index);
                il.Emit(OpCodes.Ldloca, local); il.Emit(OpCodes.Initobj, element);
                il.Emit(OpCodes.Ldloca, local); il.Emit(OpCodes.Ldstr, signatures[index].Pattern); il.Emit(OpCodes.Stfld, patternField);
                il.Emit(OpCodes.Ldloca, local); il.Emit(OpCodes.Ldstr, signatures[index].Mask); il.Emit(OpCodes.Stfld, maskField);
                il.Emit(OpCodes.Ldloca, local); il.Emit(OpCodes.Ldc_I4_0); il.Emit(OpCodes.Stfld, xrefField);
                il.Emit(OpCodes.Ldloc, local); il.Emit(OpCodes.Stelem_Any, element);
            }
            il.Emit(OpCodes.Stsfld, arrayField); il.Emit(OpCodes.Ret);
            assembly.Write(output);
        }
    }
    static IEnumerable<TypeDefinition> Types(IEnumerable<TypeDefinition> types)
    {
        foreach (var type in types) { yield return type; foreach (var nested in Types(type.NestedTypes)) yield return nested; }
    }
    public static string[] OtherMethodChanges(string original, string candidate)
    {
        using (var a = AssemblyDefinition.ReadAssembly(original))
        using (var b = AssemblyDefinition.ReadAssembly(candidate)) {
            Func<AssemblyDefinition, Dictionary<string, string>> bodies = assembly => Types(assembly.MainModule.Types)
                .SelectMany(t => t.Methods).Where(m => m.HasBody && !(m.DeclaringType.FullName == HookType && m.Name == ".cctor"))
                .ToDictionary(m => m.FullName, m => string.Join("\n", m.Body.Instructions.Select(i => i.ToString())));
            var before = bodies(a); var after = bodies(b);
            return before.Keys.Union(after.Keys).Where(k => !before.ContainsKey(k) || !after.ContainsKey(k) || before[k] != after[k]).ToArray();
        }
    }
}
