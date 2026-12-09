# Adds the temperature and VIprBuff of each run to the AC csv, using Xyce's .res file (one row per .step combination).
# Usage:  awk -f tag_steps.awk tb_ota_ac_temp.sp.res tb_ota_ac_temp.csv > tb_ota_ac_temp_tagged.csv
# Output columns: 1 = frequency, 2 = temperature (C), 3 = VIprBuff, 4 = |VprBuff|, 5 = phase, 6 = |VprAmp|, 7 = phase
BEGIN { OFS = ","; step = -1 }
# first file: the .res table. The header names the columns, so the order of the .step lines does not matter.
NR == FNR {
    if ($1 == "STEP") { for (i = 2; i <= NF; i++) { if ($i == "TEMP") tc = i; if ($i == "VIPRBUFF_VAL") vc = i } }
    else if ($1 ~ /^[0-9]+$/) { T[$1] = $tc + 0; V[$1] = $vc + 0 }
    next
}
# second file: the csv. A new run starts whenever the frequency drops back down.
FNR == 1 { FS = ","; print "FREQ,TEMP,VIPRBUFF,VM_BUFF,VP_BUFF,VM_AMP,VP_AMP"; next }
/^[0-9]/ {
    split($0, c, ",")
    if (step < 0 || c[1] + 0 < prev) step++
    prev = c[1] + 0
    if (!(step in T)) { print "tag_steps.awk: no .res entry for run " step > "/dev/stderr"; exit 1 }
    print c[1], T[step], V[step], c[2], c[3], c[4], c[5]
}
