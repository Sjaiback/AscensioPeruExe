from docx import Document
from docx.shared import Inches,Pt,RGBColor
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import json,urllib.request
ROOT=Path(r'D:\AscencioPeruProyecto'); A=ROOT/'docs/informe-soa-assets'; A.mkdir(exist_ok=True)
fontpath=r'C:\Windows\Fonts\arial.ttf'
def diagram(name, nodes, edges, size=(1600,850)):
 im=Image.new('RGB',size,'white'); dr=ImageDraw.Draw(im)
 font=ImageFont.truetype(fontpath,27)
 for a,b,label in edges:
  x,y,w,h=nodes[a][:4]; xx,yy,ww,hh=nodes[b][:4]; p=(x+w/2,y+h/2); t=(xx+ww/2,yy+hh/2)
  dr.line((p,t),fill='#64748b',width=4)
  import math
  ang=math.atan2(t[1]-p[1],t[0]-p[0]); tip=(p[0]+(t[0]-p[0])*.68,p[1]+(t[1]-p[1])*.68)
  dr.polygon([tip,(tip[0]-18*math.cos(ang-.5),tip[1]-18*math.sin(ang-.5)),(tip[0]-18*math.cos(ang+.5),tip[1]-18*math.sin(ang+.5))],fill='#64748b')
 for key,(x,y,w,h,txt,fill) in nodes.items():
  dr.rounded_rectangle((x,y,x+w,y+h),radius=14,fill=fill,outline='#253c53',width=3)
  lines=txt.split('\n'); yy=y+(h-len(lines)*35)/2
  for line in lines:
   box=dr.textbbox((0,0),line,font=font); dr.text((x+(w-(box[2]-box[0]))/2,yy),line,fill='white' if fill=='#183b56' else '#172c3e',font=font); yy+=35
 im.save(A/name)
