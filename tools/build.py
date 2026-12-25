"""Rebuild Kromka without the original DCC files or a Windows export template.

The update is a PCK v4 directory + new files. Its asset offsets point into an
unchanged copy of the original PCK placed immediately after the update. This
lets Windows assemble the release with a plain binary copy, without a runtime
patcher. Nothing reads from the old directory, scripts or project settings.
"""
import argparse
import hashlib
import io
import re
from pathlib import Path
import shutil
import struct
import zipfile

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / 'game'
OUT = ROOT / 'build'
BASE_ZIP = '07fa3ff5cda272fe7a1495568c33c932f39e2e3e6fdd47dd6d1646910a975fe8'
BASE_PCK = '1b57322ceacc991021a27ae3b96602139f242545768f263763752e8f37083e40'
BASE_EXE = 'd34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562'
HEADER = struct.Struct('<4sIIIIIQQ72x')
ENTRY = struct.Struct('<QQ16sI')


def sha(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def get_base():
    OUT.mkdir(exist_ok=True)
    base = OUT / 'base'
    base.mkdir(exist_ok=True)
    pck, exe = base / 'Kromka98.pck', base / 'Kromka98.exe'
    if not (pck.exists() and exe.exists() and sha(pck) == BASE_PCK and sha(exe) == BASE_EXE):
        combined = base / 'original.zip'
        with combined.open('wb') as dst:
            for n in range(1, 4):
                with (ROOT / f'Kromka98_Win64.zip.{n:03}').open('rb') as src:
                    shutil.copyfileobj(src, dst)
        if sha(combined) != BASE_ZIP:
            raise ValueError('Damaged or missing 0.2.0 base')
        with zipfile.ZipFile(combined) as z:
            for path in (pck, exe):
                z.extract(path.name, base)
        if sha(pck) != BASE_PCK or sha(exe) != BASE_EXE:
            raise ValueError('Unexpected executable or assets')
    return pck, exe


def directory(f):
    magic, version, major, minor, patch, flags, start, index = HEADER.unpack(f.read(HEADER.size))
    if (magic, version, major, minor, patch, flags) != (b'GDPC', 4, 4, 7, 2, 2):
        raise ValueError('Expected an unencrypted Godot 4.7.2 pack')
    f.seek(index)
    entries = {}
    for _ in range(int.from_bytes(f.read(4), 'little')):
        name = f.read(int.from_bytes(f.read(4), 'little')).rstrip(b'\0').decode()
        offset, size, digest, flags = ENTRY.unpack(f.read(ENTRY.size))
        if flags or name in entries:
            raise ValueError(name)
        entries[name] = (offset + start, size, digest)
    return entries


def base_assets(path):
    with path.open('rb') as f:
        return {k: v for k, v in directory(f).items() if k.startswith(('assets/', '.godot/imported/'))
                or k in ('.godot/global_script_class_cache.cfg', '.godot/uid_cache.bin')}


def sources():
    for path in sorted(GAME.rglob('*')):
        if path.is_file() and path.suffix in {'.gd', '.gdshader', '.tscn', '.godot', '.json', '.ogg', '.bin'}:
            name = path.relative_to(GAME).as_posix()
            if not name.startswith('.'):
                yield name, path


def align(f):
    f.write(bytes(-f.tell() % 16))


def update(assets):
    f = io.BytesIO()
    f.write(bytes(HEADER.size))
    entries = {}
    for name, path in sources():
        buf = path.read_bytes()
        entries[name] = (f.tell(), len(buf), hashlib.md5(buf).digest())
        f.write(buf)
        align(f)
    index = f.tell()
    entries.update(assets)
    f.write(struct.pack('<I', len(entries)))
    positions = {}
    for name, (offset, size, digest) in sorted(entries.items()):
        key = name.encode('utf-8')
        key += bytes(-len(key) % 4)
        f.write(struct.pack('<I', len(key)))
        f.write(key)
        if name in assets:
            positions[name] = f.tell()
        f.write(ENTRY.pack(offset - HEADER.size, size, digest, 0))
    align(f)
    prefix_size = f.tell()
    for name, pos in positions.items():
        f.seek(pos)
        f.write(struct.pack('<Q', prefix_size + assets[name][0] - HEADER.size))
    f.seek(0)
    f.write(HEADER.pack(b'GDPC', 4, 4, 7, 2, 2, HEADER.size, index))
    return f.getvalue()


def prepare_dev(pck, assets):
    # Recreate a runtime tree. Do not reimport exported assets in the editor.
    dev = OUT / 'run'
    with pck.open('rb') as f:
        for name, (pos, length, digest) in assets.items():
            dest = dev / name
            dest.parent.mkdir(parents=True, exist_ok=True)
            if dest.exists() and hashlib.md5(dest.read_bytes()).digest() == digest:
                continue
            f.seek(pos)
            dest.write_bytes(f.read(length))
    for name, path in sources():
        (dev / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, dev / name)
    print('godot --path', dev)


def build(release):
    pck, exe = get_base()
    assets = base_assets(pck)
    prefix = update(assets)
    folder = OUT / 'Kromka98'
    folder.mkdir(exist_ok=True)
    game = folder / pck.name
    with game.open('wb') as dst, pck.open('rb') as src:
        dst.write(prefix)
        shutil.copyfileobj(src, dst)
    shutil.copyfile(exe, folder / exe.name)
    with game.open('rb') as f:
        entries = directory(f)
        for name, (pos, length, digest) in entries.items():
            f.seek(pos)
            if hashlib.md5(f.read(length)).digest() != digest:
                raise ValueError(f'Bad resource: {name}')
    print(len(entries), 'files verified', len(prefix), 'byte update')
    print(sha(game), game)
    if release:
        make_release(folder, prefix)


def make_release(folder, prefix):
    patch = ROOT / 'Kromka98_Update.k98'
    patch.write_bytes(prefix)
    dist = ROOT / 'dist'
    dist.mkdir(exist_ok=True)
    version = re.search(r'config/version="([0-9.]+)"', (GAME / 'project.godot').read_text())[1]
    script = ROOT / 'Kromka98_Join.cmd'
    text = script.read_text()
    for key, value in [('VERSION', version), ('NEW_SHA', sha(folder / 'Kromka98.pck')), ('PATCH_SHA', sha(patch))]:
        text, count = re.subn(fr'set "{key}=[^"]+"', f'set "{key}={value}"', text)
        if count != 1:
            raise ValueError(f'Invalid installer field {key}')
    script.write_text(text, newline='\r\n')
    patch_zip = dist / f'Kromka98_{version}_Update.zip'
    with zipfile.ZipFile(patch_zip, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for item in (script, patch, ROOT / 'START_RU.txt', ROOT / 'Kromka98_Licenses.zip'):
            z.write(item, item.name)
    shutil.copyfile(patch_zip, ROOT / 'Kromka98_Patch.zip')
    package = dist / f'Kromka98_{version}_Win64.zip'
    with zipfile.ZipFile(package, 'w', zipfile.ZIP_DEFLATED, compresslevel=5) as z:
        for name in ('Kromka98.exe', 'Kromka98.pck'):
            z.write(folder / name, name)
        for name in ('START_RU.txt', 'Kromka98_Licenses.zip'):
            z.write(ROOT / name, name)
    original = [ROOT / f'Kromka98_Win64.zip.{n:03}' for n in (1, 2, 3)]
    entries = [f'{sha(path)}  {path.name}' for path in original + [patch, ROOT / 'Kromka98_Patch.zip']]
    (ROOT / 'SHA256SUMS.txt').write_text('\n'.join(entries) + '\n')
    print(sha(patch_zip), patch_zip)
    print(sha(package), package)
    for zip_path in (package, patch_zip):
        with zipfile.ZipFile(zip_path) as z:
            if z.testzip() is not None:
                raise ValueError(f'Bad release ZIP: {zip_path}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--dev', action='store_true', help='stage an unpacked runtime tree for tests')
    parser.add_argument('--release', action='store_true', help='write Windows ZIP and repository patch')
    args = parser.parse_args()
    if args.dev:
        base, _ = get_base()
        prepare_dev(base, base_assets(base))
    else:
        build(args.release)
