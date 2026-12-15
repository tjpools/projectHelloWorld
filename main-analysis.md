# Ghidra Analysis of `main`

This document explains the Ghidra disassembly of the MASM `main` procedure.

## High-Level Behavior

The function:

1. Allocates stack space.
2. Gets the standard output handle.
3. Verifies that the handle is valid.
4. Writes a 20-byte message to the console.
5. Terminates the process with exit code `0`.

Equivalent C-like pseudocode:

~~~c
void main(void)
{
    HANDLE outputHandle = GetStdHandle(STD_OUTPUT_HANDLE);

    if (outputHandle != NULL &&
        outputHandle != INVALID_HANDLE_VALUE)
    {
        DWORD charactersWritten = 0;

        WriteConsoleA(
            outputHandle,
            message,
            20,
            &charactersWritten,
            NULL);
    }

    ExitProcess(0);
}
~~~

## Stack Allocation

~~~assembly
SUB RSP, 48h
~~~

On normal function entry, `RSP` is eight bytes away from a 16-byte boundary because the return address is already on the stack.

Subtracting `48h`:

- Aligns `RSP` to a 16-byte boundary.
- Provides 32 bytes of shadow space.
- Provides space for the fifth `WriteConsoleA` argument.
- Provides local storage for `charactersWritten`.
- Provides local storage for the console handle.
- Leaves additional padding.

The allocation is valid, although `48h` is larger than strictly necessary for the observed local values.

### Stack Layout After the Allocation

| Offset from current `RSP` | Purpose |
|---------------------------|---------|
| `RSP+00h` through `RSP+1Fh` | Required shadow space |
| `RSP+20h` | Fifth argument to `WriteConsoleA` |
| `RSP+28h` | Local `charactersWritten` value |
| `RSP+30h` | Saved console handle |
| `RSP+38h` through `RSP+47h` | Padding or unused local space |

Ghidra names stack variables relative to the function-entry stack pointer. This is why its names such as `local_20` do not directly match the offsets used after `SUB RSP,48h`.

## Obtaining the Output Handle

~~~assembly
MOV  RCX,-0Bh
CALL GetStdHandle
MOV  qword ptr [RSP+30h],RAX
~~~

`RCX` contains the first function argument. The value `-11` is the Windows `STD_OUTPUT_HANDLE` constant.

`GetStdHandle` returns a `HANDLE` in `RAX`. The handle is also saved at `RSP+30h`, although the function continues using the value already in `RAX`.

## Validating the Handle

~~~assembly
TEST RAX,RAX
JZ   exit

CMP  RAX,-1
JZ   exit
~~~

The two checks detect the documented failure values:

- `NULL`
- `INVALID_HANDLE_VALUE`, represented as `-1`

If either condition is detected, the program skips the console write and exits normally.

## Preparing `WriteConsoleA`

The function has this relevant signature:

~~~c
BOOL WriteConsoleA(
    HANDLE  hConsoleOutput,
    const void *lpBuffer,
    DWORD   numberOfCharsToWrite,
    DWORD  *numberOfCharsWritten,
    void   *reserved);
~~~

### First Argument

~~~assembly
MOV RCX,RAX
~~~

`RCX` receives the console output handle.

### Second Argument

~~~assembly
LEA RDX,[message]
~~~

`RDX` receives the address of the message buffer.

### Third Argument

~~~assembly
MOV R8D,14h
~~~

`R8D` receives the message length. `14h` is decimal `20`.

The message likely contains 18 visible characters plus carriage-return and line-feed characters:

~~~text
Hello World, 2026!\r\n
~~~

### Fourth Argument

~~~assembly
LEA R9,[RSP+28h]
MOV qword ptr [RSP+28h],0
~~~

`R9` receives the address of the local `charactersWritten` value.

`WriteConsoleA` writes a 32-bit `DWORD` through this pointer. Initializing eight bytes is safe because eight bytes were reserved at this location, although initializing a `DWORD` would also be sufficient.

### Fifth Argument

~~~assembly
MOV qword ptr [RSP+20h],0
~~~

Only the first four arguments are passed in registers. The fifth argument is placed on the stack at `RSP+20h`, immediately after the required shadow space.

This argument is the reserved parameter and must be `NULL`.

### API Call

~~~assembly
CALL WriteConsoleA
~~~

The function ignores the returned `BOOL` value, so a console-write failure is not reported.

## Process Termination

~~~assembly
XOR  ECX,ECX
CALL ExitProcess
~~~

`XOR ECX,ECX` sets the first argument to zero. The program therefore terminates with exit code `0`.

`ExitProcess` does not return, so restoring `RSP` is unnecessary on this path.

## Observations

- The function follows the Microsoft x64 calling convention.
- `RSP` is correctly aligned before every API call.
- Shadow space is available for every API call.
- The fifth `WriteConsoleA` argument is correctly passed at `RSP+20h`.
- Both documented `GetStdHandle` failure values are checked.
- The result from `WriteConsoleA` is not checked.
- The saved handle at `RSP+30h` is not subsequently reloaded.
- The `48h` stack allocation is valid but contains unused padding.
- Calling `ExitProcess` means no normal function epilogue is required.

## Possible Learning Improvements

Future versions could demonstrate:

1. Checking the `BOOL` returned by `WriteConsoleA`.
2. Returning a nonzero process exit code after an API failure.
3. Computing the message length from labels instead of embedding `14h`.
4. Reducing unnecessary stack storage.
5. Examining `GetLastError` when an API call fails.