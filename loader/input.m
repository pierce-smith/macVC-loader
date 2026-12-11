// keyboard and clipboard on macVC's native (AppKit) input layer.
//
// since 1.0.5244 macVC has no GLFW: AppKit hands every keyboard / mouse NSEvent to
// psInputEvent(kind, event) in src/skel/mac/mac.mm, which keeps its own down table and
// passes the key on to RsKeyboardEventHandler. a hook there sees each key before the
// game does, so the console, the Mods menu and plugins that eat keys can keep it away.
//
// keys keep GLFW's numbers (the loader API, macVCLoader.ini and CLEO already use them):
// the mac virtual key code is translated once, here. kind 0 is keyDown/keyUp, kind 1
// flagsChanged (modifier keys); everything else goes straight to the game.
#import <AppKit/AppKit.h>
#include "internal.h"

#define NKEYS 350
static uint8_t g_down[NKEYS]; // physical state, whether or not the game saw the key
static void (*o_InputEvent)(int, void *);

// kVK_* (Carbon Events.h) -> GLFW_KEY_*, the same table GLFW's cocoa backend used
static const int16_t g_mac2glfw[128] = {
    [0x00] = 'A', [0x01] = 'S', [0x02] = 'D', [0x03] = 'F', [0x04] = 'H', [0x05] = 'G', [0x06] = 'Z', [0x07] = 'X',
    [0x08] = 'C', [0x09] = 'V', [0x0A] = 161 /* section, ISO */, [0x0B] = 'B', [0x0C] = 'Q', [0x0D] = 'W',
    [0x0E] = 'E', [0x0F] = 'R', [0x10] = 'Y', [0x11] = 'T', [0x12] = '1', [0x13] = '2', [0x14] = '3', [0x15] = '4',
    [0x16] = '6', [0x17] = '5', [0x18] = '=', [0x19] = '9', [0x1A] = '7', [0x1B] = '-', [0x1C] = '8', [0x1D] = '0',
    [0x1E] = ']', [0x1F] = 'O', [0x20] = 'U', [0x21] = '[', [0x22] = 'I', [0x23] = 'P', [0x24] = 257 /* return */,
    [0x25] = 'L', [0x26] = 'J', [0x27] = '\'', [0x28] = 'K', [0x29] = ';', [0x2A] = '\\', [0x2B] = ',', [0x2C] = '/',
    [0x2D] = 'N', [0x2E] = 'M', [0x2F] = '.', [0x30] = 258 /* tab */, [0x31] = ' ', [0x32] = 96 /* grave */,
    [0x33] = 259 /* backspace */, [0x35] = 256 /* escape */, [0x36] = 347 /* right cmd */, [0x37] = 343 /* left cmd */,
    [0x38] = 340 /* left shift */, [0x39] = 280 /* caps lock */, [0x3A] = 342 /* left option */, [0x3B] = 341 /* left ctrl */,
    [0x3C] = 344 /* right shift */, [0x3D] = 346 /* right option */, [0x3E] = 345 /* right ctrl */,
    [0x40] = 306 /* F17 */, [0x41] = 330 /* kp . */, [0x43] = 332 /* kp * */, [0x45] = 334 /* kp + */,
    [0x47] = 282 /* kp clear = num lock */, [0x4B] = 331 /* kp / */, [0x4C] = 335 /* kp enter */, [0x4E] = 333 /* kp - */,
    [0x4F] = 307 /* F18 */, [0x50] = 308 /* F19 */, [0x51] = 336 /* kp = */, [0x52] = 320, [0x53] = 321, [0x54] = 322,
    [0x55] = 323, [0x56] = 324, [0x57] = 325, [0x58] = 326, [0x59] = 327, [0x5A] = 309 /* F20 */, [0x5B] = 328,
    [0x5C] = 329, [0x60] = 294 /* F5 */, [0x61] = 295, [0x62] = 296, [0x63] = 292 /* F3 */, [0x64] = 297 /* F8 */,
    [0x65] = 298, [0x67] = 300 /* F11 */, [0x69] = 302 /* F13 */, [0x6A] = 305 /* F16 */, [0x6B] = 303 /* F14 */,
    [0x6D] = 299 /* F10 */, [0x6E] = 348 /* menu */, [0x6F] = 301 /* F12 */, [0x71] = 304 /* F15 */,
    [0x72] = 260 /* help = insert */, [0x73] = 268 /* home */, [0x74] = 266 /* page up */, [0x75] = 261 /* fwd delete */,
    [0x76] = 293 /* F4 */, [0x77] = 269 /* end */, [0x78] = 291 /* F2 */, [0x79] = 267 /* page down */, [0x7A] = 290 /* F1 */,
    [0x7B] = 263 /* left */, [0x7C] = 262 /* right */, [0x7D] = 264 /* down */, [0x7E] = 265 /* up */,
};

