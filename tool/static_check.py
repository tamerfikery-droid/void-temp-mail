"""Offline structural checks only, not Dart compilation or Android runtime tests."""
from pathlib import Path
from xml.etree import ElementTree
import ast, struct, re
root=Path(__file__).resolve().parents[1]
for p in root.glob('tool/*.py'): ast.parse(p.read_text())
print('PASS Python tooling syntax')
for p in (root/'android_overlay').rglob('*.xml'): ElementTree.parse(p)
print('PASS Android XML well-formedness')
for p,expected in [('store/play_icon_512.png',(512,512)),('store/feature_graphic_1024x500.png',(1024,500))]:
 raw=(root/p).read_bytes();assert raw[:8]==b'\x89PNG\r\n\x1a\n';assert struct.unpack('>II',raw[16:24])==expected
print('PASS store image dimensions')
# Track delimiters, including Dart interpolations nested in strings. Not a language parser.
def balanced(s):
 stack=[];i=0; quote=None; restore=[];raw=False
 while i<len(s):
  ch=s[i]
  if quote:
   if ch=='\\' and not raw:i+=2;continue
   if s.startswith(quote,i):i+=len(quote);quote=None;raw=False;continue
   if not raw and s.startswith('${',i):stack.append(('{',i));restore.append((len(stack),quote,raw));quote=None;i+=2;continue
   i+=1;continue
  if s.startswith('//',i):j=s.find('\n',i);i=len(s) if j<0 else j+1;continue
  if s.startswith('/*',i):j=s.find('*/',i+2);assert j>=0;i=j+2;continue
  if ch in ('"',"'"):
   quote=ch*3 if s.startswith(ch*3,i) else ch;raw=i>0 and s[i-1]=='r';i+=len(quote);continue
  if ch in '([{':stack.append((ch,i))
  if ch in ')]}':
   assert stack and stack[-1][0]=='([{ ' [')]}'.index(ch)],(i,ch,stack[-5:],s[max(0,i-60):i+40])
   n=len(stack);stack.pop()
   if restore and restore[-1][0]==n:_,quote,raw=restore.pop()
  i+=1
 assert not stack and not quote,(stack,quote)
for p in list((root/'lib').glob('*.dart'))+list((root/'test').glob('*.dart')):
 try: balanced(p.read_text())
 except AssertionError as e: raise AssertionError(f'{p.name}: {e}') from e
print('PASS Dart lexical delimiter checks (not compiler)')
assert 'usesCleartextTraffic="false"' in (root/'android_overlay/app/src/main/AndroidManifest.xml').read_text()
assert 'allowBackup="false"' in (root/'android_overlay/app/src/main/AndroidManifest.xml').read_text()
assert 'followRedirects=false' in (root/'lib/mail.dart').read_text()
assert 'encryptedSharedPreferences:true' in (root/'lib/store.dart').read_text()
print('PASS selected privacy configuration presence checks (not security audit)')
