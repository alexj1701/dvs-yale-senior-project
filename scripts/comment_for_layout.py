# script to quickly comment or uncomment the caps from the act files 
# additionally comments out test ack as it is not part of the pixel layout
# as they are not defined devices when generating rect files

from pathlib import Path
import sys;

if len(sys.argv) > 1:
    option = sys.argv[1]
else:
    option = ""

# the project folder (this script lives in <project>/scripts), never the whole filesystem
root = Path(__file__).resolve().parent.parent
# skip the saved old versions, they are not part of the current layout
act_files = [p for p in root.rglob("*.act") if "pixel_versions" not in p.parts]

if option in ("add",""):
    for p in act_files:
        text = Path(p).read_text()
        lines = text.splitlines()
        new_lines = []
        changed = False
        for line in lines:
            stripped = line.lstrip()
            if stripped.startswith("cap") or stripped.startswith("test_ack"):
                new_lines.append(line[:len(line) - len(line.lstrip())] + "//" + stripped)
                changed = True
                print("commented", line.lstrip(), "in", p, "on line", lines.index(line) + 1)
                
            elif stripped.startswith("//cap") or stripped.startswith("//test_ack"):
                new_lines.append(line)
                print("already commented", line.lstrip(), "in", p, "on line", lines.index(line) + 1) 
            else:
                new_lines.append(line)
                
        if changed and not False:
            Path(p).write_text("\n".join(new_lines) + "\n")
            print("Wrote changes to", p)
            
elif option == "remove":
    for p in act_files:
            text = Path(p).read_text()
            lines = text.splitlines()
            new_lines = []
            changed = False
            for line in lines:
                stripped = line.lstrip()
                if stripped.startswith("//cap") or stripped.startswith("//test_ack"):
                    new_lines.append(line[:len(line) - len(line.lstrip())] + stripped[2:])
                    changed = True
                    print("Removed comment on", line.lstrip(), "in", p, "on line", lines.index(line) + 1)
                    
                elif stripped.startswith("cap") or stripped.startswith("test_ack"):
                    new_lines.append(line)
                    print("Already removed comment on", line.lstrip(), "in", p, "on line", lines.index(line) + 1) 
                else:
                    new_lines.append(line)
                    
            if changed and not False:
                Path(p).write_text("\n".join(new_lines) + "\n")
                print("Wrote changes to", p)