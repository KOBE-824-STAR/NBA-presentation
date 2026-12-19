from pypdf import PdfReader,PdfWriter
from pypdf.generic import DecodedStreamObject, NameObject
from pathlib import Path
import subprocess,sys
cm=Path(subprocess.check_output(['kpsewhich','-var-value=TEXMFDIST']).decode().strip())/'fonts/cmap/adobemapping/mapping-resources-pdf/pdf2unicode/Adobe-GB1-UCS2'
for src in ('main','notes'):
    file=Path(sys.argv[1] if len(sys.argv)>1 else '.')/(src+'.pdf')
    r=PdfReader(file)
    w=PdfWriter(clone_from=r)
    stream=DecodedStreamObject()
    stream.set_data(cm.read_bytes())
    ref=w._add_object(stream.flate_encode())
    count=0
    for p in w.pages:
        for v in p['/Resources']['/Font'].values():
            f=v.get_object()
            if '/ToUnicode' not in f and '/DescendantFonts' in f and f['/DescendantFonts'][0].get_object()['/CIDSystemInfo']['/Ordering']=='GB1':
                f[NameObject('/ToUnicode')]=ref
                count+=1
    w.write(src+'-CN.pdf')
    t=PdfReader(src+'-CN.pdf').pages[0].extract_text()
    print(src,count,t[:45].replace('\n',''))
