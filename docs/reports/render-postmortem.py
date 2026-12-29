from pathlib import Path
from reportlab.platypus import SimpleDocTemplate,Paragraph,Spacer,Table,TableStyle,KeepTogether
from reportlab.lib import colors
from reportlab.lib.styles import getSampleStyleSheet,ParagraphStyle
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.units import inch
from xml.sax.saxutils import escape
from pypdf import PdfReader
src=Path('docs/reports/incident-postmortem.md').read_text(encoding='utf-8-sig');styles=getSampleStyleSheet(); styles.add(ParagraphStyle(name='BodySmall',parent=styles['BodyText'],fontSize=9,leading=12,spaceAfter=6));styles.add(ParagraphStyle(name='SmallHead',parent=styles['Heading2'],fontSize=12,leading=15,spaceBefore=8,spaceAfter=5));story=[]
for line in src.splitlines():
 line=line.strip()
 if not line or line.startswith('|---'):continue
 if line.startswith('# '):story.append(Paragraph(escape(line[2:]),styles['Title']));continue
 if line.startswith('## '):story.append(Paragraph(escape(line[3:]),styles['SmallHead']));continue
 if line.startswith('|'):
  cells=[escape(x.strip()) for x in line.strip('|').split('|')];story.append(Paragraph(' • '.join(cells),styles['BodySmall']));continue
 line=line.replace('**','').replace('`','');story.append(KeepTogether(Paragraph(escape(line),styles['BodySmall'])))
def footer(c,d):c.setFont('Helvetica',8);c.drawString(45,30,'EDXSO fictional scenario • candidate review pending');c.drawRightString(550,30,str(d.page))
p=Path('docs/reports/incident-postmortem.pdf');SimpleDocTemplate(str(p),pagesize=(595,842),leftMargin=48,rightMargin=48,topMargin=42,bottomMargin=45).build(story,onFirstPage=footer,onLaterPages=footer)
r=PdfReader(str(p));print('PAGES=',len(r.pages));assert 2<=len(r.pages)<=4
for i,page in enumerate(r.pages): print('PAGE',i+1,'CHARS',len(page.extract_text()))
