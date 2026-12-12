import os, json
from pathlib import Path

targets = ['/build-foo_mpris/msvc', '/build-foo_mpris/foobard.src']

def entry(path):
  if path.is_dir():
    return { 'type': 'directory', 'name': path.name, 'contents': [entry(e) for e in path.iterdir()] }
  else:
    return { 'type': 'file', 'name': path.name, 'external-contents': str(path) }

def root(pathstr):
  r = entry(Path(pathstr))
  return { 'type': 'directory', 'name': pathstr, 'contents': r['contents'] }

config = { 'version': 0, 'case-sensitive': False, 'roots': [root(t) for t in targets] }
print(json.dumps(config))
