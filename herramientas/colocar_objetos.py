"""Escribe los objetos calculados por colocar_objetos.gd como NODOS (Sprite2D) dentro de
un nodo "Instrumentos" en cada escena de nivel. Uso:
  godot --headless --path . -s herramientas/colocar_objetos.gd | grep '^OBJ' > objs.txt
  python3 herramientas/colocar_objetos.py objs.txt
Luego se pueden mover a mano en el editor."""
import sys, re, collections
lineas = [l.strip().split('|') for l in open(sys.argv[1]) if l.startswith('OBJ|')]
por_nivel = collections.defaultdict(list)
for _, escena, tex, x, y, flip in lineas:
    por_nivel[escena].append((tex, int(x), int(y), flip == 'true'))
for escena, objs in por_nivel.items():
    ruta = escena.replace('res://', '')
    s = open(ruta).read()
    if '[node name="Instrumentos"' in s:
        print('ya tiene Instrumentos:', ruta); continue
    texs = sorted(set(o[0] for o in objs))
    ids = {t: 'obj_%d' % i for i, t in enumerate(texs)}
    ext = ''.join('[ext_resource type="Texture2D" path="%s" id="%s"]\n' % (t, ids[t]) for t in texs)
    # ext_resources después de la última existente
    ultimo = list(re.finditer(r'^\[ext_resource[^\n]*\n', s, re.M))[-1]
    s = s[:ultimo.end()] + ext + s[ultimo.end():]
    nodos = '\n[node name="Instrumentos" type="Node2D" parent="."]\n'
    cuenta = collections.Counter()
    for tex, x, y, flip in objs:
        base = tex.split('/')[-1].split('.')[0].replace(' ', '_').capitalize()
        cuenta[base] += 1
        nodos += '\n[node name="%s%d" type="Sprite2D" parent="Instrumentos"]\nposition = Vector2(%d, %d)\n' % (base, cuenta[base], x, y)
        if flip:
            nodos += 'flip_h = true\n'
        nodos += 'modulate = Color(0.92, 0.9, 0.88, 1)\ntexture = ExtResource("%s")\n' % ids[tex]
    # antes de las conexiones, si hay
    m = re.search(r'^\[connection', s, re.M)
    s = (s[:m.start()] + nodos.lstrip('\n') + '\n' + s[m.start():]) if m else (s.rstrip('\n') + '\n' + nodos)
    open(ruta, 'w').write(s)
    print('escrito', ruta, len(objs))
