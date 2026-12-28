"""Rebuild or --check vectors from untouched Figma SVGs with an isolated compiler."""
from pathlib import Path
import os,shutil,subprocess,tempfile,sys
r=Path(__file__).resolve().parents[6];h=Path(__file__).resolve().parent
dart=os.environ.get('BONDE_DART_BIN','dart')
with tempfile.TemporaryDirectory(prefix='bonde-wordmark-compiler-') as work:
 work=Path(work)
 for name in ['pubspec.yaml','pubspec.lock']:shutil.copyfile(h/'compiler'/name,work/name)
 subprocess.run([dart,'pub','get','--offline'],cwd=work,check=True,stdout=subprocess.DEVNULL)
 for name in ['receipt','about']:
  source=r/f'assets/logo/{name}-wordmark.svg';output=work/f'{name}.vec';target=source.with_suffix('.svg.vec')
  subprocess.run([dart,'run','vector_graphics_compiler','-i',str(source),'-o',str(output)],cwd=work,check=True)
  if '--check' in sys.argv:assert output.read_bytes()==target.read_bytes(),name
  else:shutil.copyfile(output,target)
  print('PASSoriginal SVG compile matches' if '--check' in sys.argv else 'BUILT',name)
