"""Regenerate source hash snapshot after dart format. No network/DB write."""
from pathlib import Path
import hashlib
import json

root = Path(__file__).resolve().parents[1]
manifest = root / 'patch_manifest_final_20261211.json'
if not manifest.exists():
    raise SystemExit('Manifest belum ada di root repository.')
data = json.loads(manifest.read_text(encoding='utf-8'))
for item in data['files']:
    path = root / item['path']
    if not path.is_file():
        raise SystemExit('File patch hilang: ' + item['path'])
    content = path.read_bytes()
    item['sha256'] = hashlib.sha256(content).hexdigest()
    item['size_bytes'] = len(content)
data['verification'] = 'HASH REFRESH ONLY; tests/cloud still require separate evidence'
manifest.write_text(json.dumps(data, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
print('Snapshot hashes updated for', len(data['files']), 'files.')
