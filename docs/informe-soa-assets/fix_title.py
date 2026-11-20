from docx import Document
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
p=r'D:\AscencioPeruProyecto\docs\Informe_Implementacion_SOA_Ascencio_Peru.docx';d=Document(p)
for para in d.paragraphs:
 if para.style.name=='Title':
  bd=OxmlElement('w:pBdr')
  for s in ['top','bottom','left','right','between','bar']:
   e=OxmlElement('w:'+s);e.set(qn('w:val'),'nil');bd.append(e)
  para._p.get_or_add_pPr().append(bd)
d.save(p)
