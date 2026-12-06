# add the varactor device to pixel.spice after it is generated
# modify M7 to be have the body tied to the source
# add parasitic diode for the source tied M7

text1 = "xM8_Npass Vmirr1 GND GND sky130_fd_pr__cap_var_lvt w=5 l=1.6"
text2 = "xM7_Npass Vmirr0 in_52_6 Vmirr1 Vmirr0 sky130_fd_pr__nfet_01v8 W=0.45 L=0.3 nrs=1 nrd=1 nf=1"
text3 = "Dpw2dn_M7 Vmirr0 Vdd sky130_fd_pr__model__parasitic__diode_pw2dn area=7.8 pj=11.2"
# Read the file into a list of lines
with open("pixel.spice", "r", encoding="utf-8") as f:
    lines = f.readlines()
    
found_preamp = False

for i, line in enumerate(lines):
    if not found_preamp and ".subckt preamp" in line:
        found_preamp = True
    elif found_preamp and "xM7_Npass" in line:
        lines.pop(i)
        lines.insert(i, text2 + "\n")
    elif found_preamp and ".ends" in line:
        lines.insert(i, text1 + "\n")
        lines.insert(i + 1, text3 + "\n")
        break

# Write the whole list back to the file
with open("pixel.spice", "w", encoding="utf-8") as f:
    f.writelines(lines)