N={'u':(570,10,460,85,'Operador ERP  HTTPS','#e9f0f5'),'e':(570,175,460,110,'ESB HTTP  puerto 5000\nRutas  contratos  correlación','#183b56'),'o':(1130,175,430,110,'Orquestador  5108\nCoordina consultas por ESB','#e9f0f5')}
for i,(name,p) in enumerate([('CRM',5101),('Catálogo',5102),('Inventario',5103),('Compras',5104),('Pedidos',5105),('Pagos',5106),('Personal',5107),('Portal',5100)]):
 N[str(i)]=(25+(i%4)*395,390+(i//4)*140,365,100,f'{name}  {p}','#f1f5f9')
N['db']=(420,720,760,95,'PostgreSQL ERP  esquema compartido\nEl ESB y el orquestador no conectan a la BDD','#e9f0f5')
diagram('arquitectura.png',N,[('u','e',''),('e','o',''),('o','e','')]+[('e',str(i),'') for i in range(8)],(1600,840))
for name,labels in [('venta.png',['Solicitud de venta','ESB → Orquestador','CRM\nValida cliente','Catálogo\nValida producto','Inventario\nComprueba unidades','Resultado\nLISTO u OBSERVADO']),('produccion.png',['Código de pedido','ESB → Orquestador','Pedidos\nDetalle y estado','Catálogo\nGramaje y merma','Inventario\nGramos disponibles','Resultado\nLISTO u OBSERVADO'])]:
 nodes={str(i):(30+i%3*520,30+i//3*260,470,135,t,'#183b56' if i==1 else '#e9f0f5') for i,t in enumerate(labels)}
 diagram(name,nodes,[(str(i),str(i+1),'') for i in range(5)],(1600,500))
doc=Document(); sec=doc.sections[0]; sec.page_height=Inches(11.7); sec.page_width=Inches(8.3); sec.top_margin=sec.bottom_margin=Inches(.7); sec.left_margin=sec.right_margin=Inches(.75)
for s in ['Normal','Title','Subtitle','Heading 1','Heading 2','Caption']:
 st=doc.styles[s]; st.font.name='Calibri'; st.font.color.rgb=RGBColor(0,0,0)
doc.styles['Normal'].font.size=Pt(10.5); doc.styles['Normal'].paragraph_format.space_after=Pt(7)
doc.styles['Normal'].paragraph_format.line_spacing=1.12
for s,sz in [('Title',27),('Heading 1',18),('Heading 2',12)]: doc.styles[s].font.size=Pt(sz)
footer=sec.footer.paragraphs[0]; footer.alignment=2
footer.add_run('Ascencio Perú  |  ')
fld=OxmlElement('w:fldSimple'); fld.set(qn('w:instr'),'PAGE'); footer._p.append(fld)
def p(t):doc.add_paragraph(t)
def h(t):doc.add_heading(t,2)
def page(t):doc.add_page_break();doc.add_heading(t,1)
def table(headers,rows,widths=None):
 t=doc.add_table(rows=1,cols=len(headers)); t.autofit=False
 for c,x in zip(t.rows[0].cells,headers): c.text=x
 for row in rows:
  for c,x in zip(t.add_row().cells,row): c.text=str(x)
 for i,row in enumerate(t.rows):
  pr=row._tr.get_or_add_trPr(); el=OxmlElement('w:cantSplit');pr.append(el)
  if i==0: el=OxmlElement('w:tblHeader');pr.append(el)
  for j,c in enumerate(row.cells):
   if widths:c.width=Inches(widths[j])
   cp=c._tc.get_or_add_tcPr(); sh=OxmlElement('w:shd');sh.set(qn('w:fill'),'183B56' if i==0 else ('F1F5F9' if i%2 else 'FFFFFF'));cp.append(sh)
   borders=OxmlElement('w:tcBorders')
   for side in ['top','left','bottom','right']:
    e=OxmlElement('w:'+side);e.set(qn('w:val'),'single');e.set(qn('w:sz'),'4');e.set(qn('w:color'),'D9D9D9');borders.append(e)
   cp.append(borders)
   for para in c.paragraphs:
    para.paragraph_format.space_before=Pt(4);para.paragraph_format.space_after=Pt(4)
    for r in para.runs:r.font.size=Pt(9);r.font.color.rgb=RGBColor.from_string('FFFFFF' if i==0 else '000000');r.bold=i==0
 doc.add_paragraph()
def code(txt):
 pp=doc.add_paragraph();rr=pp.add_run(txt);rr.font.name='Consolas';rr.font.size=Pt(8)
def pic(name,caption):doc.add_picture(str(A/name),width=Inches(6.7));doc.add_paragraph(caption,'Caption')
doc.add_paragraph('Implementación de SOA y composición de servicios','Title')
doc.add_paragraph('Informe técnico de demostración\nERP CRM y ecommerce de Ascencio Perú','Subtitle')
p('Fecha de verificación 20 de noviembre de 2026')
h('Objetivo y resultado')
p('Demostrar la infraestructura SOA, el descubrimiento de servicios, dos composiciones de negocio y su orquestación, la integración de los dominios existentes y las pruebas de comunicación. La solución está desplegada en la VPS y el acceso público del ERP se realiza por HTTPS a través de Caddy y del ESB HTTP implementado en Go.')
p('Se dispone de ocho procesos del ERP y CRM, un orquestador dedicado, un ESB y el servicio de comercio. Las dos composiciones consultan tres servicios de negocio cada una mediante contratos REST y JSON. Las comprobaciones del despliegue reportaron saludables los diez destinos registrados por el ESB.')
h('Alcance de la arquitectura')
p('El ERP agrupa las capacidades operativas; CRM es el servicio responsable de clientes. Los procesos de negocio documentados son la validación de una venta y la verificación de preparación de producción. Las dos orquestaciones son de consulta: no ejecutan por sí mismas una venta, una reserva ni el consumo de materiales.')
p('La separación es operativa por proceso y frontera HTTP. Los dominios del ERP aún comparten el esquema PostgreSQL y parte del código heredado; el comercio conserva un puente SQL entre sus datos y el ERP. Por ello, la entrega se caracteriza como SOA incremental con persistencia compartida.')
h('Contenido')
p('1 Infraestructura y arquitectura\n2 Inventario e integración de servicios\n3 Validación de una venta\n4 Verificación de producción\n5 Contratos y comunicación\n6 Pruebas y evidencia\n7 Cumplimiento y demostración')
page('1 Infraestructura y arquitectura')
p('Caddy termina HTTPS para erp.ascencioperu.com y reenvía a esb:5000 en la red privada Docker ascencio-web_default. El ESB selecciona el propietario de cada ruta, propaga la correlación y envía la petición al servicio correspondiente. Cada dominio y el orquestador se ejecutan en su propio contenedor.')
pic('arquitectura.png','Figura 1  Procesos internos y mediación del ESB en la VPS')
h('Descubrimiento implementado')
p('El ESB mantiene un registro estático configurable de nombres, URLs y rutas. GET /soa/services devuelve el inventario y comprueba la salud de cada destino; GET /soa/services/{name} permite consultar uno. Los nombres privados se resuelven mediante DNS de Docker. No se utiliza registro dinámico por alta automática de instancias.')
h('Disponibilidad y aislamiento de red')
p('Los contenedores tienen restart: unless-stopped y comprobaciones de salud. El puerto del ESB se publica en la interfaz privada de la VPS; los puertos internos se exponen dentro de Docker. Portal inicia las migraciones antes de arrancar la cadena de dominios. El orquestador y el ESB no abren conexiones a PostgreSQL.')
page('2 Inventario e integración de servicios')
p('Se preservan las pantallas y comandos GET y POST de los dominios originales y se agregan contratos JSON de referencia para la comunicación entre servicios. Los números siguientes corresponden a puertos de los procesos, no a accesos públicos independientes.')
table(['Servicio','Puerto','Capacidad e interfaz principal'],[
('Portal',5100,'Acceso, inicio, administración y migraciones. / y /login'),('CRM',5101,'Clientes, contactos y direcciones. /clientes y referencias privadas de clientes'),('Catálogo',5102,'Prendas, categorías, composición y publicación. /productos'),('Inventario',5103,'Stock comercial, hilos, lotes y trazabilidad. /inventario, /lotes, /stock-productos'),('Compras',5104,'Proveedores, compras y recepción. /compras y /proveedores'),('Pedidos',5105,'Pedidos, líneas y estados. /pedidos'),('Pagos',5106,'Comprobantes, aplicaciones y conciliación. /pagos'),('Personal',5107,'Trabajadores, roles, permisos e incidentes. /trabajadores, /roles, /incidentes'),('Orquestador',5108,'Coordina validación de venta y preparación de producción. /orquestacion/*'),('Comercio',8080,'Catálogo web, carrito, checkout e integración comercial. /api/v1/*'),('ESB',5000,'Mediación HTTP, registro, salud y contrato. /soa/*')],[1.05,.55,5.1])
h('Relaciones entre los dominios')
p('Pedidos utiliza referencias del CRM y del catálogo; el orquestador consulta CRM, catálogo e inventario para una venta, y pedidos, catálogo e inventario para producción. Catálogo publica al comercio mediante el ESB. Compras envía comandos de recepción a Inventario con identificador idempotente. El puente comercial mantiene clientes, pedidos y stock entre ecommerce y ERP.')
h('Servicios externos consumidos')
p('Google, Facebook y GitHub aportan autenticación externa; las integraciones de consulta documental y direcciones apoyan el registro de datos; Gemini respalda el asistente. Son proveedores externos, no procesos internos en 5100–5108. Su disponibilidad no se acredita con el health check de los diez destinos del ESB.')
page('3 Proceso de validación de una venta')
p('Finalidad: determinar si un cliente y una lista de prendas están disponibles para gestionar una venta. Participan CRM, Catálogo e Inventario. El coordinador central es el proceso Orquestador, que consume las referencias a través del ESB.')
pic('venta.png','Figura 2  Composición de la validación de venta')
table(['Paso','Servicio y comprobación'],[(1,'El solicitante envía cliente, productos y cantidades al endpoint del ESB.'),(2,'CRM confirma que existe exactamente un cliente para el código solicitado.'),(3,'Catálogo verifica cada producto y que no esté descontinuado.'),(4,'Inventario devuelve las unidades disponibles y se comparan con la cantidad solicitada.'),(5,'Orquestador entrega LISTO u OBSERVADO con el detalle y el identificador de petición.')],[.5,6.2])
h('Contrato de entrada')
code('POST /orquestacion/pedidos/validar\nContent-Type: application/json\n\n{"codigo_cliente":"CLI-01","items":[\n  {"codigo_producto":"PON-01","cantidad":3}\n]}')
h('Ejemplo controlado de la prueba')
p('El fixture contiene al cliente CLI-01 y al producto activo PON-01 con 4 unidades. Una solicitud de 3 unidades produce HTTP 200 y status LISTO. La prueba verifica que se consultaron los tres servicios con X-SOA-Caller igual a orquestador. Estos códigos son datos controlados de la prueba automatizada, no un pedido creado en producción.')
p('Si falta el cliente o no alcanza el stock, el resultado es OBSERVADO. Si una dependencia no responde correctamente, se informa indisponibilidad; no se interpreta un fallo de comunicación como disponibilidad cero.')
page('4 Proceso de verificación de producción')
p('Finalidad: comprobar si un pedido confirmado tiene receta y suficientes hilos para iniciar su producción. Participan Pedidos, Catálogo e Inventario. La composición devuelve un diagnóstico; el cambio de estado y el consumo real corresponden a sus operaciones de dominio.')
pic('produccion.png','Figura 3  Composición para comprobar materiales de producción')
table(['Paso','Servicio y comprobación'],[(1,'Pedidos devuelve el detalle y el estado del pedido.'),(2,'Se comprueba que esté CONFIRMADO o EN_PRODUCCION.'),(3,'Catálogo aporta composición, gramos útiles y merma por prenda.'),(4,'Orquestador acumula el requerimiento por hilo para todas las líneas.'),(5,'Inventario aporta gramos disponibles y se determina LISTO u OBSERVADO.')],[.5,6.2])
h('Entrada y cálculo')
code('POST /orquestacion/produccion/verificar\nContent-Type: application/json\n\n{"codigo_pedido":"PED-01"}')
p('Gramos requeridos por hilo = suma de [(gramos por prenda + merma por prenda) × cantidad de prendas]. La agrupación por hilo permite considerar varias prendas que comparten el mismo material.')
h('Ejemplo controlado de la prueba')
p('PED-01 tiene 2 prendas, con 240 g útiles y 10 g de merma cada una. El requerimiento es (240 + 10) × 2 = 500 g. Inventario responde con 500 g disponibles y la composición devuelve HTTP 200 y LISTO. La prueba verifica las llamadas a Pedidos, Catálogo e Inventario mediante el ESB.')
p('Un pedido inexistente genera 404. Un estado no apto, una receta ausente o materiales insuficientes generan observaciones. El orquestador no necesita consultar tablas de otros dominios directamente.')
page('5 Contratos y estándares de comunicación')
p('La comunicación implementada utiliza HTTP REST y JSON. El acceso público usa HTTPS; los procesos se comunican por HTTP dentro de la red privada Docker. No se implementó SOAP ni WSDL. El contrato OpenAPI se sirve en /soa/openapi.json e incluye las referencias privadas y las dos composiciones.')
table(['Interfaz','Función'],[('GET /soa/services','Descubrimiento del registro y estado de sus destinos.'),('GET /soa/services/{name}','Endpoint, protocolo, rutas y salud de un servicio.'),('GET /soa/health','Disponibilidad agregada de los diez destinos.'),('GET /soa/openapi.json','Contrato OpenAPI con rutas, parámetros y respuestas.'),('GET /api/soa/v1/{dominio}/referencias/*','Consultas privadas de referencia con filtros y paginación.'),('POST /orquestacion/pedidos/validar','Composición de CRM, Catálogo e Inventario.'),('POST /orquestacion/produccion/verificar','Composición de Pedidos, Catálogo e Inventario.')],[3.4,3.3])
h('Identidad y correlación')
p('Las comunicaciones internas incluyen X-SOA-Token y X-SOA-Caller. El token se configura en el entorno privado; las políticas de consumidor limitan qué referencias puede utilizar cada servicio. X-Request-ID identifica la petición y la correlación permite seguir los saltos en los registros del ESB. El acceso del operador mantiene la autenticación del ERP.')
h('Validación y fallos')
p('Los contratos de composición rechazan JSON inválido, campos inesperados y cantidades incorrectas. Se usan respuestas HTTP como 400, 401, 403, 404, 422 y 503 según el caso. El ESB aplica tiempo límite y no reintenta automáticamente comandos heredados que podrían duplicar efectos.')
h('Patrones aplicados')
p('Se emplean servicios por capacidad de negocio, una fachada de integración HTTP, orquestación central de consultas y migración incremental. La recepción de compras añade outbox e inbox con command_id para reintentos idempotentes. Ese mecanismo específico no convierte todo el ESB en un broker de eventos ni establece una transacción distribuida global.')
page('6 Pruebas y evidencia de funcionamiento')
p('Las comprobaciones corresponden al despliegue del 20 de noviembre de 2026. Se ejecutaron suites Go de ambos backends y pruebas HTTP contra la VPS. La evidencia distingue integración controlada de los flujos y disponibilidad real del despliegue.')
table(['Comprobación','Resultado observado'],[('go test -count=1 ./... en Backend-Trazabilidad','PASS. Incluye pruebas del ESB, fronteras, referencias, descubrimiento y orquestación.'),('go test -count=1 ./... en Backend-Ascencio','PASS en paquetes ejecutados. Los casos con BDD condicionada pueden omitirse si no se proporcionan sus DSN.'),('TestSOAOrchestratedProcessesCommunicateThroughESB','PASS. Ambos procesos devuelven LISTO y se comprueban llamadas a sus tres dominios con fixtures HTTP.'),('TestSOAOrchestrationRejectsInvalidInput','PASS. Comprueba entrada inválida y rechazo sin credencial interna.'),('GET https://erp.ascencioperu.com/login','HTTP 200 después de corregir Caddy hacia esb:5000.'),('GET /soa/health en el ERP público','Diez servicios true, incluido el orquestador y el comercio.'),('GET /soa/services y /soa/services/orquestador','Registro accesible; destinos saludables y orquestador en 5108.'),('Contrato y acceso al comercio','OpenAPI contiene ambos procesos; productos por ESB, inicio web y checkout responden 200.')],[3.1,3.6])
h('Evidencia resumida del despliegue')
code('{"database_isolation":false,"services":{\n "catalogo":true,"comercio":true,"compras":true,"crm":true,\n "inventario":true,"orquestador":true,"pagos":true,\n "pedidos":true,"personal":true,"portal":true\n}}')
p('La respuesta anterior transcribe el resultado del health check; no es una captura de pantalla. Docker reportó saludables los procesos y las imágenes ecommerce con etiqueta 79f03ad. La corrección del acceso público quedó registrada en el commit 87e756c.')
p('No se realizó una compra real ni una ejecución de producción sobre datos de clientes. Los tests de integración que requieren PostgreSQL aislado son condicionales y su existencia no se presenta como ejecución completa contra la BDD productiva.')
page('7 Cumplimiento y guía de demostración')
table(['Indicación','Implementación y evidencia'],[('Configurar ESB','ESB HTTP en Go con propietario por ruta, proxy inverso, token interno y correlación. Publicación por Caddy.'),('Descubrimiento de servicios','Registro estático configurable, DNS de Docker y sondas de salud. /soa/services y consulta por nombre.'),('Dos procesos con tres servicios','Validación de venta: CRM, Catálogo e Inventario. Preparación de producción: Pedidos, Catálogo e Inventario.'),('Orquestación','Proceso dedicado en 5108. Coordina las llamadas por el ESB y agrega los resultados sin conexión a BDD.'),('Integrar servicios del Entregable 1','Se conservan módulos y pantallas de negocio; se incorporan fronteras HTTP y contratos de referencia.'),('Pruebas de comunicación','Suites Go aprobadas; composiciones controladas por HTTP y verificación del despliegue y contratos.')],[2,4.7])
h('Recorrido sugerido para la exposición')
for x in ['Abrir https://erp.ascencioperu.com/login y mostrar que el ERP está disponible por HTTPS.','Abrir /soa/services y mostrar nombre, endpoint, puerto y estado de CRM, Inventario y Orquestador.','Abrir /soa/openapi.json y ubicar las dos rutas de orquestación y sus entradas JSON.','En el código mostrar soa_runtime.go, soa_client.go y orquestador.go: la ruta selecciona un dominio y el coordinador consume las referencias mediante el ESB.','Ejecutar la prueba de orquestación para demostrar los dos procesos con datos controlados y revisar los registros correlacionados del ESB.']:
 doc.add_paragraph(x,style='List Number')
h('Archivos y versiones para sustentar el informe')
p('Repositorio: https://github.com/Sjaiback/AscensioPeruExe\nCopia para la presentación: D:\\PresentacionSOA\nCódigo desplegado: 79f03ad. Corrección del acceso público: 87e756c.\nArchivos principales: Backend-Trazabilidad/{main.go, soa_runtime.go, soa_client.go, soa_contracts.go, orquestador.go, orquestador_integration_test.go}; deploy/docker-compose.vps-soa.yml y deploy/Caddyfile.vps.')
h('Conclusión técnica')
p('La entrega demuestra mediación y descubrimiento de servicios, dos composiciones coordinadas y comunicación REST comprobada. El siguiente paso de desacoplamiento consiste en separar la propiedad física de los datos y sustituir los accesos heredados entre dominios por contratos; esa autonomía de persistencia todavía no forma parte del estado demostrado.')
out=ROOT/'docs/Informe_Implementacion_SOA_Ascencio_Peru.docx';doc.save(out);print(out)
