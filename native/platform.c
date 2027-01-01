#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <limits.h>
bool graphite_reduce_motion(void) {
    BOOL enabled = TRUE;
    /* If Windows cannot report the setting, prefer instant motion rather than
       surprising a potentially motion-sensitive user. */
    if (!SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &enabled, 0)) return true;
    return !enabled;
}
bool graphite_copy_text(const uint8_t *bytes, size_t length) {
    if (!bytes || length == 0 || length > (size_t)INT_MAX) return false;
    int count = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)bytes, (int)length, NULL, 0);
    if (count <= 0 || count == INT_MAX) return false;
    HGLOBAL mem = GlobalAlloc(GMEM_MOVEABLE, ((size_t)count + 1) * sizeof(wchar_t));
    if (!mem) return false;
    wchar_t *dst = GlobalLock(mem);
    if (!dst) { GlobalFree(mem); return false; }
    int converted = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)bytes, (int)length, dst, count);
    if (converted == count) dst[count] = L'\0';
    GlobalUnlock(mem);
    HWND owner = GetActiveWindow();
    if (!owner) owner = GetForegroundWindow();
    DWORD owner_pid = 0;
    if (owner) (void)GetWindowThreadProcessId(owner, &owner_pid);
    if (converted != count || !owner || owner_pid != GetCurrentProcessId()) { GlobalFree(mem); return false; }
    /* An explicitly requested copy can race another process briefly reading the clipboard. */
    bool opened = false;
    for (unsigned attempt = 0; attempt < 8; ++attempt) {
        if (OpenClipboard(owner)) { opened = true; break; }
        Sleep(8);
    }
    if (!opened) { GlobalFree(mem); return false; }
    bool ok = EmptyClipboard() && SetClipboardData(CF_UNICODETEXT, mem) != NULL;
    CloseClipboard();
    if (!ok) GlobalFree(mem);
    return ok;
}
#else
bool graphite_reduce_motion(void) { return false; }
bool graphite_copy_text(const uint8_t *bytes, size_t length) { (void)bytes; (void)length; return false; }
#endif
