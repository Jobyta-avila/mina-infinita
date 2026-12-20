from pathlib import Path
src=Path(__file__).with_name('exportar-aurea03.py').read_text()
src=src.replace('Aurea03','Volcan04').replace("('Referencia','Haz_de_luz','Polvo_dorado')","('Referencia','Chispas')").replace("  vs,fs,uvs=","  if o.name=='Cascada_de_lava' and mat in ['Magma','Lava','Incandescente']:name+='Flujo'\n  vs,fs,uvs=")
exec(src)