static int mac_to_glfw(unsigned short code) { return code < 128 && g_mac2glfw[code] > 0 ? g_mac2glfw[code] : -1; }

static int glfw_mods(NSEventModifierFlags f) {
    return (f & NSEventModifierFlagShift ? 0x1 : 0) | (f & NSEventModifierFlagControl ? 0x2 : 0) |
           (f & NSEventModifierFlagOption ? 0x4 : 0) | (f & NSEventModifierFlagCommand ? 0x8 : 0);
}

// flagsChanged: is the modifier this event is about now down? (device-dependent bits from IOLLEvent.h)
static int modifier_down(unsigned short code, NSEventModifierFlags f) {
    switch (code) {
    case 0x38: return (f & 0x0002) != 0;   // left shift
    case 0x3C: return (f & 0x0004) != 0;   // right shift
    case 0x3B: return (f & 0x0001) != 0;   // left control
    case 0x3E: return (f & 0x2000) != 0;   // right control
    case 0x3A: return (f & 0x0020) != 0;   // left option
    case 0x3D: return (f & 0x0040) != 0;   // right option
    case 0x37: return (f & 0x0008) != 0;   // left command
    case 0x36: return (f & 0x0010) != 0;   // right command
    case 0x39: return (f & NSEventModifierFlagCapsLock) != 0;
    }
    return -1;
}

// 1 = the loader keeps this event from the game. releases always reach it (the game
// ignores a release of a key it never saw go down), so nothing can stick.
static int key_event(int kind, NSEvent *ev) {
    unsigned short code = ev.keyCode;
    int key = mac_to_glfw(code), down;
    if (kind == 0) down = ev.type == NSEventTypeKeyDown;
    else if ((down = modifier_down(code, ev.modifierFlags)) < 0) return 0;
    int action = !down ? 0 : (kind == 0 && ev.isARepeat) ? 2 : 1;
    int mods = glfw_mods(ev.modifierFlags);
    if (key > 0 && key < NKEYS) g_down[key] = (uint8_t)down;
    int eat = key > 0 && console_key(key, action, mods);
    // typed text: the game has no text input, so the console reads it from the event itself
    if (kind == 0 && down && console_is_open() && !(mods & (0x2 | 0x8))) {
        NSString *s = ev.characters;
        for (NSUInteger i = 0; i < s.length; i++) console_char([s characterAtIndex:i]);
        eat = 1;
    }
    return eat && action != 0;
}

static void h_InputEvent(int kind, void *event) {
    if ((kind == 0 || kind == 1) && event) {
        int eat;
        @autoreleasepool { eat = key_event(kind, (__bridge NSEvent *)event); }
        if (eat) return;
    }
    o_InputEvent(kind, event);
}

int input_key_down(int k) { return k > 0 && k < NKEYS ? g_down[k] : 0; }

// once a frame: with the window in the background the key-ups go to another app, so forget everything
void input_frame(void) {
    NSWindow *w = (__bridge NSWindow *)loader_game_window();
    if (w && !w.isKeyWindow) memset(g_down, 0, sizeof g_down);
}

void input_set_clipboard(const char *s) {
    @autoreleasepool {
        NSPasteboard *pb = NSPasteboard.generalPasteboard;
        [pb clearContents];
        [pb setString:@(s ? s : "") forType:NSPasteboardTypeString];
    }
}

// valid until the next call
const char *input_get_clipboard(void) {
    static char *buf;
    @autoreleasepool {
        NSString *s = [NSPasteboard.generalPasteboard stringForType:NSPasteboardTypeString];
        free(buf);
        buf = s ? strdup(s.UTF8String ?: "") : NULL;
    }
    return buf;
}

int input_init(void) {
    if (mvc_hook_sym("_Z12psInputEventiP7NSEvent", (void *)h_InputEvent, (void **)&o_InputEvent)) {
        mvc_log_error("[Loader] psInputEvent not found - keyboard input and console typing disabled");
        return 0;
    }
    return 1;
}
