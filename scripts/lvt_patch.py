# script to quickly add or remove device flavors from the preamp act file
# as they are not defined devices when generating rect files

from pathlib import Path
import sys;

if len(sys.argv) > 1:
    option = sys.argv[1]
else:
    option = ""

root = Path("cells/core/")

text0 = "(i:N: [keeper=0] passn<w,l> (x[i], x[i+1], x[i]))"
text1 = "(i:N: [keeper=0] passn<w,l,lvt> (x[i], x[i+1], x[i]))"

if option in ("add",""):
    for p in root.rglob("preamp.act"):
        text = Path(p).read_text()
        lines = text.splitlines()
        new_lines = []
        changed = False
        for line in lines:
            stripped = line.lstrip()
            if stripped.startswith(text0):
                new_lines.append(line[:len(line) - len(line.lstrip())] + text1)
                changed = True
                print("added flavor 'lvt'", line.lstrip(), "in", p, "on line", lines.index(line) + 1)
                
            elif stripped.startswith(text1):
                new_lines.append(line)
                print("flavor is already 'lvt'", line.lstrip(), "in", p, "on line", lines.index(line) + 1) 
            else:
                new_lines.append(line)
                
        if changed and not False:
            Path(p).write_text("\n".join(new_lines) + "\n")
            print("Wrote changes to", p)
            
elif option == "remove":
    for p in root.rglob("preamp.act"):
        text = Path(p).read_text()
        lines = text.splitlines()
        new_lines = []
        changed = False
        for line in lines:
            stripped = line.lstrip()
            if stripped.startswith(text1):
                new_lines.append(line[:len(line) - len(line.lstrip())] + text0)
                changed = True
                print("removed flavor 'lvt'", line.lstrip(), "in", p, "on line", lines.index(line) + 1)
                
            elif stripped.startswith(text0):
                new_lines.append(line)
                print("flavor is already removed", line.lstrip(), "in", p, "on line", lines.index(line) + 1) 
            else:
                new_lines.append(line)
                
        if changed and not False:
            Path(p).write_text("\n".join(new_lines) + "\n")
            print("Wrote changes to", p)