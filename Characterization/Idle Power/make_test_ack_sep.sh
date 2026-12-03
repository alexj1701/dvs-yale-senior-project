#!/bin/sh
# Writes test_ack_sep.spice: a copy of the test_ack subckt from ../../pixel.spice whose Vdd is a port (VDDTA)
# instead of the global vdd, so it can be powered from its own source and kept out of I(vpwr0).
# Re-run after regenerating pixel.spice:  sh make_test_ack_sep.sh
awk '/^\.subckt test_ack /{p=1} p{print} /^\.ends/{if(p)exit}' ../../pixel.spice \
 | sed -E 's/^\.subckt test_ack (.*)$/.subckt test_ack_sep \1 VDDTA/; s/\<Vdd\>/VDDTA/Ig' > ../test_ack_sep.spice
