from pathlib import Path
import re, sys
root = Path(sys.argv[1]) / 'Backend-Trazabilidad'

def edit(rel, transform):
    p = root / rel
    s = p.read_text(encoding='utf-8')
    n = transform(s)
    if n != s:
        p.write_text(n, encoding='utf-8')
        print('updated', rel)
    else:
        print('unchanged', rel)

def nav(s):
    specs = {
        '/': ('Inicio', 'Mi taller'), '/pedidos': ('Pedidos', 'Ventas'),
        '/clientes': ('Clientes', 'Ventas'), '/pagos': ('Pagos', 'Ventas'),
        '/?area=web': ('Tienda web', 'Ventas'),
        '/productos': ('Catálogo de prendas', 'Productos'),
        '/stock-productos': ('Stock de prendas', 'Productos'),
        '/inventario': ('Hilos y materiales', 'Inventario y compras'),
        '/lotes': ('Trazabilidad de prendas', 'Inventario y compras'),
        '/compras': ('Compras', 'Inventario y compras'),
        '/proveedores': ('Proveedores', 'Inventario y compras'),
        '/trabajadores': ('Trabajadores', 'Equipo'), '/roles': ('Cargos y funciones', 'Equipo'),
        '/incidentes': ('Incidentes', 'Equipo'), '/usuarios': ('Usuarios y accesos', 'Administración'),
        '/auditoria': ('Auditoría', 'Administración')}
    out=[]
    for line in s.splitlines(keepends=True):
        m=re.search(r'URL:\s*"([^"]+)"', line)
        if m and m.group(1) in specs:
            label, section=specs[m.group(1)]
            line=re.sub(r'Label:\s*"[^"]*"', 'Label: '+repr(label).replace("'", '"'), line)
            line=re.sub(r'Section:\s*"[^"]*"', 'Section: '+repr(section).replace("'", '"'), line)
        out.append(line)
    return ''.join(out)

def dashboard(s):
    specs={
      'productos': ('Catálogo de prendas','Modelos y composición de las prendas del taller.','Productos'),
      'prendas': ('Stock de prendas','Unidades terminadas listas para vender o publicar.','Productos'),
      'materia-prima': ('Hilos y materiales','Existencias y movimientos de materia prima.','Inventario y compras'),
      'compras': ('Compras y proveedores','Registra compras y gestiona quién abastece al taller.','Inventario y compras')}
    out=[]
    for line in s.splitlines(keepends=True):
      m=re.search(r'Key:\s*"([^"]+)"',line)
      if m and m.group(1) in specs:
        label,desc,group=specs[m.group(1)]
        line=re.sub(r'Label:\s*"[^"]*"','Label: "'+label+'"',line)
        line=re.sub(r'Description:\s*"[^"]*"','Description: "'+desc+'"',line)
        line=re.sub(r'Group:\s*"[^"]*"','Group: "'+group+'"',line)
        if m.group(1)=='prendas':
          line=line.replace('"Stock comercial"','"Unidades para vender"').replace('"Lotes de prendas"','"Trazabilidad de prendas"')
        if m.group(1)=='materia-prima':
          line=line.replace('"Materia prima"','"Hilos y materiales"')
      out.append(line)
    return ''.join(out)

def ui(s):
    if 'encoding/base64' not in s:
      s=s.replace('\t_ "embed"', '\t_ "embed"\n\t"encoding/base64"')
    if 'var erpLogoPNG []byte' not in s:
      s=s.replace('var erpStyles string', 'var erpStyles string\n\n//go:embed static/ascencio-horizontal.png\nvar erpLogoPNG []byte')
    if 'func erpLogo()' not in s:
      s=s.replace('func erpCSS() template.CSS { return template.CSS(erpStyles) }', 'func erpCSS() template.CSS { return template.CSS(erpStyles) }\nfunc erpLogo() template.URL { return template.URL("data:image/png;base64," + base64.StdEncoding.EncodeToString(erpLogoPNG)) }')
    reps={
      '"productos":       {"Prendas y fichas", "Define cada prenda: categoría, composición, medidas y fotografía.", "/productos"}':'"productos":       {"Catálogo de prendas", "Define los modelos y su composición para fabricarlos.", "/productos"}',
      '"stock-productos": {"Prendas para vender", "Unidades terminadas disponibles o reservadas para tus clientes.", "/stock-productos"}':'"stock-productos": {"Stock de prendas", "Controla las unidades listas para vender y publicar.", "/stock-productos"}',
      '"lotes":           {"Lotes de prendas", "Agrupa las prendas terminadas y consulta su origen y ubicación.", "/lotes"}':'"lotes":           {"Trazabilidad de prendas", "Consulta lotes, origen y recorrido de las prendas.", "/lotes"}'}
    for a,b in reps.items(): s=s.replace(a,b)
    return s

def render(s):
    if '"erpLogo":  erpLogo,' not in s:
      s=s.replace('"erpJS":    erpJS,','"erpJS":    erpJS,\n\t\t"erpLogo":  erpLogo,')
    return s

def base(s):
    s=re.sub(r'<a class="erp-brand" href="/">.*?</a>', '<a class="erp-brand" href="/" aria-label="Ascencio Perú, inicio"><img src="{{ erpLogo }}" alt="Ascencio Perú" class="erp-brand-logo"></a>', s, count=1, flags=re.S)
    return s

def login(s):
    s=re.sub(r'(<a class="erp-login-brand"[^>]*>).*?(</a>)', r'\1\n      <img src="{{ erpLogo }}" alt="Ascencio Perú" class="erp-login-logo">\n    \2', s, count=1, flags=re.S)
    return s

def css(s):
    if '.erp-brand-logo' not in s:
      s += '\n.erp-brand{display:flex;align-items:center;min-height:90px;padding:18px 22px;border-bottom:1px solid var(--erp-border);margin-bottom:8px}.erp-brand-logo{display:block;width:100%;max-width:196px;height:auto;object-fit:contain}.erp-login-brand{display:flex;align-items:center;max-width:270px;margin-bottom:26px}.erp-login-logo{display:block;width:100%;height:auto;object-fit:contain}@media(max-width:991.98px){.erp-brand{display:flex;min-height:84px;padding:16px 22px}.erp-brand-logo{max-width:205px}}\n'
    return s

edit('nav.go',nav)
edit('dashboard_areas.go',dashboard)
edit('erp_ui.go',ui)
edit('render.go',render)
edit('templates/base.html',base)
edit('templates/login.html',login)
edit('static/erp.css',css)
for rel, pairs in {
 'templates/lotes_list.html': [('Lotes de prendas','Trazabilidad de prendas'),('Grupos de producto terminado. Para consultar materia prima, entra a Hilos y materiales.','Lotes, origen y ubicación de las prendas terminadas.')],
 'templates/productos_list.html': [('Consulta rápidamente nombre, categoría y stock disponible.','Modelos, categorías y composición para fabricar cada prenda.')],
 'templates/stock_productos.html': [('Prendas para vender','Stock de prendas'),('Consulta unidades disponibles y reservadas. Este espacio no corresponde a los hilos del almacén.','Unidades terminadas disponibles y reservadas para pedidos.')]
}.items():
 def replace(s, pairs=pairs):
  for a,b in pairs: s=s.replace(a,b)
  return s
 edit(rel,replace)
logo=root/'static/ascencio-horizontal.png'
if not logo.is_file(): raise SystemExit(f'Missing embedded logo: {logo}')
print('patch complete')
