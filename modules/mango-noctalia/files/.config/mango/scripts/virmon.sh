#!/bin/bash
# Toggle a headless virtual output, for streaming a second screen to a tablet
# or another machine. Bound to SUPER+SHIFT+p.
#
# sunshine is optional and currently not installed -- the script used to call
# it unconditionally and background the failure, so the virtual monitor half
# worked while the streaming half died silently. Now it's guarded and says so.

start_sunshine() {
	if command -v sunshine >/dev/null 2>&1; then
		sunshine &
		notify-send "Virtual monitor" "Sunshine started"
	else
		notify-send "Virtual monitor" "Output created; sunshine is not installed"
	fi
}

stop_sunshine() {
	command -v sunshine >/dev/null 2>&1 && pkill sunshine
}

find_headless_display() {
	wlr-randr --json | jq -r '.[] | select(.name | startswith("HEADLESS-")) | .name' | head -n 1
}

HEADLESS_DISPLAY=$(find_headless_display)

# Nothing there yet: create one, then stream to it.
if [ -z "$HEADLESS_DISPLAY" ]; then
	mmsg dispatch create_virtual_output
	start_sunshine
	exit 0
fi

# Otherwise toggle the one that exists.
enable=$(wlr-randr --json | jq --arg name "$HEADLESS_DISPLAY" '.[] | select(.name == $name) | .enabled')
if [ "$enable" == "true" ]; then
	wlr-randr --output "$HEADLESS_DISPLAY" --off
	stop_sunshine
	mmsg dispatch destroy_all_virtual_output
	wlr-randr --output eDP-1 --pos 0,0 --scale 1
	notify-send "Virtual monitor" "Removed"
else
	wlr-randr --output "$HEADLESS_DISPLAY" --on
	start_sunshine
fi
