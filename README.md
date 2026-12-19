# free-e

[![CI](https://github.com/kleinpanic/free-e/actions/workflows/ci.yml/badge.svg)](https://github.com/kleinpanic/free-e/actions/workflows/ci.yml)

`free` is a clone of the Linux [`free(1)`](https://man7.org/linux/man-pages/man1/free.1.html) utility, reimplemented for macOS as a single Bash script. It reads the Mach VM counters from `vm_stat` plus `sysctl` (`hw.memsize`, `vm.swapusage`) and prints them in the familiar columns:

- **total**: total installed physical RAM
- **used**: memory in use (active + inactive + wired + compressed)
- **free**: unused memory (free + speculative)
- **shared**: always 0 (not exposed by macOS)
- **buff/cache**: file-backed + purgeable pages
- **available**: estimate of memory available for new apps (free + buff/cache)
- **Swap:** total/used/free swap
- **Total:** (optional) RAM + swap

It can also print a "pretty" table of the raw `vm_stat` counters, with an optional summary and legend.

macOS only: it needs `vm_stat` and macOS `sysctl` keys, so it won't run on Linux (which has the real `free` anyway).

---

## Requirements

- **macOS**
- **Bash** (the system `/bin/bash` 3.2 works)
- `vm_stat`, `sysctl`, `awk`, `sed`, `bc` (all ship with macOS)

---

## Installation

```sh
git clone https://github.com/kleinpanic/free-e.git
cd free-e
./install.sh
```

`install.sh`:

1. Uses your Homebrew prefix (`brew --prefix`, e.g. `/opt/homebrew`) if Homebrew is installed, otherwise `/usr/local`.
2. Installs `free.sh` as `<prefix>/bin/free` (mode 755).
3. Installs the man page as `<prefix>/share/man/man1/free.1` (mode 644), so `man free` works.

It only uses `sudo` when the target directory isn't writable by you.

### Manual installation

```sh
sudo install -m 755 free.sh /usr/local/bin/free
sudo install -m 644 free.1 /usr/local/share/man/man1/free.1
```

---

## Usage

```txt
Usage: free [options]
  -b, --bytes          display in bytes
  -k, --kibi           display in KiB (default)
  -m, --mebi           display in MiB
  -g, --gibi           display in GiB
      --si             use SI units (powers of 1000)
  -h, --human          human-readable (auto scale: K/M/G/T)
  -t, --total          show "Total:" line
  -s, --seconds SEC    repeat every SEC seconds
  -v, --vm_stat [1|2]  pretty-print vm_stat:
                         1 → grouped counters only
                         2 → + summary + legend
```

- `-h` overrides `-b/-k/-m/-g`; with `--si` it scales by 1000 instead of 1024.
- `-s` accepts decimals (`-s 0.5`) and runs until you press Ctrl-C.
- An unknown option, or `-s`/`-v` without a valid value, prints the usage and exits 1.
- There is no `--help`; any bad option shows the usage.

---

## Examples

Basic (KiB default):

```sh
$ free
             total       used       free     shared   buff/cache    available
Mem:      16777216   13440000     272000          0      3328000      3600000
Swap:      2097152    1049088    1048064
```

Human-readable:

```sh
$ free -h
             total       used       free     shared   buff/cache    available
Mem:         16.0G      12.8G     265.6M         0B         3.2G         3.4G
Swap:         2.0G       1.0G    1023.5M
```

MiB with a totals line:

```sh
$ free -m -t
             total       used       free     shared   buff/cache    available
Mem:         16384      13125        265          0         3250         3515
Swap:         2048       1024       1023
Total:       18432      14149       1289
```

Totals, refreshed every 2 seconds:

```sh
$ free -s 2 -t
```

Pretty `vm_stat` dump (printed after the normal table):

```sh
$ free -v 1
...
VM_STAT (page size: 16384 bytes)
────────────────────────────────────────────────────────────

Memory Pages:
Metric                                Pages        MiB
Pages free                            12000        187
Pages active                         300000       4687
…

Fault Counters:
…

Page I/O:
…
```

`free -v 2` adds the summary table again and a short legend.

(Numbers above are illustrative.)

---

## Notes

- `used`, `free` and `buff/cache` are computed from separate `vm_stat` counters, and file-backed pages are also part of active/inactive, so the columns don't sum exactly to `total` the way they do on Linux.
- Page counts are converted using the page size `vm_stat` reports in its header (16 KiB on Apple Silicon), falling back to `sysctl hw.pagesize`.

---

## Contributing

1. Fork the repo
2. Create a feature branch: `git checkout -b feature/…`
3. Make sure `shellcheck free.sh install.sh` is clean (CI checks this, lints the man page, and runs `free.sh` on macOS)
4. Submit a pull request

---

## License

[MIT License](LICENSE) © 2025 kleinpanic
