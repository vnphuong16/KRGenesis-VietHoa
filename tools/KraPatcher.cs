// KraPatcher - vá/khôi phục main.kra (file ZIP của game LÖVE) mà không chép lại cả file.
// patch   <main.kra> <assetsDir> <backupFile> : thay/thêm các file trong assetsDir vào main.kra
// restore <main.kra> <backupFile>              : trả main.kra về nguyên bản
// Cách làm: cắt file tại vị trí central directory, ghi thêm entry mới, ghi central directory mới.
// Backup chỉ chứa offset + phần đuôi gốc (central directory + EOCD), đủ để khôi phục chính xác từng byte.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Text;

static class KraPatcher
{
    static readonly uint[] CrcTable = MakeCrc();
    static uint[] MakeCrc()
    {
        var t = new uint[256];
        for (uint n = 0; n < 256; n++) { uint c = n; for (int k = 0; k < 8; k++) c = (c & 1) != 0 ? 0xEDB88320u ^ (c >> 1) : c >> 1; t[n] = c; }
        return t;
    }
    static uint Crc32(byte[] d) { uint c = 0xFFFFFFFFu; foreach (byte b in d) c = CrcTable[(c ^ b) & 0xFF] ^ (c >> 8); return c ^ 0xFFFFFFFFu; }

    class Eocd { public long Pos; public int Entries; public uint CdSize; public uint CdOff; public byte[] Raw; }

    static Eocd FindEocd(FileStream fs)
    {
        long len = fs.Length; int n = (int)Math.Min(70000, len);
        var b = new byte[n]; fs.Seek(len - n, SeekOrigin.Begin); ReadFull(fs, b, n);
        for (int i = n - 22; i >= 0; i--)
            if (BitConverter.ToUInt32(b, i) == 0x06054b50)
            {
                var e = new Eocd { Pos = len - n + i, Entries = BitConverter.ToUInt16(b, i + 10), CdSize = BitConverter.ToUInt32(b, i + 12), CdOff = BitConverter.ToUInt32(b, i + 16) };
                int clen = BitConverter.ToUInt16(b, i + 20);
                e.Raw = new byte[22 + clen]; Array.Copy(b, i, e.Raw, 0, e.Raw.Length);
                if (e.CdOff == 0xFFFFFFFF || e.Entries == 0xFFFF) throw new Exception("ZIP64 khong ho tro");
                return e;
            }
        throw new Exception("Khong tim thay EOCD - main.kra khong hop le");
    }

    static void ReadFull(Stream s, byte[] b, int n) { int o = 0; while (o < n) { int r = s.Read(b, o, n - o); if (r <= 0) throw new EndOfStreamException(); o += r; } }

    class CdEntry { public byte[] Raw; public string Name; }

    static List<CdEntry> ParseCd(byte[] cd)
    {
        var list = new List<CdEntry>(); int p = 0;
        while (p + 46 <= cd.Length && BitConverter.ToUInt32(cd, p) == 0x02014b50)
        {
            int nl = BitConverter.ToUInt16(cd, p + 28), el = BitConverter.ToUInt16(cd, p + 30), cl = BitConverter.ToUInt16(cd, p + 32);
            int total = 46 + nl + el + cl;
            var raw = new byte[total]; Array.Copy(cd, p, raw, 0, total);
            ushort flags = BitConverter.ToUInt16(cd, p + 8);
            var enc = (flags & 0x800) != 0 ? Encoding.UTF8 : Encoding.GetEncoding(437);
            list.Add(new CdEntry { Raw = raw, Name = enc.GetString(cd, p + 46, nl) });
            p += total;
        }
        return list;
    }

    static void W16(BinaryWriter w, int v) { w.Write((ushort)v); }

