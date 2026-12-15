# Hello World — MASM x64 Windows API

A minimal x64 Windows console program written with Microsoft Macro Assembler (MASM). It prints:

~~~text
Hello World, 2026!
~~~

The program calls `GetStdHandle` and `WriteConsoleA` directly while following the Microsoft x64 calling convention.

## Requirements

- Windows 10 or Windows 11
- Visual Studio 2022
- Desktop development with C++
- MSVC `v143` x64/x86 build tools
- Microsoft Macro Assembler (MASM)
- A current Windows SDK

The project must target the **Visual Studio 2022 (`v143`)** platform toolset. The `v145` toolset is not available in Visual Studio 2022.

## Building the Project

1. Open `Project1.slnx` in Visual Studio 2022.
2. Select the `Debug` or `Release` configuration.
3. Select the `x64` platform.
4. Right-click the project and select **Properties**.
5. Under **Configuration Properties > General**, confirm that **Platform Toolset** is set to **Visual Studio 2022 (v143)**.
6. Select **Build > Build Solution**.
7. Run the program with **Debug > Start Without Debugging**.

## Windows x64 Calling Convention

The Microsoft x64 calling convention passes the first four integer or pointer arguments in registers:

| Argument | Register |
|----------|----------|
| First    | `RCX`    |
| Second   | `RDX`    |
| Third    | `R8`     |
| Fourth   | `R9`     |

Additional arguments are passed on the stack.

A function return value is normally placed in `RAX`.

### Shadow Space

Before calling another function, the caller must reserve 32 bytes of shadow space. This space is required even when the called function has fewer than four arguments.

Immediately before a `call`, `RSP` must be aligned to a 16-byte boundary. On entry to a normally called function, `RSP` is eight bytes away from that alignment because the return address has been pushed.

A function that makes calls and does not require additional stack storage commonly reserves 40 bytes:

~~~assembly
sub rsp, 28h

; Function calls

add rsp, 28h
ret
~~~

The exact allocation may be larger when stack arguments or local variables are required.

### Loading Arguments

The first four integer or pointer arguments are loaded into registers:

~~~assembly
mov rcx, firstArgument
mov rdx, secondArgument
mov r8,  thirdArgument
mov r9,  fourthArgument
call FunctionName
~~~

A fifth argument is stored at `[rsp+20h]` immediately before the call:

~~~assembly
mov qword ptr [rsp+20h], fifthArgument
call FunctionName
~~~

## Stack Layout

The meaning of stack offsets changes when `call` pushes the return address.

### Caller immediately before `call`

| Offset       | Content                    |
|--------------|----------------------------|
| `RSP+00h`    | Shadow space               |
| `RSP+20h`    | Fifth argument, if present |
| `RSP+28h`    | Sixth argument, if present |

### Callee immediately after `call`

| Offset       | Content                    |
|--------------|----------------------------|
| `RSP+00h`    | Return address             |
| `RSP+08h`    | Shadow space               |
| `RSP+28h`    | Fifth argument, if present |
| `RSP+30h`    | Sixth argument, if present |

## MASM Syntax

MASM uses directives such as `.data` and `.code`. The `section .data` directive belongs to other assemblers, such as NASM, and should not be used in MASM source.

Example MASM data declarations:

~~~assembly
.data

message BYTE "Hello World, 2026!", 0
messageLength EQU ($ - message) - 1
charactersWritten DWORD ?
~~~

## Windows API Calls

The program uses these Windows API functions:

- `GetStdHandle` obtains the standard output handle.
- `WriteConsoleA` writes the message to the console.

`WriteConsoleA` has five parameters. Its fifth parameter is therefore written to `[rsp+20h]` by the caller before the instruction that calls it.

## Purpose

This project demonstrates:

- Building MASM source with Visual Studio 2022
- Calling Windows APIs from x64 assembly
- Passing arguments through registers and the stack
- Reserving shadow space
- Maintaining required stack alignment