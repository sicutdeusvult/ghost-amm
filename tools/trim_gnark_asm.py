"""Trim shared gnark-crypto assembly include names missed by Go's per-package rewrite."""
import os
import sys

argv = sys.argv[1:]
if (os.path.basename(argv[0]) == 'asm' and '-trimpath' in argv and
        os.environ.get('TOOLEXEC_IMPORTPATH', '').startswith('github.com/consensys/gnark-crypto/')):
    module = 'github.com/consensys/gnark-crypto@v0.22.0'
    source = os.path.join(os.environ['GOMODCACHE'], module)
    if ';' in source or '=>' in source:
        sys.exit('Unsupported Go module path')
    argv[argv.index('-trimpath') + 1] += f';{source}=>{module}'
os.execv(argv[0], argv)
