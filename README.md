# MiniDOS

A tiny real-mode DOS-like operating system for x86, written entirely in FASM assembly. It boots from a 1.44 MB FAT12 floppy and runs `.COM` programs.

| Component | Source | Output | Size |
|---|---|---|---|
| Boot sector | `src/BOOT.ASM` | `BIN/BOOT.BIN` | 512 B |
| Kernel | `src/MINIDOS.ASM` | `BIN/MINIDOS.SYS` | 2183 B |
| Shell | `src/COMMAND.ASM` | `BIN/COMMAND.COM` | 1108 B |

## Requirements

- 80186 or newer CPU
- `fasm`, `mtools`, `qemu-system-i386`

```sh
sudo dnf install fasm mtools qemu-system-x86
sudo apt install fasm mtools qemu-system-x86
```

## Build and run

```sh
./build.sh
./build.sh run
```

The image is written to `IMG/minidos.img`. Extra `BIN/*.COM` files are copied onto it, except `MINIMEM.COM`, which needs `MINIMEM=1 ./build.sh`.

## Shell commands

| Command | Action |
|---|---|
| `DIR [pattern]` | List files |
| `TYPE file` | Print a file |
| `COPY src dst` | Copy a file |
| `REN old new`, `RENAME` | Rename a file |
| `DEL pattern` | Delete files |
| `CD [\]` | Show or change directory (root only) |
| `CLS` | Clear the screen |
| `ECHO [text]` | Print text |
| `VER` | Show the version |

Any other name is run as a `.COM` program.

## System calls

`INT 20h` terminates a program. `INT 21h` takes the function number in `AH`. Errors set `CF` and return a code in `AX`.

| AH | Function |
|---|---|
| `02h` | Write character |
| `08h` | Read key |
| `09h` | Write `$`-terminated string |
| `0Ah` | Buffered input |
| `1Ah` | Set DTA |
| `2Ah`, `2Ch` | Get date, get time |
| `3Bh`, `47h` | Change directory, get directory |
| `3Ch`, `3Dh`, `3Eh` | Create, open, close |
| `3Fh`, `40h` | Read, write |
| `41h`, `56h` | Delete, rename |
| `4Ah` | Resize memory block |
| `4Bh`, `4Ch` | Execute, exit |
| `4Eh`, `4Fh` | Find first, find next |

These are a subset of the DOS calls, not a full implementation.

## Boot process

1. The BIOS loads the boot sector at `0000:7C00`.
2. The boot sector reads `MINIDOS.SYS` to `0060:0000`.
3. The kernel installs `INT 20h` and `INT 21h`, caches the FAT and runs `COMMAND.COM`.
4. The shell shrinks its memory block, and programs load above it.

## Limitations

- 1.44 MB floppy geometry only
- Root directory only
- 4 open files
- `.COM` programs only, up to 65,024 bytes
- New and modified files get no timestamp updates
