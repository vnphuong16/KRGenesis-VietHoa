// Extracts / rebuilds Kingdom Rush string tables stored as LuaJIT 2.x bytecode.
// The strings file is: return { KEY = "value", ... } compiled into a template table constant.
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;

public static class LjStrings
{
    static int pos;
    static byte[] buf;

    static ulong Uleb()
    {
        ulong v = 0; int shift = 0;
        while (true)
        {
            byte b = buf[pos++];
            v |= (ulong)(b & 0x7f) << shift;
            if ((b & 0x80) == 0) break;
            shift += 7;
        }
        return v;
    }

    static string Str(int len)
    {
        string s = Encoding.UTF8.GetString(buf, pos, len);
        pos += len;
        return s;
    }

    static object TabK()
    {
        ulong tp = Uleb();
        if (tp >= 5) return Str((int)(tp - 5));
        if (tp == 3) return (long)Uleb();
        if (tp == 4) { Uleb(); Uleb(); return 0.0; }
        if (tp == 0) return null;
        return tp == 2;
    }

    // Returns ordered list of [key, value] pairs from every table constant of every proto.
    public static List<string[]> Extract(string path)
    {
        buf = File.ReadAllBytes(path);
        var result = new List<string[]>();
        if (buf[0] != 0x1b || buf[1] != 0x4c || buf[2] != 0x4a) throw new Exception("not LuaJIT bytecode");
        pos = 4;
        ulong flags = Uleb();
        bool stripped = (flags & 2) != 0;
        if (!stripped) { int n = (int)Uleb(); pos += n; }
        while (pos < buf.Length)
        {
            ulong plen = Uleb();
            if (plen == 0) break;
            int pend = pos + (int)plen;
            pos += 4; // pflags numparams framesize numuv
            int numuv = buf[pos - 1];
            ulong sizekgc = Uleb();
            ulong sizekn = Uleb();
            ulong sizebc = Uleb();
            if (!stripped)
            {
                ulong sizedbg = Uleb();
                if (sizedbg != 0) { Uleb(); Uleb(); }
            }
            pos += (int)sizebc * 4 + numuv * 2;
            for (ulong i = 0; i < sizekgc; i++)
            {
                ulong tp = Uleb();
                if (tp >= 5) { pos += (int)(tp - 5); }
                else if (tp == 1)
                {
                    ulong narr = Uleb(), nhash = Uleb();
                    for (ulong a = 0; a < narr; a++) TabK();
                    for (ulong h = 0; h < nhash; h++)
                    {
                        object k = TabK(); object v = TabK();
                        if (k is string && v is string) result.Add(new[] { (string)k, (string)v });
                    }
                }
                else if (tp == 2 || tp == 3) { Uleb(); Uleb(); }
                else if (tp == 4) { Uleb(); Uleb(); Uleb(); Uleb(); }
            }
            pos = pend;
        }
        return result;
    }

    public static string Esc(string s)
    {
        return s.Replace("\\", "\\\\").Replace("\r", "\\r").Replace("\n", "\\n").Replace("\t", "\\t");
    }

    public static string Unesc(string s)
    {
        var sb = new StringBuilder();
        for (int i = 0; i < s.Length; i++)
        {
            char c = s[i];
            if (c == '\\' && i + 1 < s.Length)
            {
                char n = s[++i];
                if (n == 'n') sb.Append('\n');
                else if (n == 't') sb.Append('\t');
                else if (n == 'r') sb.Append('\r');
                else sb.Append(n);
            }
            else sb.Append(c);
        }
        return sb.ToString();
    }

    static string LuaQuote(string s)
    {
        var sb = new StringBuilder("\"");
        foreach (char c in s)
        {
            switch (c)
            {
                case '\\': sb.Append("\\\\"); break;
                case '"': sb.Append("\\\""); break;
                case '\n': sb.Append("\\n"); break;
                case '\r': sb.Append("\\r"); break;
                case '\t': sb.Append("\\t"); break;
                default: sb.Append(c); break;
            }
        }
        return sb.Append('"').ToString();
    }

    // Writes a plain-text Lua strings file.
    public static void WriteLua(string path, List<string[]> pairs)
    {
        var sb = new StringBuilder("return {\n");
        foreach (var p in pairs)
            sb.Append("\t[").Append(LuaQuote(p[0])).Append("] = ").Append(LuaQuote(p[1])).Append(",\n");
        sb.Append("}\n");
        File.WriteAllText(path, sb.ToString(), new UTF8Encoding(false));
    }
}
