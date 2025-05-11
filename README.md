# free

`free` is a drop-in clone of the Linux [`free(1)`](https://man7.org/linux/man-pages/man1/free.1.html) utility, reimplemented for macOS. It aggregates native Mach VM statistics (`vm_stat`) and swap usage (`sysctl -n vm.swapusage`) into the familiar columns:

- **total**: total installed physical RAM  
- **used**: memory in use (active + inactive + wired + compressed)  
- **free**: unused memory (free + speculative)  
- **shared**: (always 0; not exposed by macOS)  
- **buff/cache**: file-backed + purgeable pages  
- **available**: estimate of memory available for new apps (free + buff/cache)  
- **Swap:** total/used/free swap on disk  
- **Total:** (optional) sum of RAM + swap

It also supports a “pretty” dump of the raw `vm_stat` counters in table form, plus an optional legend and summary.

---

## Features

- Reports RAM & Swap like Linux `free`  
- Supports the most-popular `free` flags:
  - `-b, --bytes`  
  - `-k, --kibi` (default)  
  - `-m, --mebi`  
  - `-g, --gibi`  
  - `--si` (powers of 1000)  
  - `-h, --human` (auto-scale + unit suffix)  
  - `-t, --total` (show “Total:” line)  
  - `-s, --seconds N` (refresh every N seconds)  
- `-v 1`, `--vm_stat 1`: pretty-print raw VM counters in categories  
- `-v 2`, `--vm_stat 2`: level 1 + summary + legend  

---

## Requirements

- **macOS**  
- **Bash** (with `set -euo pipefail` support)  
- Built-ins: `vm_stat`, `sysctl`, `awk`, `sed`, `printf`  
- **bc** (shipped with macOS)  

---

## Installation

Clone the repo and run the installer:

```sh
git clone https://github.com/kleinpanic/free-e.git
cd macOS-free
chmod +x install.sh free.sh
./install.sh
````

This will:

1. Detect your Homebrew prefix (e.g. `/opt/homebrew/bin`) or fall back to `/usr/local/bin`.
2. Copy & rename `free.sh` → `free` into `$(brew --prefix)/bin` (or `/usr/local/bin`).
3. `chmod 755` the installed executable.

You can then invoke:

```sh
free [options]
```

---

## Manual Installation

If you prefer not to use the installer, simply:

```sh
chmod +x free.sh
sudo cp free.sh /usr/local/bin/free
sudo chmod 755 /usr/local/bin/free
```

---

## Usage

```txt
Usage: free [options]
  -b, --bytes        display in bytes
  -k, --kibi         display in kibibytes (KiB; default)
  -m, --mebi         display in mebibytes (MiB)
  -g, --gibi         display in gibibytes (GiB)
      --si           use SI units (powers of 1000)
  -h, --human        human-readable (auto scale with suffix: K/M/G/T)
  -t, --total        show “Total:” line
  -s, --seconds SEC  repeat every SEC seconds
  -v, --vm_stat N    pretty-print vm_stat:
                       1 → grouped counters only
                       2 → + summary + legend
```

---

## Examples

* **Basic (KiB default):**

  ```sh
  $ free
               total       used       free     shared  buff/cache   available
  Mem:         8192       7400       3000        0       1792        3200
  Swap:        1024         80       944
  ```

* **Human-readable MiB:**

  ```sh
  $ free -m -h
               total       used       free     shared  buff/cache   available
  Mem:          8.0G       7.2G     1.1G        0B       1.7G        3.1G
  Swap:         1.0G      80.0M     0.9G
  ```

* **Show totals & repeat every 2s:**

  ```sh
  $ free -s 2 -t
  ```

* **Pretty `vm_stat` dump (brief):**

  ```sh
  $ free -v 1

  VM_STAT (page size: 4096 bytes)
  ────────────────────────────────────────────────────────────────

  Memory Pages:
  Metric                             Pages       MiB
  Pages free                         69380       271
  Pages active                      507430      1986
  …

  Fault Counters:
  …

  Page I/O:
  …
  ```

* **Full `vm_stat` + summary + legend:**

  ```sh
  $ free -v 2
  ```

---

## Contributing

1. Fork the repo
2. Create a feature branch: `git checkout -b feature/…`
3. Commit your changes & tests
4. Submit a pull request

Please follow POSIX-style Bash and include tests/examples for any new features.

---

## License

[MIT License](LICENSE) © 2025 Kleinpanic


