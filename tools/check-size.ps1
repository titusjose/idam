# An independent count, to compare with the scanner: opens every file (attributes only) and asks for its
# real space on disk and its number of names. Slow on purpose. Changes nothing. Prints JSON.
param([Parameter(Mandatory)][string[]]$Folder)
Add-Type -TypeDefinition @"
using System; using System.IO; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Threading.Tasks;
public static class Count {
  [StructLayout(LayoutKind.Sequential, Pack = 4)] struct Info { public uint attr; public long a, b, c; public uint vol, sizeHi, sizeLo, links, idHi, idLo; }
  [StructLayout(LayoutKind.Sequential, Pack = 4, CharSet = CharSet.Unicode)] struct Find { public uint attr; public long a, b, c; public uint hi, lo, tag, r1; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string name; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)] public string alt; }
  [DllImport("kernel32", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateFileW(string p, uint a, uint s, IntPtr z, uint h, uint f, IntPtr t);
  [DllImport("kernel32")] static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32")] static extern bool GetFileInformationByHandle(IntPtr h, out Info i);
  [StructLayout(LayoutKind.Sequential)] struct Std { public long alloc, end; public uint links; public byte gone, dir; }
  [DllImport("kernel32")] static extern bool GetFileInformationByHandleEx(IntPtr h, int k, out Std s, uint n);
  [DllImport("kernel32", CharSet = CharSet.Unicode, SetLastError = true)] static extern uint GetCompressedFileSizeW(string p, out uint hi);
  [DllImport("kernel32", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr FindFirstFileExW(string p, int lvl, out Find f, int op, IntPtr z, int fl);
  [DllImport("kernel32", CharSet = CharSet.Unicode)] static extern bool FindNextFileW(IntPtr h, out Find f);
  [DllImport("kernel32")] static extern bool FindClose(IntPtr h);
  static void Walk(string dir, List<string> files, List<string> dirs, ref long denied) {
    var todo = new Stack<string>(); todo.Push(dir);
    while (todo.Count > 0) { string d = todo.Pop(); dirs.Add(d); Find f; IntPtr h = FindFirstFileExW(@"\\?\" + d + @"\*", 1, out f, 0, IntPtr.Zero, 2);
      if (h == new IntPtr(-1)) { denied++; continue; }
      do { if (f.name == "." || f.name == "..") continue; bool link = (f.attr & 0x400) != 0 && (f.tag & 0x20000000) != 0;
        if (link) continue; if ((f.attr & 16) != 0) todo.Push(d + "\\" + f.name); else files.Add(d + "\\" + f.name); } while (FindNextFileW(h, out f)); FindClose(h); } }
  public static string Run(string dir) {
    var files = new List<string>(); var dirs = new List<string>(); long denied = 0; Walk(dir, files, dirs, ref denied);
    var seen = new HashSet<ulong>(); long bytes = 0, unique = 0, closed = 0, extra = 0; object gate = new object();
    Parallel.ForEach(files, new ParallelOptions { MaxDegreeOfParallelism = 4 }, p => {
      uint hi, lo = GetCompressedFileSizeW(@"\\?\" + p, out hi); long size = lo == 0xFFFFFFFF && hi == 0 ? -1 : ((long)hi << 32) | lo;
      Info i = new Info(); IntPtr h = CreateFileW(@"\\?\" + p, 0, 7, IntPtr.Zero, 3, 0x02200000, IntPtr.Zero); Std st = new Std(); bool ok = h != new IntPtr(-1) && GetFileInformationByHandle(h, out i) && GetFileInformationByHandleEx(h, 1, out st, 24); if (ok && (i.attr & 0xE00) == 0 && st.alloc > 0) size = st.alloc; if (size < 1024) size = 0; if (h != new IntPtr(-1)) CloseHandle(h);
      lock (gate) { if (size < 0 || !ok) { closed++; if (size > 0) bytes += size; return; } if (i.links > 1 && !seen.Add(((ulong)i.idHi << 32) | i.idLo)) { extra++; return; } unique++; bytes += size; } });
    long lists = 0; foreach (var d in dirs) { Std st; IntPtr h = CreateFileW(@"\\?\" + d, 1, 7, IntPtr.Zero, 3, 0x02200000, IntPtr.Zero); if (h != new IntPtr(-1)) { if (GetFileInformationByHandleEx(h, 1, out st, 24)) lists += st.alloc; CloseHandle(h); } }
    return "{\"folder\":\"" + dir.Replace("\\", "\\\\") + "\",\"bytes\":" + (bytes + lists) + ",\"folderLists\":" + lists + ",\"files\":" + unique + ",\"again\":" + extra + ",\"folders\":" + dirs.Count + ",\"denied\":" + denied + ",\"couldNotOpen\":" + closed + "}"; } }
"@
foreach ($f in $Folder) { [Count]::Run($f) }
