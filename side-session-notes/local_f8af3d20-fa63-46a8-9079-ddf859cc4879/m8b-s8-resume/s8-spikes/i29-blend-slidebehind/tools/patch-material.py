import sys
p = sys.argv[1]; s = open(p).read()
old = '''        case "multiply":
            SeamLab.yellow.blendMode(.multiply)'''
new = '''        case "multiply":
            SeamLab.yellow.blendMode(.multiply)
        case "material":
            Rectangle().fill(.regularMaterial)'''
assert old in s and 'case "material"' not in s
open(p, 'w').write(s.replace(old, new))
print("patched")
