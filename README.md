# TinyC Compiler (TAC_Compiler)

## A minimal C compiler with limited syntax support, built as a coursework project.
## The compiler uses lexical and syntax analysis tools to generate intermediate representations.

### Requirements
#### Linux (Ubuntu/Debian-based)

#### Install dependencies using:
```
sudo apt update
sudo apt install flex bison build-essential
```

### NixOS

### Add the required packages temporarily:
```
nix-shell -p flex bison gcc make
```
### Or include them in your system/environment configuration.

### Build & Run
```
make
```
