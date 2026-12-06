# seal-to-pcr

Seals a secret into a persistent TPM handle, bound to the PCR 4 and 7 values
predicted for the next boot by `tpm_futurepcr`.

## Install

Requires `tpm2-tools` (apt) and `tpm_futurepcr` (e.g. installed with pipx).

```bash
sudo make install     # checks tpm_futurepcr, then installs to /usr/local/bin
sudo make uninstall
```

`make check` runs only the check, e.g. after `pipx upgrade tpm-futurepcr` has undone the
oscrypto fix (see Troubleshooting). Set `PREFIX=` or `DESTDIR=` to install elsewhere.

## Troubleshooting

### `tpm_futurepcr` fails with "Error detecting the version of libcrypto"

**Symptom:** the script stops when it calls `tpm_futurepcr`, and the traceback ends with:

    oscrypto.errors.LibraryNotFoundError: Error detecting the version of libcrypto

**Cause:** `tpm_futurepcr` depends on `signify`, which depends on `oscrypto` 1.3.0.
oscrypto reads the OpenSSL version with a regex that allows only one digit per
version part, so versions like OpenSSL 3.5.10 (Debian trixie-security, Dec 2026)
don't match. The bug is in `oscrypto/_openssl/_libcrypto_ctypes.py`, on line 43
(OpenSSL) and line 45 (LibreSSL fallback).

Existing sealed secrets are not affected. The script calls `tpm_futurepcr`
before it evicts or replaces anything.

**Fix:** allow multi-digit version parts on both lines (`\\d` → `\\d+`).
First check that the lines are the ones shown in the comments below:

```bash
F=/usr/local/pipx/venvs/tpm-futurepcr/lib/python3.13/site-packages/oscrypto/_openssl/_libcrypto_ctypes.py
sed -n '43p;45p' "$F"
# version_match = re.search('\\b(\\d\\.\\d\\.\\d[a-z]*)\\b', version_string)
#     version_match = re.search('(?<=LibreSSL )(\\d\\.\\d(\\.\\d)?)\\b', version_string)
sudo sed -i.orig '43,45s/\\\\d\([^+]\)/\\\\d+\1/g' "$F"
tpm_futurepcr --help >/dev/null && echo OK
```

The original file is kept as `_libcrypto_ctypes.py.orig`. Occurrences that are already
fixed are skipped, so it's safe to run twice. Line 49 has a
similar-looking `(\\d)`, but it's correct and should stay as it is.

**Note:** `pipx reinstall` or `pipx upgrade tpm-futurepcr` reinstalls oscrypto
1.3.0 and undoes the fix. Apply it again afterwards.
