# zigvirt

A minimalistic register-based virtual machine written in **Zig 0.17**. It runs programs made of fixed-format instructions (an opcode, a result register and two operands) in a FDE loop.

## Running

```sh
zig run src/main.zig
```

The structure is very simple. `src/main.zig` is the entry point and includes example programs, `src/vm.zig` contains the VM state and decoder, and `src/Operations.zig` defines the instructions.

## How it works

**Registers.** There are 16 general-purpose 32-bit registers labelled R0 to R15. Arithmetic only works on registers, so values in memory must be loaded first.

**Program counter (PC).** Holds the index of the current instruction and goes up by one after each. Jumps set it to `target - 1` so that this increment lands on the target.

**Compare flag.** `CMP` stores either -1, 0 or 1 (less, equal, greater). Conditional jumps such as `JEQ` and `JLT` read it the cmp flag, which is how loops and branches are built.

**Memory.** 64KB, byte-addressable. Registers are 4 bytes wide, so `STOREMEM` and `LOADMEM` copy 4 bytes, and consecutive values need addresses 4 apart to avoid overlapping.

**Stack and stack pointer (SP).** The stack is separate from main memory and grows upwards. `PUSH` copies a register to the top and increments SP and `POP` removes the top value and decrements it. SP is therefore the index of the next free slot.

**Function calls.** `CALL` pushes the return address (`PC + 1`) and jumps. `RET` pops that address back into PC. Because the stack is LIFO nested calls return in the right order. A function must pop everything it pushed before `RET`, or the wrong value is used as the return address.

## Instructions

| Group | Opcodes |
|---|---|
| Arithmetic | `ADD` `SUB` `MUL` `DIV` |
| Data | `LOAD` `LOADMEM` `STOREMEM` `PUSH` `POP` |
| Control flow | `CMP` `JMP` `JEQ` `JNE` `JGT` `JLT` `JGE` `CALL` `RET` `HALT` |
| Debugging | `REGDBG` (registers and stack) `MEMDBG` (hex dump) |

## Use cases
A simple VM like this can be used for a variety of things, mainly:
- running code in different languages embedded or sandboxed within other software such as **Lua**
- obfuscating software by providing a custom instruction set, making it more difficult to reverse engineer
- cross platform execution, allowing the same code to be ran on different architectures or platforms given an implementation of the vm is written for the platform (e.g. **JVM**, **.NET**)

## Example Usage

A simple Fibonacci sequence program:

```zig
// define program
var fibonacciProgram: [12]Instruction = .{
    // Fibonacci
    Instruction{ .opcode = .LOAD, .operand1 = 1, .operand2 = 0, .result_reg = 0 }, // first digit
    Instruction{ .opcode = .LOAD, .operand1 = 2, .operand2 = 0, .result_reg = 1 }, // second digit

    // Counter
    Instruction{ .opcode = .LOAD, .operand1 = 0, .operand2 = 0, .result_reg = 2 }, // current iteration
    Instruction{ .opcode = .LOAD, .operand1 = 10, .operand2 = 0, .result_reg = 3 }, // max iterations
    Instruction{ .opcode = .LOAD, .operand1 = 1, .operand2 = 0, .result_reg = 4 }, // how much to increment by

    Instruction{ .opcode = .ADD, .operand1 = 0, .operand2 = 1, .result_reg = 1 }, // calculate next iterations 2nd digit by adding two digits together
    Instruction{ .opcode = .SUB, .operand1 = 1, .operand2 = 0, .result_reg = 0 }, // calculate next iterations 1st digit by subtracting new 2nd digit from old 1st digit
    Instruction{ .opcode = .ADD, .operand1 = 2, .operand2 = 4, .result_reg = 2 }, // increment current iteration counter
    Instruction{ .opcode = .CMP, .operand1 = 2, .operand2 = 3, .result_reg = 0 }, // check if at max iterations
    Instruction{ .opcode = .REGDBG, .operand1 = 0, .operand2 = 0, .result_reg = 0 }, // print debug information
    Instruction{ .opcode = .JLT, .operand1 = 5, .operand2 = 0, .result_reg = 0 }, // jump to instruction 5 if not
    Instruction{ .opcode = .HALT, .operand1 = 0, .operand2 = 0, .result_reg = 0 }, // stop program
};

// create allocator for initialising memory and the stack
var arena_alloc = std.heap.ArenaAllocator.init(std.heap.page_allocator);
defer arena_alloc.deinit();

// create vm, load the program and execute it
const vm = try VM.init(arena_alloc.allocator());
vm.loadProgram(&printAsciiString);
vm.execute();
```

More examples are available in the main source file.
## Notes

I've previously encountered process-level virtual machines when reverse engineering specific software, so I wanted to experiment with creating my own and look into Zig as a language. A large majourity of the structure is inspired by *Ziglet* which I give full credit to.

## Screenshots

Fibonacci sequence (Check R0 and R1):

<img src="./images/fibonacci.png" alt="drawing" width="800"/>

Putting strings into memory:

<img src="./images/asciiInMemory.png" alt="drawing" width="800"/>