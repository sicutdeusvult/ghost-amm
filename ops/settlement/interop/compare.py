"""Offline cross-version round-trip test for exactly the deployed public SPR files."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'tools'))
from restore_spr import KEY_SIZES
from settlement_inputs import KEYS

PAIRS = {'v0.16.3': 'v0.21.0', 'v0.16.4': 'v0.22.0'}
CURRENT = 'v0.16.4'
OLD = 'v0.16.3'
WARN = 'gnark version (binary) mismatch'
COUNTS = ('constraints', 'internal', 'public', 'secret', 'vk_public')


def check(ok):
    if not ok:
        raise ValueError('unexpected artifact or reader output')


def unique(pairs):
    result = dict(pairs)
    check(len(result) == len(pairs))
    return result


def compare(name, raw, version, output):
    check(len(raw) == KEY_SIZES[name] and hashlib.sha256(raw).hexdigest() == KEYS[name])
    check(len(output) <= 8192)
    lines = re.sub(rb'\x1b\[[0-9;]*m', b'', output).decode('ascii').splitlines()
    payload, = [line.removeprefix('GHOST_READER ') for line in lines if line.startswith('GHOST_READER ')]
    row = json.loads(payload, object_pairs_hook=unique)
    check(set(row) == {'reader', 'crypto', 'object', 'parts', 'artifact', *COUNTS})
    obj = CURRENT if name == 'transfer_eddsa_ring_1_2.key' else OLD
    check(row['reader'] == version and row['crypto'] == PAIRS[version]
          and row['artifact'] == KEYS[name] and row['object'] == obj[1:])
    warnings = [line for line in lines if WARN in line]
    check(len(warnings) == int(version != obj) and len(lines) == 1 + len(warnings))
    if warnings:
        check(version == CURRENT and obj == OLD and
              re.search(r'\bbinary=0\.16\.4\b', warnings[0]) and
              re.search(r'\bobject=0\.16\.3\b', warnings[0]))
    check(all(type(row[k]) is int and 0 < row[k] < 2**31 for k in COUNTS))
    check(set(row['parts']) == {'pk', 'vk', 'cs'})
    offset = 12
    for part in ('pk', 'vk', 'cs'):
        item = row['parts'][part]
        size = item['length']
        check(type(size) is int and size > 0 and offset + size <= len(raw))
        digest = hashlib.sha256(memoryview(raw)[offset:offset+size]).hexdigest()
        check(item['identical'] is True and type(item['written']) is int
              and item['written'] == size and item['source'] == item['encoded'] == digest)
        offset += size
    check(offset == len(raw))
    return dict(object_version=obj[1:], **{k: row[k] for k in COUNTS},
                segments={k: dict(bytes=v['length'], sha256=v['source']) for k,v in row['parts'].items()})


def run(directory, first, second):
    check(len(KEYS) == 4 and KEYS.keys() == KEY_SIZES.keys())
    results = {}
    warnings = reads = 0
    for name in sorted(KEYS):
        path = directory / name
        check(path.is_file() and not path.is_symlink() and path.stat().st_size == KEY_SIZES[name])
        raw = path.read_bytes()
        check(len(raw) == KEY_SIZES[name] and hashlib.sha256(raw).hexdigest() == KEYS[name])
        versions = [CURRENT] if name == 'transfer_eddsa_ring_1_2.key' else [OLD, CURRENT]
        previous = None
        for version in versions:
            binary = first if version == OLD else second
            proc = subprocess.run([binary], input=raw, stdout=subprocess.PIPE,
                                  stderr=subprocess.STDOUT, timeout=180, env={'GOMAXPROCS':'4'})
            check(proc.returncode == 0)
            report = compare(name, raw, version, proc.stdout)
            check(previous is None or previous == report)
            previous = report
            reads += 1
            warnings += int(version[1:] != report['object_version'])
        results[name] = dict(sha256=KEYS[name], readers=versions, **previous)
        del raw
    check((reads,warnings) == (7,3))
    return dict(schema=1, reader_dependencies=PAIRS, keys=results,
                successful_reads=reads, exact_component_round_trips=3*reads,
                version_warnings=warnings, gnark_version_warning=True,
                proof_generation_tested=False, hosted_compatibility_verified=False,
                release='BLOCKED')


if __name__ == '__main__':
    try:
        check(len(sys.argv) == 4)
        result = run(*(Path(x).absolute() for x in sys.argv[1:]))
        print(json.dumps(result, indent=2, sort_keys=True))
    except (ValueError, KeyError, TypeError, OSError, subprocess.SubprocessError):
        sys.exit('SPR reader comparison failed. Release remains blocked.')