    static int Patch(string kra, string assets, string backup)
    {
        if (File.Exists(backup)) { Console.WriteLine("Da co ban va truoc, khoi phuc truoc khi va lai..."); Restore(kra, backup); }
        var files = new List<KeyValuePair<string, string>>();
        string root = Path.GetFullPath(assets).TrimEnd('\\') + "\\";
        foreach (var f in Directory.GetFiles(root, "*", SearchOption.AllDirectories))
            files.Add(new KeyValuePair<string, string>(f.Substring(root.Length).Replace('\\', '/'), f));
        if (files.Count == 0) throw new Exception("Khong co file de va trong " + assets);

        using (var fs = new FileStream(kra, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
        {
            var e = FindEocd(fs);
            if (e.CdOff + (long)e.CdSize != e.Pos) throw new Exception("Cau truc ZIP khong nhu mong doi");
            long origLen = fs.Length;
            var tail = new byte[origLen - e.CdOff];
            fs.Seek(e.CdOff, SeekOrigin.Begin); ReadFull(fs, tail, tail.Length);

            // 1. Ghi backup truoc
            using (var bw = new BinaryWriter(File.Create(backup)))
            {
                bw.Write(Encoding.ASCII.GetBytes("KRAVHBK1")); bw.Write((long)e.CdOff); bw.Write(origLen); bw.Write(tail.Length); bw.Write(tail);
            }

            var cd = new byte[e.CdSize]; Array.Copy(tail, 0, cd, 0, (int)e.CdSize);
            var entries = ParseCd(cd);
            var index = new Dictionary<string, int>(StringComparer.Ordinal);
            for (int i = 0; i < entries.Count; i++) index[entries[i].Name] = i;

            // 2. Cat file tai central directory va ghi entry moi
            fs.SetLength(e.CdOff); fs.Seek(e.CdOff, SeekOrigin.Begin);
            var w = new BinaryWriter(fs);
            ushort dosTime = 0, dosDate = (ushort)(((DateTime.Now.Year - 1980) << 9) | (DateTime.Now.Month << 5) | DateTime.Now.Day);
            int replaced = 0, added = 0;
            foreach (var kv in files)
            {
                byte[] data = File.ReadAllBytes(kv.Value);
                byte[] comp; using (var ms = new MemoryStream()) { using (var ds = new DeflateStream(ms, CompressionLevel.Optimal, true)) ds.Write(data, 0, data.Length); comp = ms.ToArray(); }
                ushort method = 8; if (comp.Length >= data.Length) { comp = data; method = 0; }
                uint crc = Crc32(data);
                byte[] name = Encoding.UTF8.GetBytes(kv.Key);
                bool utf8 = Encoding.UTF8.GetByteCount(kv.Key) != kv.Key.Length;
                long off = fs.Position; if (off > 0xFFFFFFFEL) throw new Exception("File qua lon (>4GB)");
                w.Write(0x04034b50u); W16(w, 20); W16(w, utf8 ? 0x800 : 0); W16(w, method); W16(w, dosTime); W16(w, dosDate);
                w.Write(crc); w.Write((uint)comp.Length); w.Write((uint)data.Length); W16(w, name.Length); W16(w, 0); w.Write(name); w.Write(comp);

                byte[] raw;
                int idx;
                if (index.TryGetValue(kv.Key, out idx))
                {
                    raw = entries[idx].Raw;
                    replaced++;
                }
                else
                {
                    raw = new byte[46 + name.Length];
                    BitConverter.GetBytes(0x02014b50u).CopyTo(raw, 0); BitConverter.GetBytes((ushort)20).CopyTo(raw, 4); BitConverter.GetBytes((ushort)20).CopyTo(raw, 6);
                    BitConverter.GetBytes((ushort)name.Length).CopyTo(raw, 28); Array.Copy(name, 0, raw, 46, name.Length);
                    entries.Add(new CdEntry { Raw = raw, Name = kv.Key }); idx = entries.Count - 1; index[kv.Key] = idx;
                    added++;
                }
                // cap nhat cac truong trong central directory entry
                BitConverter.GetBytes((ushort)(utf8 ? 0x800 : 0)).CopyTo(raw, 8);
                BitConverter.GetBytes(method).CopyTo(raw, 10);
                BitConverter.GetBytes(dosTime).CopyTo(raw, 12); BitConverter.GetBytes(dosDate).CopyTo(raw, 14);
                BitConverter.GetBytes(crc).CopyTo(raw, 16);
                BitConverter.GetBytes((uint)comp.Length).CopyTo(raw, 20); BitConverter.GetBytes((uint)data.Length).CopyTo(raw, 24);
                BitConverter.GetBytes((uint)off).CopyTo(raw, 42);
                // bo extra field cu (co the chua zip64/timestamp khong con dung)
                int nl = BitConverter.ToUInt16(raw, 28), el = BitConverter.ToUInt16(raw, 30), cl = BitConverter.ToUInt16(raw, 32);
                if (el != 0)
                {
                    var nr = new byte[46 + nl + cl]; Array.Copy(raw, 0, nr, 0, 46 + nl); Array.Copy(raw, 46 + nl + el, nr, 46 + nl, cl);
                    BitConverter.GetBytes((ushort)0).CopyTo(nr, 30); raw = nr;
                }
                entries[idx].Raw = raw;
                Console.WriteLine((method == 8 ? "  [deflate] " : "  [store]   ") + kv.Key);
            }

            // 3. Ghi central directory moi + EOCD
            long cdStart = fs.Position;
            foreach (var en in entries) w.Write(en.Raw);
            long cdEnd = fs.Position;
            if (entries.Count > 0xFFFE || cdEnd > 0xFFFFFFFEL) throw new Exception("Vuot gioi han ZIP thuong");
            var eo = (byte[])e.Raw.Clone();
            BitConverter.GetBytes((ushort)entries.Count).CopyTo(eo, 8); BitConverter.GetBytes((ushort)entries.Count).CopyTo(eo, 10);
            BitConverter.GetBytes((uint)(cdEnd - cdStart)).CopyTo(eo, 12); BitConverter.GetBytes((uint)cdStart).CopyTo(eo, 16);
            w.Write(eo); w.Flush(); fs.Flush(true);
            using (var bf = new FileStream(backup, FileMode.Append)) { bf.Write(BitConverter.GetBytes(fs.Length), 0, 8); }
            Console.WriteLine("Da va main.kra: thay " + replaced + ", them " + added + " file.");
        }
        return 0;
    }

    static int Restore(string kra, string backup)
    {
        if (!File.Exists(backup)) { Console.WriteLine("Khong co backup, main.kra van la ban goc."); return 0; }
        using (var br = new BinaryReader(File.OpenRead(backup)))
        {
            if (Encoding.ASCII.GetString(br.ReadBytes(8)) != "KRAVHBK1") throw new Exception("Backup khong hop le");
            long cdOff = br.ReadInt64(), origLen = br.ReadInt64(); int tl = br.ReadInt32(); byte[] tail = br.ReadBytes(tl);
            if (tail.Length != tl || cdOff + tl != origLen) throw new Exception("Backup bi hong");
            long patchedLen = br.BaseStream.Position + 8 <= br.BaseStream.Length ? br.ReadInt64() : -1;
            if (patchedLen > 0 && new FileInfo(kra).Length != patchedLen)
            {
                br.Close(); File.Delete(backup);
                Console.WriteLine("main.kra da bi thay doi (game cap nhat?) - bo qua khoi phuc.");
                return 0;
            }
            using (var fs = new FileStream(kra, FileMode.Open, FileAccess.ReadWrite, FileShare.None))
            {
                if (fs.Length < cdOff) throw new Exception("main.kra ngan hon du kien - co the game da cap nhat. Hay Verify integrity tren Steam.");
                fs.SetLength(cdOff); fs.Seek(cdOff, SeekOrigin.Begin); fs.Write(tail, 0, tail.Length); fs.Flush(true);
            }
        }
        File.Delete(backup);
        Console.WriteLine("Da khoi phuc main.kra ve ban goc.");
        return 0;
    }

    static int Main(string[] a)
    {
        try
        {
            if (a.Length == 4 && a[0] == "patch") return Patch(a[1], a[2], a[3]);
            if (a.Length == 3 && a[0] == "restore") return Restore(a[1], a[2]);
            Console.WriteLine("KraPatcher patch <main.kra> <assetsDir> <backup> | restore <main.kra> <backup>");
            return 2;
        }
        catch (Exception ex) { Console.Error.WriteLine("LOI: " + ex.Message); return 1; }
    }
}
