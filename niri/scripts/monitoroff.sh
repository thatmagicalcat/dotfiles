#!/bin/sh

triangles --transparent --anim-time 0.6 &
sleep 3.5
niri msg action power-off-monitors
