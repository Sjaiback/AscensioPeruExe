from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.section import WD_ORIENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.enum.style import WD_STYLE_TYPE


OUT = r"D:\AscencioPeruProyecto\docs\Catalogo-codigos-ascencio.docx"

groups = [
    ("RUA", "Ruanas", ["Mimi", "Whencys", "Iichu", "Sammy", "Pallacsha", "Plumas", "Doris"]),
    ("PON", "Ponchos", ["Fiorela", "Valentin", "Chuyac", "Aroma", "Doris", "Patamarca"]),
    ("CAF", "Caftanes", ["Sin modelo definido"]),
    ("CHA", "Chales", ["Malu", "China", "2 caras", "Gabi", "Emma"]),
    ("PAS", "Pashminas", ["Lulu", "Maricela", "Jenifer", "Emy", "Florencia"]),
    ("BUF", "Bufandas", ["Rosario", "Augusto", "Rosa", "Pilomeno", "Valentin", "Circular"]),
    ("EST", "Estolas", ["Cuna", "Inca"]),
    ("3EN", "3 en 1", ["Mimi", "El papa", "Livi", "Ebianca", "Camila", "Ivi"]),
    ("ALF", "Alfombras", ["Pedro", "Casacor", "Pallacsha"]),
    ("COJ", "Cojines", ["Deco", "Gala", "Amaro", "Machay"]),
    ("MAN", "Mantos", ["Candices", "Denice", "Armonia"]),
    ("ACC", "Accesorios", ["Gorros", "Mitones", "Pañuelos"]),
]


def shade(cell, fill):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = tcPr.find(qn('w:shd'))
    if shd is None:
        shd = OxmlElement('w:shd')
        tcPr.append(shd)
    shd.set(qn('w:fill'), fill)


def borders(cell, color='D9D3CC', size='6'):
    tc = cell._tc
    tcPr = tc.get_or_add_tcPr()
    tb = tcPr.first_child_found_in('w:tcBorders')
    if tb is None:
        tb = OxmlElement('w:tcBorders')
        tcPr.append(tb)
    for edge in ('top', 'left', 'bottom', 'right', 'insideH', 'insideV'):
        tag = 'w:' + edge
        element = tb.find(qn(tag))
        if element is None:
            element = OxmlElement(tag)
            tb.append(element)
        element.set(qn('w:val'), 'single')
        element.set(qn('w:sz'), size)
        element.set(qn('w:space'), '0')
        element.set(qn('w:color'), color)


def set_cell_text(cell, text, bold=False, color='2F2925', size=9.5):
    cell.text = ''
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(0)
    p.paragraph_format.space_before = Pt(0)
    run = p.add_run(text)
    run.bold = bold
    run.font.name = 'Aptos'
    run.font.size = Pt(size)
    run.font.color.rgb = RGBColor.from_string(color)
    cell.vertical_alignment = WD_CELL_VERTICAL_ALIGNMENT.CENTER


doc = Document()
sec = doc.sections[0]
sec.orientation = WD_ORIENT.LANDSCAPE
sec.page_width, sec.page_height = sec.page_height, sec.page_width
sec.top_margin = Inches(0.55)
sec.bottom_margin = Inches(0.55)
sec.left_margin = Inches(0.6)
sec.right_margin = Inches(0.6)

styles = doc.styles
styles['Normal'].font.name = 'Aptos'
styles['Normal'].font.size = Pt(10)
styles['Normal'].font.color.rgb = RGBColor(47, 41, 37)
if 'Small Note' not in styles:
    st = styles.add_style('Small Note', WD_STYLE_TYPE.PARAGRAPH)
    st.font.name = 'Aptos'
    st.font.size = Pt(8.5)
    st.font.color.rgb = RGBColor(104, 96, 88)

p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_after = Pt(3)
r = p.add_run('CATÁLOGO DE CÓDIGOS DE PRODUCTOS')
r.bold = True
r.font.name = 'Aptos Display'
r.font.size = Pt(19)
r.font.color.rgb = RGBColor(107, 48, 28)

p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
p.paragraph_format.space_after = Pt(12)
r = p.add_run('Ascencio Perú · categorías y subcategorías comerciales')
r.italic = True
r.font.name = 'Aptos'
r.font.size = Pt(10)
r.font.color.rgb = RGBColor(112, 101, 93)

intro = doc.add_paragraph()
intro.paragraph_format.space_after = Pt(9)
intro.add_run('Formato de código: ').bold = True
intro.add_run('PREFIJO-NÚMERO. El prefijo identifica la categoría y la numeración identifica el producto o subcategoría dentro de ella. ')
intro.add_run('La composición, gramaje, stock y fotografías se completan después en la ficha del producto.')

rows = 1 + sum(len(items) for _, _, items in groups)
table = doc.add_table(rows=rows, cols=3)
table.alignment = WD_TABLE_ALIGNMENT.CENTER
table.autofit = False
table.style = 'Table Grid'
widths = [Inches(1.55), Inches(2.35), Inches(6.8)]
headers = ['Código', 'Categoría', 'Producto / subcategoría']
for i, h in enumerate(headers):
    cell = table.rows[0].cells[i]
    cell.width = widths[i]
    shade(cell, '6B301C')
    borders(cell, '6B301C', '8')
    set_cell_text(cell, h, bold=True, color='FFFFFF', size=10)
    cell.paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
table.rows[0]._tr.get_or_add_trPr().append(OxmlElement('w:tblHeader'))

row_idx = 1
for group_index, (prefix, category, products) in enumerate(groups):
    fill = 'F7F1EB' if group_index % 2 == 0 else 'FCFAF8'
    for n, product in enumerate(products, 1):
        values = [f'{prefix}-{n:03d}', category, product]
        for col, value in enumerate(values):
            cell = table.rows[row_idx].cells[col]
            cell.width = widths[col]
            shade(cell, fill)
            borders(cell)
            set_cell_text(cell, value, bold=(col == 0), size=9.5)
            if col == 0:
                cell.paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
        row_idx += 1

doc.add_paragraph()
note = doc.add_paragraph(style='Small Note')
note.paragraph_format.space_before = Pt(3)
note.add_run('Nota: ').bold = True
note.add_run('el catálogo fuente incluye la categoría Caftan, pero no indica un modelo. Por eso se deja CAF-001 como registro provisional “Sin modelo definido”, listo para reemplazarlo cuando se registre el primer producto.')

foot = doc.add_paragraph(style='Small Note')
foot.alignment = WD_ALIGN_PARAGRAPH.RIGHT
foot.add_run('Documento de referencia · 22 de octubre de 2026')

doc.save(OUT)
print(OUT)
