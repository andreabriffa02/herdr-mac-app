-- Herdr.app
-- Opens Terminal and runs the `herdr` command in a new window.
tell application "Terminal"
    activate
    do script "herdr"
end tell
