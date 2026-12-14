#!/system/bin/sh
# Enable US sim spoofing
resetprop -n gsm.operator.iso-country us
resetprop -n gsm.sim.operator.iso-country us
