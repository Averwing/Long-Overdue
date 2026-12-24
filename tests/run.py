# Runs every test: python3 tests/run.py
import glob, os, subprocess, sys
here = os.path.dirname(os.path.abspath(__file__))
bad = 0
for t in sorted(glob.glob(here + '/test_*.py')):
    r = subprocess.run([sys.executable, t], cwd=here, capture_output=True, text=True)
    print('ok  ' if r.returncode == 0 else 'FAIL', os.path.basename(t))
    if r.returncode: bad += 1; print(r.stdout[-1500:], r.stderr[-3000:])
sys.exit(bad > 0)
