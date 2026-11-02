/* mvctl: drive a running MagicaVoxel (Wine) window via its console.
 * Messages are posted to the window; no global keyboard/mouse injection.
 *   mvctl find                 -> print window handle + client size
 *   mvctl cmd "<command>"      -> F1 (focus console), type command, Enter
 *   mvctl key <vk-hex> [mods]  -> post one key (mods: c=ctrl s=shift)
 *   mvctl title                -> print window title
 */
#include <windows.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

static HWND g_found;
static BOOL CALLBACK enum_cb(HWND h, LPARAM lp) {
    char title[256]; char cls[256];
    GetWindowTextA(h, title, sizeof title);
    GetClassNameA(h, cls, sizeof cls);
    if ((strstr(title, "MagicaVoxel") || strstr(cls, "MagicaVoxel")) && IsWindowVisible(h)) { g_found = h; return FALSE; }
    return TRUE;
}
static HWND find_mv(void) {
    g_found = NULL; EnumWindows(enum_cb, 0);
    if (!g_found) { /* also search inside a wine virtual desktop */
        HWND d = GetDesktopWindow(); HWND c = GetWindow(d, GW_CHILD);
        while (c) { char t[256]; GetWindowTextA(c, t, sizeof t); if (strstr(t, "MagicaVoxel")) { g_found = c; break; } c = GetWindow(c, GW_HWNDNEXT); }
    }
    return g_found;
}
static void post_key(HWND h, UINT vk, int down) {
    UINT sc = MapVirtualKeyA(vk, 0);
    LPARAM lp = 1 | (sc << 16) | (down ? 0 : (0xC0000000));
    PostMessageA(h, down ? WM_KEYDOWN : WM_KEYUP, vk, lp);
}
static void tap(HWND h, UINT vk) { post_key(h, vk, 1); Sleep(15); post_key(h, vk, 0); Sleep(15); }


