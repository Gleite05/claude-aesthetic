# Vidro REAL atrás da janela do Claude.
# Uma janela-fantasma com o acrílico do Windows 11 (o desfoque dos menus do sistema) segue a janela do Claude,
# colada por baixo dela; o Claude fica semi-transparente, e o que se vê através dele é o desktop
# desfocado AO VIVO (wallpaper, janelas por trás, tudo).
#   vidro.ps1                         liga: 84% opaco quando usas o Claude, 66% quando estás noutra janela
#                                     (no modo claro do Windows, 72% e 55%)
#   vidro.ps1 -Alpha 200 -AlphaFundo 160   afinar os dois (mais baixo = mais vidro)
#   vidro.ps1 -Parar          desliga e põe o Claude opaco outra vez
param(
  [ValidateRange(120, 254)][int]$Alpha = 215,
  [ValidateRange(120, 254)][int]$AlphaFundo = 170,
  [switch]$Parar
)

Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing @'
using System;
using System.Diagnostics;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

public class Vidro : Form {
  public delegate void WinEventProc(IntPtr hook, uint ev, IntPtr hwnd, int idObject, int idChild, uint thread, uint time);
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [StructLayout(LayoutKind.Sequential)] struct MARGINS { public int l, r, t, b; }

  [DllImport("dwmapi.dll")] static extern int DwmExtendFrameIntoClientArea(IntPtr h, ref MARGINS m);
  [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] static extern IntPtr SetWinEventHook(uint min, uint max, IntPtr mod, WinEventProc proc, uint pid, uint tid, uint flags);
  [DllImport("user32.dll")] static extern bool UnhookWinEvent(IntPtr h);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint cmd);
  [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW")] static extern IntPtr GetLong(IntPtr h, int i);
  [DllImport("user32.dll", EntryPoint = "SetWindowLongPtrW")] static extern IntPtr SetLong(IntPtr h, int i, IntPtr v);
  [DllImport("user32.dll")] static extern bool SetLayeredWindowAttributes(IntPtr h, uint key, byte a, uint flags);
  [DllImport("user32.dll")] static extern bool GetLayeredWindowAttributes(IntPtr h, out uint key, out byte a, out uint flags);
  [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int attr, out RECT r, int size);
  [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int attr, ref int v, int size);
  [DllImport("wtsapi32.dll")] static extern bool WTSRegisterSessionNotification(IntPtr h, int flags);
  [DllImport("wtsapi32.dll")] static extern bool WTSUnRegisterSessionNotification(IntPtr h);
  [DllImport("user32.dll")] static extern IntPtr RegisterPowerSettingNotification(IntPtr h, ref Guid g, int flags);
  [DllImport("user32.dll")] static extern bool UnregisterPowerSettingNotification(IntPtr h);

  const int GWL_EXSTYLE = -20;
  const long WS_EX_LAYERED = 0x80000;
  const uint SWP_NOACTIVATE = 0x10, SWP_SHOWWINDOW = 0x40, SWP_NOOWNERZORDER = 0x200, SWP_HIDEWINDOW = 0x80;
  const uint SWP_NOMOVE = 0x2, SWP_NOSIZE = 0x1, SWP_NOZORDER = 0x4, SWP_FRAMECHANGED = 0x20;

  readonly byte active, idle;   // opacidade com o Claude em foco / noutra janela
  int current = -1;             // a que está aplicada agora (desliza até à pretendida)
  readonly System.Windows.Forms.Timer fade = new System.Windows.Forms.Timer();
  readonly EventWaitHandle stop;
  IntPtr target = IntPtr.Zero;
  readonly WinEventProc proc;
  IntPtr hookFg = IntPtr.Zero, hookTarget = IntPtr.Zero;
  int corner = -1;
  readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer();
  // O Windows às vezes perde o acrílico de uma janela que nunca está ativa (ecrã de bloqueio, pedido do UAC,
  // ecrã a desligar, troca de monitor): fica preto e o Claude parece opaco. Nesses momentos a janela é
  // recriada do zero, que é o que repõe o desfoque.
  readonly System.Windows.Forms.Timer heal = new System.Windows.Forms.Timer();
  IntPtr hookDesk = IntPtr.Zero, powerReg = IntPtr.Zero;
  bool started;
  int display = -1;             // último estado do ecrã visto (0 desligado, 1 ligado, 2 escurecido)
  DateTime lastHeal = DateTime.MinValue;
  static Guid DisplayState = new Guid("6FE69556-704A-47A0-8F24-C28D936FDA47");

  public Vidro(byte active, byte idle, EventWaitHandle stop) {
    this.active = active;
    this.idle = idle;
    fade.Interval = 15;
    fade.Tick += delegate { Fade(); };
    heal.Interval = 1500; // deixar o DWM assentar antes de recriar
    heal.Tick += delegate { heal.Stop(); lastHeal = DateTime.Now; if (!IsDisposed) RecreateHandle(); };
    this.stop = stop;
    proc = OnWinEvent;
    FormBorderStyle = FormBorderStyle.None;
    ShowInTaskbar = false;
    StartPosition = FormStartPosition.Manual;
    BackColor = Color.Black;
    Bounds = new Rectangle(-32000, -32000, 10, 10);
    Text = "Vidro do Claude";
  }

  protected override CreateParams CreateParams {
    get {
      CreateParams cp = base.CreateParams;
      cp.ExStyle |= 0x80 | 0x08000000 | 0x20; // tool window, never activates, click-through
      return cp;
    }
  }

  protected override bool ShowWithoutActivation { get { return true; } }

  protected override void OnPaintBackground(PaintEventArgs e) { e.Graphics.Clear(Color.Black); }

  // A janela nunca fica ativa; dizer-lhe sempre que está, senão o acrílico passa a uma cor lisa.
  // E quando o Windows muda entre claro e escuro, o acrílico muda com ele.
  protected override void WndProc(ref Message msg) {
    if (msg.Msg == 0x86) msg.WParam = (IntPtr)1;
    if (msg.Msg == 0x1A && msg.LParam != IntPtr.Zero && Marshal.PtrToStringUni(msg.LParam) == "ImmersiveColorSet") ApplyMode(false);
    if (msg.Msg == 0x2B1) { int w = msg.WParam.ToInt32(); if (w == 1 || w == 3 || w == 8) Heal(); }   // sessão ligada / desbloqueada
    if (msg.Msg == 0x31E || msg.Msg == 0x7E) Heal();                                                 // DWM reiniciou / monitores mudaram
    if (msg.Msg == 0x218) {
      int w = msg.WParam.ToInt32();
      if (w == 0x7 || w == 0x12) Heal();                                                              // voltou da suspensão
      if (w == 0x8013 && msg.LParam != IntPtr.Zero) {                                                 // ecrã voltou a ligar
        // O Windows manda o estado atual logo ao registar: só conta a passagem de desligado/escurecido a ligado.
        int d = Marshal.ReadInt32(msg.LParam, 20);
        if (d == 1 && display != -1 && display != 1) Heal();
        display = d;
      }
    }
    base.WndProc(ref msg);
  }

  static bool WindowsIsLight() {
    try {
      using (RegistryKey k = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize")) {
        object v = k == null ? null : k.GetValue("AppsUseLightTheme");
        return v is int && (int)v == 1;
      }
    } catch { return false; }
  }

  int mode = -1; // 0 escuro, 1 claro
  int beats;

  // Acrílico escuro ou claro, como as apps do Windows.
  void ApplyMode(bool force) {
    int want = WindowsIsLight() ? 1 : 0;
    if (!force && want == mode) return;
    mode = want;
    int dark = want == 1 ? 0 : 1;
    DwmSetWindowAttribute(Handle, 20, ref dark, 4);
    int backdrop = 3;
    DwmSetWindowAttribute(Handle, 38, ref backdrop, 4);
    SendMessage(Handle, 0x86, (IntPtr)1, IntPtr.Zero);
    if (!force && target != IntPtr.Zero && IsWindow(target)) fade.Start(); // a opacidade acompanha o modo
  }

  // Nunca mais de uma recriação a cada 10 s: uma janela nova recebe avisos ao nascer e não pode entrar em ciclo.
  void Heal() {
    if ((DateTime.Now - lastHeal).TotalSeconds < 10) return;
    heal.Stop(); heal.Start();
  }

  protected override void OnHandleDestroyed(EventArgs e) {
    WTSUnRegisterSessionNotification(Handle);
    if (powerReg != IntPtr.Zero) { UnregisterPowerSettingNotification(powerReg); powerReg = IntPtr.Zero; }
    base.OnHandleDestroyed(e);
  }

  protected override void OnHandleCreated(EventArgs e) {
    base.OnHandleCreated(e);
    // Acrílico do Windows 11 (DWMSBT_TRANSIENTWINDOW) em toda a janela, em modo escuro. O fundo preto do GDI
    // fica transparente com a moldura estendida, e o desfoque do sistema aparece por trás.
    MARGINS m = new MARGINS();
    m.l = m.r = m.t = m.b = -1;
    DwmExtendFrameIntoClientArea(Handle, ref m);
    ApplyMode(true);
    corner = -1;
    WTSRegisterSessionNotification(Handle, 0);
    powerReg = RegisterPowerSettingNotification(Handle, ref DisplayState, 0);
    if (started) { Sync(); return; } // recriada pelo Heal: o resto já está montado
    started = true;

    hookFg = SetWinEventHook(3, 3, IntPtr.Zero, proc, 0, 0, 0); // foreground mudou: refazer a ordem
    hookDesk = SetWinEventHook(0x20, 0x20, IntPtr.Zero, proc, 0, 0, 0); // troca de ambiente (UAC, bloqueio)
    timer.Interval = 250;
    timer.Tick += delegate {
      if (stop.WaitOne(0)) { Close(); return; }
      if (++beats % 8 == 0) ApplyMode(false); // rede de segurança, caso a mensagem do Windows não chegue
      Sync();
    };
    timer.Start();
    Sync();
  }

  void OnWinEvent(IntPtr hook, uint ev, IntPtr hwnd, int idObject, int idChild, uint thread, uint time) {
    if (ev == 0x20) { Heal(); return; }
    if (ev == 3 || (hwnd == target && idObject == 0)) Sync();
  }

  IntPtr FindClaude() {
    uint[] pids = Array.ConvertAll(Process.GetProcessesByName("claude"), delegate (Process x) { return (uint)x.Id; });
    IntPtr best = IntPtr.Zero;
    long bestArea = 0;
    EnumWindows(delegate (IntPtr h, IntPtr l) {
      if (!IsWindowVisible(h) || GetWindow(h, 4) != IntPtr.Zero) return true;
      uint pid;
      GetWindowThreadProcessId(h, out pid);
      if (Array.IndexOf(pids, pid) < 0) return true;
      StringBuilder sb = new StringBuilder(256);
      GetWindowText(h, sb, 256);
      if (sb.Length == 0) return true;
      RECT r;
      GetWindowRect(h, out r);
      long area = (long)(r.R - r.L) * (r.B - r.T);
      if (area > bestArea) { bestArea = area; best = h; }
      return true;
    }, IntPtr.Zero);
    return best;
  }

  void Attach(IntPtr h) {
    if (hookTarget != IntPtr.Zero) { UnhookWinEvent(hookTarget); hookTarget = IntPtr.Zero; }
    target = h;
    corner = -1;
    current = -1;
    if (h == IntPtr.Zero) return;
    uint pid;
    GetWindowThreadProcessId(h, out pid);
    hookTarget = SetWinEventHook(0x8000, 0x800B, IntPtr.Zero, proc, pid, 0, 0); // mostrar/esconder/mover/reordenar
  }

  bool IsClaudeInFront() {
    IntPtr fg = GetForegroundWindow();
    if (fg == target) return true;
    uint a, b;
    GetWindowThreadProcessId(fg, out a);
    GetWindowThreadProcessId(target, out b);
    return a != 0 && a == b; // menus e janelas do próprio Claude contam como foco
  }

  // No modo claro o vidro branco tapa mais, por isso fica mais transparente para o desfoque se ver.
  int Wanted() {
    int a = IsClaudeInFront() ? active : idle;
    return mode == 1 ? Math.Max(120, a - 30) : a;
  }

  void Apply(int a) {
    long ex = GetLong(target, GWL_EXSTYLE).ToInt64();
    if ((ex & WS_EX_LAYERED) == 0) SetLong(target, GWL_EXSTYLE, new IntPtr(ex | WS_EX_LAYERED));
    SetLayeredWindowAttributes(target, 0, (byte)a, 2);
    current = a;
  }

  void EnsureAlpha() {
    long ex = GetLong(target, GWL_EXSTYLE).ToInt64();
    uint key, flags;
    byte a;
    bool lost = (ex & WS_EX_LAYERED) == 0 || !GetLayeredWindowAttributes(target, out key, out a, out flags);
    if (lost || current < 0) { Apply(Wanted()); return; }  // a app reiniciou ou é a primeira vez: sem animação
    if (current != Wanted()) fade.Start();
  }

  void Fade() {
    if (target == IntPtr.Zero || !IsWindow(target)) { fade.Stop(); return; }
    int want = Wanted();
    int step = Math.Sign(want - current) * Math.Min(4, Math.Abs(want - current));
    if (step == 0) { fade.Stop(); return; }
    Apply(current + step);
  }

  bool syncing;
  void Sync() {
    if (syncing) return;
    syncing = true;
    try {
      if (target == IntPtr.Zero || !IsWindow(target)) Attach(FindClaude());
      if (target == IntPtr.Zero || IsIconic(target) || !IsWindowVisible(target)) {
        SetWindowPos(Handle, IntPtr.Zero, 0, 0, 0, 0, SWP_HIDEWINDOW | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE);
        return;
      }
      EnsureAlpha();
      int want = IsZoomed(target) ? 1 : 2; // maximizada: cantos retos; senão redondos como o Windows 11
      if (want != corner) { corner = want; DwmSetWindowAttribute(Handle, 33, ref want, 4); }
      RECT r;
      if (DwmGetWindowAttribute(target, 9, out r, Marshal.SizeOf(typeof(RECT))) != 0) GetWindowRect(target, out r);
      SetWindowPos(Handle, target, r.L, r.T, r.R - r.L, r.B - r.T, SWP_NOACTIVATE | SWP_SHOWWINDOW | SWP_NOOWNERZORDER);
    } finally { syncing = false; }
  }

  protected override void OnFormClosed(FormClosedEventArgs e) {
    timer.Stop();
    fade.Stop();
    heal.Stop();
    if (hookDesk != IntPtr.Zero) UnhookWinEvent(hookDesk);
    if (hookFg != IntPtr.Zero) UnhookWinEvent(hookFg);
    if (hookTarget != IntPtr.Zero) UnhookWinEvent(hookTarget);
    if (target != IntPtr.Zero && IsWindow(target)) Opaque(target);
    base.OnFormClosed(e);
  }

  public static void Opaque(IntPtr h) {
    long ex = GetLong(h, GWL_EXSTYLE).ToInt64();
    SetLayeredWindowAttributes(h, 0, 255, 2);
    SetLong(h, GWL_EXSTYLE, new IntPtr(ex & ~WS_EX_LAYERED));
    SetWindowPos(h, IntPtr.Zero, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED);
  }

  public static void Run(int active, int idle) {
    SetProcessDPIAware();
    bool created;
    EventWaitHandle stop = new EventWaitHandle(false, EventResetMode.ManualReset, "Local\\VidroDoClaude", out created);
    if (!created) { stop.Set(); Thread.Sleep(800); stop.Reset(); } // substitui uma instância antiga
    Application.EnableVisualStyles();
    Application.Run(new Vidro((byte)active, (byte)idle, stop));
  }

  public static void StopAll() {
    SetProcessDPIAware();
    EventWaitHandle stop;
    if (EventWaitHandle.TryOpenExisting("Local\\VidroDoClaude", out stop)) { stop.Set(); Thread.Sleep(800); stop.Reset(); }
    Vidro probe = new Vidro(255, 255, null);
    IntPtr h = probe.FindClaude();
    if (h != IntPtr.Zero) Opaque(h);
  }
}
'@

if ($Parar) { [Vidro]::StopAll(); 'Vidro desligado, Claude opaco.'; return }
[Vidro]::Run($Alpha, $AlphaFundo)
