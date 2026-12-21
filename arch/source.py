# decman entry point:  sudo decman --source ~/Projects/MisguidedNix/arch/source.py
# decman remembers the path, so later runs are just `sudo decman`
# (or `misguided update`, which also pulls and takes a snapshot first).
import decman
import misguided

misguided.apply(decman)
