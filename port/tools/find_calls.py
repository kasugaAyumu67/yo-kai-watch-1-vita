# Busca invocaciones a lxpNativeFunc.* en el dex y muestra la clase/método que llama.
import logging, sys
logging.disable(logging.CRITICAL)
from androguard.misc import AnalyzeDex

_, _, dx = AnalyzeDex(sys.argv[1])
hits = []
for ma in dx.get_methods():
    if ma.is_external():
        continue
    em = ma.get_method()
    code = getattr(em, 'code', None)
    if code is None:
        continue
    for ins in code.get_bc().get_instructions():
        out = ins.get_output()
        if 'lxpNativeFunc' in out:
            hits.append((em.get_class_name(), em.get_name(), ins.get_name(), out[:160]))
for h in hits:
    print(' | '.join(h))
print('total', len(hits))
