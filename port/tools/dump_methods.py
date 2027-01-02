# Vuelca el bytecode de métodos concretos, mostrando constantes y llamadas.
import logging, sys
logging.disable(logging.CRITICAL)
from androguard.misc import AnalyzeDex
_, _, dx = AnalyzeDex(sys.argv[1])
wanted = set(sys.argv[2:])
for ma in dx.get_methods():
    if ma.is_external():
        continue
    em = ma.get_method()
    key = em.get_class_name() + '->' + em.get_name()
    if not any(w in key for w in wanted):
        continue
    code = getattr(em, 'code', None)
    if code is None:
        continue
    print('=====', key)
    for ins in code.get_bc().get_instructions():
        print('  ', ins.get_name(), ins.get_output()[:150])
