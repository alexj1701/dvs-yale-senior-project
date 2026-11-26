# Convert every tcl/*.tcl (from rect2tcl.py) into a .mag file with the same name.
# Run from the project folder, inside the container:
#     scripts/tcl2mag.sh            (writes to mag/generated/)
# Existing files in mag/cells are never touched.

set outdir mag/generated
file mkdir $outdir
set ok 0
set bad {}
foreach f [lsort [glob -nocomplain tcl/*.tcl]] {
    set name [file rootname [file tail $f]]
    if {[catch {source $f} err]} {
        lappend bad "$name: $err"
        continue
    }
    save $outdir/$name
    incr ok
}
puts "saved $ok cells to $outdir"
foreach b $bad { puts "FAILED $b" }
quit -noprompt
