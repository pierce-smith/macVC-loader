# sourced by the install / uninstall / safe mode / build / test scripts (zsh).
# finds the game app the way macVC's own quick-install.sh does: Grand Theft Auto
# Vice City.app (macVC's default output name), then macVC.app, then reVC.app, each in
# /Applications, ~/Applications and ~/Downloads (macVC's output folder); the Desktop
# (older loader default) last.

# is_game_app <path>: a Vice City app made by macVC (its binary and the game files)
is_game_app() {
  [[ -x $1/Contents/MacOS/macVC && -f $1/Contents/Resources/GameData/models/gta3.img ]]
}

# find_game: prints the first game app found, or nothing
find_game() {
  local name dir names=("Grand Theft Auto Vice City" macVC reVC)
  for name in $names; do
    for dir in /Applications "$HOME/Applications" "$HOME/Downloads"; do
      is_game_app "$dir/$name.app" && { print -r -- "$dir/$name.app"; return 0; }
    done
  done
  for name in $names; do
    is_game_app "$HOME/Desktop/$name.app" && { print -r -- "$HOME/Desktop/$name.app"; return 0; }
  done
  return 0
}