static void si_key(WORD vk, WORD scan, DWORD flags) {
    INPUT in; ZeroMemory(&in, sizeof in); in.type = INPUT_KEYBOARD;
    in.ki.wVk = vk; in.ki.wScan = scan ? scan : (WORD)MapVirtualKeyA(vk, 0); in.ki.dwFlags = flags;
    SendInput(1, &in, sizeof in);
}
static void si_tap(WORD vk) { si_key(vk, 0, 0); Sleep(25); si_key(vk, 0, KEYEVENTF_KEYUP); Sleep(25); }
static void si_text(const char *s) {
    for (; *s; ++s) {
        SHORT r = VkKeyScanA(*s);
        if (r != -1) {
            BYTE vk = LOBYTE(r), sh = HIBYTE(r);
            if (sh & 1) si_key(VK_SHIFT, 0, 0);
            si_key(vk, 0, 0); Sleep(8); si_key(vk, 0, KEYEVENTF_KEYUP);
            if (sh & 1) si_key(VK_SHIFT, 0, KEYEVENTF_KEYUP);
        } else {
            si_key(0, (WORD)(unsigned char)*s, KEYEVENTF_UNICODE); si_key(0, (WORD)(unsigned char)*s, KEYEVENTF_UNICODE | KEYEVENTF_KEYUP);
        }
        Sleep(10);
    }
}
static void si_click(HWND h, int x, int y) {
    POINT p = {x, y}; ClientToScreen(h, &p); SetCursorPos(p.x, p.y); Sleep(40);
    INPUT in; ZeroMemory(&in, sizeof in); in.type = INPUT_MOUSE;
    in.mi.dwFlags = MOUSEEVENTF_LEFTDOWN; SendInput(1, &in, sizeof in); Sleep(40);
    in.mi.dwFlags = MOUSEEVENTF_LEFTUP; SendInput(1, &in, sizeof in); Sleep(40);
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "usage: mvctl find|title|cmd <text>|key <vk> [cs]\n"); return 2; }
    HWND h = find_mv();
    if (!h) { fprintf(stderr, "MagicaVoxel window not found\n"); return 3; }
    if (!strcmp(argv[1], "find")) {
        RECT r; GetClientRect(h, &r);
        printf("%p %ld %ld\n", (void*)h, r.right - r.left, r.bottom - r.top); return 0;
    }
    if (!strcmp(argv[1], "title")) { char t[512]; GetWindowTextA(h, t, sizeof t); printf("%s\n", t); return 0; }
    if (!strcmp(argv[1], "cmd") && argc >= 3) {
        tap(h, VK_F1); Sleep(120);
        for (const char *p = argv[2]; *p; ++p) { PostMessageA(h, WM_CHAR, (unsigned char)*p, 1); Sleep(4); }
        Sleep(60); tap(h, VK_RETURN); Sleep(60);
        return 0;
    }
    if (!strcmp(argv[1], "key") && argc >= 3) {
        UINT vk = (UINT)strtoul(argv[2], NULL, 16);
        const char *m = argc >= 4 ? argv[3] : "";
        if (strchr(m, 'c')) post_key(h, VK_CONTROL, 1);
        if (strchr(m, 's')) post_key(h, VK_SHIFT, 1);
        tap(h, vk);
        if (strchr(m, 's')) post_key(h, VK_SHIFT, 0);
        if (strchr(m, 'c')) post_key(h, VK_CONTROL, 0);
        return 0;
    }
    if (!strcmp(argv[1], "size") && argc >= 4) {
        RECT wr, cr; GetWindowRect(h, &wr); GetClientRect(h, &cr);
        int bw = (wr.right - wr.left) - cr.right, bh = (wr.bottom - wr.top) - cr.bottom;
        SetWindowPos(h, NULL, 0, 0, atoi(argv[2]) + bw, atoi(argv[3]) + bh, SWP_NOZORDER | SWP_NOMOVE);
        return 0;
    }
    if (!strcmp(argv[1], "click") && argc >= 4) {
        LPARAM lp = MAKELPARAM(atoi(argv[2]), atoi(argv[3]));
        PostMessageA(h, WM_MOUSEMOVE, 0, lp); Sleep(30);
        PostMessageA(h, WM_LBUTTONDOWN, MK_LBUTTON, lp); Sleep(40);
        PostMessageA(h, WM_LBUTTONUP, 0, lp); Sleep(30);
        return 0;
    }
    if (!strcmp(argv[1], "type") && argc >= 3) {
        for (const char *p = argv[2]; *p; ++p) { PostMessageA(h, WM_CHAR, (unsigned char)*p, 1); Sleep(4); }
        return 0;
    }
    if (!strcmp(argv[1], "scmd") && argc >= 3) {
        SetForegroundWindow(h); Sleep(80);
        si_tap(VK_ESCAPE); Sleep(60);
        si_tap(VK_F1); Sleep(150); si_text(argv[2]); Sleep(80); si_tap(VK_RETURN); Sleep(120);
        si_tap(VK_ESCAPE); Sleep(60);
        return 0;
    }
    if (!strcmp(argv[1], "stype") && argc >= 3) { SetForegroundWindow(h); Sleep(80); si_text(argv[2]); return 0; }
    if (!strcmp(argv[1], "skey") && argc >= 3) { SetForegroundWindow(h); Sleep(80); si_tap((WORD)strtoul(argv[2], NULL, 16)); return 0; }
    if (!strcmp(argv[1], "sclick") && argc >= 4) { SetForegroundWindow(h); Sleep(80); si_click(h, atoi(argv[2]), atoi(argv[3])); return 0; }
    if (!strcmp(argv[1], "info")) {
        HWND fg = GetForegroundWindow(); char c[128]; GetClassNameA(h, c, sizeof c);
        printf("mv=%p class=%s fg=%p setfg=%d\n", (void*)h, c, (void*)fg, SetForegroundWindow(h));
        printf("fg_after=%p active=%p\n", (void*)GetForegroundWindow(), (void*)GetActiveWindow());
        HWND ch = GetWindow(h, GW_CHILD); while (ch) { GetClassNameA(ch, c, sizeof c); printf(" child %p %s\n", (void*)ch, c); ch = GetWindow(ch, GW_HWNDNEXT); }
        return 0;
    }
    if (!strcmp(argv[1], "shot") && argc >= 3) {
        RECT r; GetClientRect(h, &r); int w = r.right, ht = r.bottom;
        HDC src = GetDC(h), mem = CreateCompatibleDC(src);
        BITMAPINFO bi; ZeroMemory(&bi, sizeof bi);
        bi.bmiHeader.biSize = sizeof bi.bmiHeader; bi.bmiHeader.biWidth = w; bi.bmiHeader.biHeight = ht;
        bi.bmiHeader.biPlanes = 1; bi.bmiHeader.biBitCount = 24; bi.bmiHeader.biCompression = BI_RGB;
        void *bits; HBITMAP bmp = CreateDIBSection(src, &bi, DIB_RGB_COLORS, &bits, NULL, 0);
        HGDIOBJ old = SelectObject(mem, bmp);
        if (!PrintWindow(h, mem, 2)) BitBlt(mem, 0, 0, w, ht, src, 0, 0, SRCCOPY);
        GdiFlush();
        int stride = ((w * 3 + 3) & ~3);
        BITMAPFILEHEADER fh; ZeroMemory(&fh, sizeof fh);
        fh.bfType = 0x4D42; fh.bfOffBits = sizeof fh + sizeof bi.bmiHeader; fh.bfSize = fh.bfOffBits + stride * ht;
        FILE *f = fopen(argv[2], "wb"); if (!f) return 4;
        fwrite(&fh, sizeof fh, 1, f); fwrite(&bi.bmiHeader, sizeof bi.bmiHeader, 1, f); fwrite(bits, stride * ht, 1, f); fclose(f);
        SelectObject(mem, old); DeleteObject(bmp); DeleteDC(mem); ReleaseDC(h, src);
        printf("%d %d\n", w, ht); return 0;
    }
    if (!strcmp(argv[1], "focus")) { SetForegroundWindow(h); SetFocus(h); return 0; }
    fprintf(stderr, "bad args\n"); return 2;
}
