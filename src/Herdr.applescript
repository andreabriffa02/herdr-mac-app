-- Herdr.app
-- Opens Terminal and runs the `herdr` command in a single window.
--
-- Notes:
--   `tell Terminal ... activate; do script "..."` on a cold launch produces two
--   windows: `activate` opens Terminal's default window, then `do script` opens
--   a new window with the command. We detect the cold-launch case and run the
--   command inside the default window instead.

on run
    set _wasRunning to application "Terminal" is running
    tell application "Terminal"
        activate
        if not _wasRunning then
            -- Wait briefly for Terminal's default window (if any) to appear.
            repeat 20 times
                if (count of windows) > 0 then exit repeat
                delay 0.1
            end repeat
            if (count of windows) > 0 then
                do script "herdr" in front window
            else
                do script "herdr"
            end if
        else
            do script "herdr"
        end if
    end tell
end run
