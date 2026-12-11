-- macVC Plugin Loader installer: double-click, or drop the game app (Grand Theft Auto Vice City.app) onto it.
on run
	set appPath to my findMacVC()
	if appPath is "" then
		set appPath to POSIX path of (choose file of type {"app"} with prompt "Select Grand Theft Auto Vice City.app (made by macVC)" default location (path to desktop folder))
	end if
	my manage(appPath)
end run

on open droppedItems
	repeat with anItem in droppedItems
		my manage(POSIX path of anItem)
	end repeat
end open

on findMacVC()
	-- the same places as find-game.sh (macVC's own installer order, then the Desktop)
	set here to POSIX path of (path to me)
	set root to do shell script "dirname " & quoted form of here
	try
		return do shell script "cd " & quoted form of root & " && /bin/zsh -c 'source ./find-game.sh && find_game'"
	on error
		return ""
	end try
end findMacVC

on manage(appPath)
	set here to POSIX path of (path to me)
	set root to do shell script "dirname " & quoted form of here
	set status to do shell script "cd " & quoted form of root & " && v=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' " & quoted form of (appPath & "/Contents/Info.plist") & " 2>/dev/null); if build/mvc-patch check " & quoted form of (appPath & "/Contents/MacOS/macVC") & " @executable_path/../Frameworks/macVCLoader.dylib; then echo \"macVC $v - plugin loader is installed.\"; else echo \"macVC $v - plugin loader is NOT installed (new install, or macVC was updated).\"; fi"
	set choice to button returned of (display dialog status & return & return & appPath buttons {"Uninstall", "Cancel", "Install / Update"} default button 3 cancel button 2 with title "macVC Plugin Loader")
	if choice is "Install / Update" then
		set script_ to "install.sh"
	else
		set script_ to "uninstall.sh"
	end if
	try
		set out to do shell script "cd " & quoted form of root & " && ./" & script_ & " " & quoted form of appPath & " 2>&1"
		display dialog out buttons {"OK"} default button 1 with title "macVC Plugin Loader"
	on error errText
		display dialog errText buttons {"OK"} default button 1 with title "macVC Plugin Loader" with icon caution
	end try
end manage
