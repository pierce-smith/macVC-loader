#!/bin/zsh
# double click to start macVC with no plugins (the console still works).
cd "${0:A:h}"
source ./find-game.sh
APP=${1:-$(find_game)}
[[ -n $APP ]] && { open --env MVC_SAFE_MODE=1 "$APP"; exit 0; }
echo "Grand Theft Auto Vice City.app (or macVC.app) not found in Applications, Downloads or on the Desktop."
