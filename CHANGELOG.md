# changelog

## 1.1.0

- macVC 1.0.5244 and newer: macVC dropped GLFW for native AppKit + GameController input. keyboard,
  console typing, clipboard, mouse buttons and gamepads now come from macVC's own input layer
  (a hook on `psInputEvent`, `psGetGamepadState`, its controller slots). key numbers stay GLFW's, so
  plugins, keybinds and CLEO are unchanged
- the game's controller slot is found again (controller fallback and rumble to the game's controller)
- rumble goes to the game's own GCController instead of guessing it by name
- the DualSense gamecontrollerdb fix is gone: macVC no longer reads gamecontrollerdb.txt through GLFW
- CLEO: `CSprite2d::SetVertices` (Im2DVertex) found under macVC's Metal name
- scripts find the game like macVC's installer (`Grand Theft Auto Vice City.app`, `macVC.app`, `reVC.app`
  in Applications, ~/Applications, Downloads, then the Desktop): `find-game.sh`
- install.sh stops with a clear message on macVC builds older than 1.0.5244 (no native macOS input)

## 1.0

first release.

- plugin loader: native `.dylib` plugins from `GameData/plugins` and `GameData/scripts`, loaded through a stand-in `libmpg123.dylib` so the game binary is never patched
- ARM64 inline hooks, mid-function hooks with full register access, memory patches, pattern scanning, hook chaining between plugins
- plugin sdk: Options > Mods menu pages, save data next to the save file, text and fxt, sprites, 3d helpers, sound, gamepads and rumble, player/car/world helpers
- console with dev tools (`sym`, `mem`, `poke`, `watch`, `perf`, `find`, `copy`, hot reload) and reVC's hidden debug menu
- crash reports, safe mode, auto disabling a plugin that crashes on startup, plugin signing/quarantine warnings
- mod loader: file and gta3.img overlays, data file merging, readme lines, texture folders, texture packs, windows modloader.ini, live refresh
- limit adjuster and streaming memory fix
- cleo runner for windows `.cs` scripts with windows addresses mapped to macVC, and CLEO Redux style javascript
- startup movies and controller rumble, both of which macVC doesn't do
- bundled: Gasoline, GPS, More Gore
