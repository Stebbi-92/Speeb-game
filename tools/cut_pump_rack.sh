#!/bin/sh
# The pump's rack after each shot (assets/audio/pump_rack_*.ogg): real recordings of a shotgun being worked,
# cut from the reload takes already in the game (pump_1.ogg, pump_2.ogg), the fore-end's slap back near the
# start so it lands as the pump on screen reaches the back (played 0.3 s after the shot). No synthesis.
# Also the hit tick (tick_*.ogg): Kenney's Interface Sounds clicks (ui_click_*.ogg), in place of the old sine.
# Run from the repository root: sh tools/cut_pump_rack.sh
set -e
A=assets/audio
ffmpeg -v error -y -ss 0.60 -i $A/pump_1.ogg -af "volume=-1dB,afade=t=in:d=0.005,afade=t=out:st=0.33:d=0.07" \
	-ac 2 -ar 44100 -c:a libvorbis -q:a 6 $A/pump_rack_1.ogg
ffmpeg -v error -y -ss 0.06 -i $A/pump_2.ogg -af "volume=0.5dB,afade=t=in:d=0.005" \
	-ac 2 -ar 44100 -c:a libvorbis -q:a 6 $A/pump_rack_2.ogg
rm -f $A/pump_rack_3.ogg
for i in 1 2 3; do cp $A/ui_click_$i.ogg $A/tick_$i.ogg; done
