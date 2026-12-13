#!/bin/zsh
# double click in finder to install. looks for the game where macVC's installer
# does (find-game.sh), asks where it is otherwise.
cd "${0:A:h}"
source ./find-game.sh
APP=$(find_game)
if [[ -z $APP ]]; then
  APP=$(osascript -e 'POSIX path of (choose file of type {"app"} with prompt "Select Grand Theft Auto Vice City.app (made by macVC)")' 2>/dev/null)
  [[ -z $APP ]] && { echo "Cancelled."; exit 1; }
fi
./install.sh "$APP"
echo
read -k1 "?Press any key to close."
