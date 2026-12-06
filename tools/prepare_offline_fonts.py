from pathlib import Path
import re
p = Path('pubspec.yaml')
s = p.read_text(encoding='utf-8')
entry = '''    - family: SudokuKorean
      fonts:
        - asset: assets/fonts/NotoSansKR-Regular.otf
        - asset: assets/fonts/NotoSansKR-Bold.otf
          weight: 700
'''
if 'family: SudokuKorean' not in s:
    start = re.search(r'^flutter:\s*$', s, re.M)
    assert start, 'Missing flutter section'
    end = re.search(r'^\S', s[start.end():], re.M)
    stop = start.end() + end.start() if end else len(s)
    section = s[start.end():stop]
    fonts = re.search(r'^  fonts:\s*$', section, re.M)
    if fonts:
        pos = start.end() + fonts.end()
        s = s[:pos] + '\n' + entry.rstrip('\n') + s[pos:]
    else:
        s = s[:stop].rstrip() + '\n  fonts:\n' + entry + '\n' + s[stop:]
    p.write_text(s, encoding='utf-8')
# Register the variable Roboto font without replacing existing font entries.
s = Path('pubspec.yaml').read_text(encoding='utf-8')
if 'family: Roboto' not in s:
    s, n = re.subn(r'^  fonts:[ \t]*$', '  fonts:\n    - family: Roboto\n      fonts:\n        - asset: assets/fonts/Roboto.ttf', s, count=1, flags=re.M)
    assert n == 1, 'Missing fonts section'
    Path('pubspec.yaml').write_text(s, encoding='utf-8')
p = Path('lib/main.dart')
s = p.read_text(encoding='utf-8')
if 'SudokuKorean' not in s:
    s, n = re.subn(r'\btheme:\s*ThemeData\(', "theme: ThemeData(\n        fontFamilyFallback: const ['SudokuKorean'],", s, count=1)
    assert n == 1, 'ThemeData not found'
    p.write_text(s, encoding='utf-8')
s = p.read_text(encoding='utf-8')
if not re.search(r"fontFamily:\s*['\"]Roboto['\"]", s):
    s, n = re.subn(r'\btheme:\s*ThemeData\(', "theme: ThemeData(\n        fontFamily: 'Roboto',", s, count=1)
    assert n == 1, 'ThemeData not found'
    p.write_text(s, encoding='utf-8')
p = Path('lib/features/game/game_screen.dart')
s = p.read_text(encoding='utf-8')
if 'scrolledUnderElevation:' not in s:
    s, n = re.subn(r'\bappBar:\s*AppBar\(', 'appBar: AppBar(elevation: 0, scrolledUnderElevation: 0, surfaceTintColor: Colors.transparent, ', s, count=1)
    assert n == 1, 'Game AppBar not found'
    p.write_text(s, encoding='utf-8')
