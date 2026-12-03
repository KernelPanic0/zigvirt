const std = @import("std");
const Io = std.Io;
const zigvirt = @import("zigvirt");
const Instruction = @import("vm.zig").Instruction;
const VM = @import("vm.zig").VM;
const OpCode = @import("vm.zig").OpCode;

// memory

pub fn main() !void {
    // var testProgram: [5]Instruction = .{
    //     Instruction{ .opcode = .LOAD, .operand1 = 20, .operand2 = 0, .result_reg = 0 },
    //     Instruction{ .opcode = .LOAD, .operand1 = 6, .operand2 = 0, .result_reg = 1 },
    //     Instruction{ .opcode = .DIV, .operand1 = 0, .operand2 = 1, .result_reg = 2 },
    //     Instruction{ .opcode = .LOAD, .operand1 = 3, .operand2 = 0, .result_reg = 3 },
    //     Instruction{ .opcode = .CMP, .operand1 = 2, .operand2 = 3, .result_reg = 4 },
    // };

    // var fibonacciProgram: [12]Instruction = .{
    //     // Fibonacci
    //     Instruction{ .opcode = .LOAD, .operand1 = 1, .operand2 = 0, .result_reg = 0 }, // first digit
    //     Instruction{ .opcode = .LOAD, .operand1 = 2, .operand2 = 0, .result_reg = 1 }, // second digit

    //     // Counter
    //     Instruction{ .opcode = .LOAD, .operand1 = 0, .operand2 = 0, .result_reg = 2 }, // current iteration
    //     Instruction{ .opcode = .LOAD, .operand1 = 10, .operand2 = 0, .result_reg = 3 }, // max iterations
    //     Instruction{ .opcode = .LOAD, .operand1 = 1, .operand2 = 0, .result_reg = 4 }, // how much to increment by

    //     Instruction{ .opcode = .ADD, .operand1 = 0, .operand2 = 1, .result_reg = 1 }, // calculate next iterations 2nd digit by adding two digits together
    //     Instruction{ .opcode = .SUB, .operand1 = 1, .operand2 = 0, .result_reg = 0 }, // calculate next iterations 1st digit by subtracting new 2nd digit from old 1st digit
    //     Instruction{ .opcode = .ADD, .operand1 = 2, .operand2 = 4, .result_reg = 2 }, // increment current iteration counter
    //     Instruction{ .opcode = .CMP, .operand1 = 2, .operand2 = 3, .result_reg = 0 }, // check if at max iterations
    //     Instruction{ .opcode = .REGDBG, .operand1 = 0, .operand2 = 0, .result_reg = 0 }, // print debug information
    //     Instruction{ .opcode = .JLT, .operand1 = 5, .operand2 = 0, .result_reg = 0 }, // jump to instruction 5 if not
    //     Instruction{ .opcode = .HALT, .operand1 = 0, .operand2 = 0, .result_reg = 0 }, // stop program
    // };

    // var memoryTestProgram: [10]Instruction = .{
    //     Instruction{ .opcode = .LOAD, .operand1 = 20, .operand2 = 0, .result_reg = 0 },
    //     Instruction{ .opcode = .LOAD, .operand1 = 6, .operand2 = 0, .result_reg = 1 },

    //     Instruction{ .opcode = .STOREMEM, .operand1 = 1, .operand2 = 0, .result_reg = 0 }, // store register 1's data into memory at address 0
    //     Instruction{ .opcode = .LOAD, .operand1 = 100, .operand2 = 0, .result_reg = 1 }, // overwrite register 1 with 100
    //     Instruction{ .opcode = .LOADMEM, .operand1 = 0, .operand2 = 0, .result_reg = 1 }, // load from address 0 and overwrite register 1 with original value

    //     Instruction{ .opcode = .DIV, .operand1 = 0, .operand2 = 1, .result_reg = 2 },
    //     Instruction{ .opcode = .LOAD, .operand1 = 3, .operand2 = 0, .result_reg = 3 },
    //     Instruction{ .opcode = .CMP, .operand1 = 2, .operand2 = 3, .result_reg = 4 },
    //     Instruction{ .opcode = .MEMDBG, .operand1 = 0, .operand2 = 200, .result_reg = 0 }, // stop program
    //     Instruction{ .opcode = .HALT, .operand1 = 0, .operand2 = 0, .result_reg = 0 }, // stop program
    // };

    // var printAsciiString: [14]Instruction = .{
    //     Instruction{ .opcode = .LOAD, .operand1 = 72, .operand2 = 0, .result_reg = 0 }, // H
    //     Instruction{ .opcode = .LOAD, .operand1 = 101, .operand2 = 0, .result_reg = 1 }, // e
    //     Instruction{ .opcode = .LOAD, .operand1 = 108, .operand2 = 0, .result_reg = 2 }, // l
    //     Instruction{ .opcode = .LOAD, .operand1 = 108, .operand2 = 0, .result_reg = 3 }, // l
    //     Instruction{ .opcode = .LOAD, .operand1 = 111, .operand2 = 0, .result_reg = 4 }, // o
    //     Instruction{ .opcode = .LOAD, .operand1 = 33, .operand2 = 0, .result_reg = 5 }, // !

    //     Instruction{ .opcode = .STOREMEM, .operand1 = 0, .operand2 = 0, .result_reg = 0 }, // H
    //     Instruction{ .opcode = .STOREMEM, .operand1 = 1, .operand2 = 1, .result_reg = 1 }, // e
    //     Instruction{ .opcode = .STOREMEM, .operand1 = 2, .operand2 = 2, .result_reg = 2 }, // l
    //     Instruction{ .opcode = .STOREMEM, .operand1 = 3, .operand2 = 3, .result_reg = 3 }, // l
    //     Instruction{ .opcode = .STOREMEM, .operand1 = 4, .operand2 = 4, .result_reg = 4 }, // o
    //     Instruction{ .opcode = .STOREMEM, .operand1 = 5, .operand2 = 5, .result_reg = 5 }, // !

    //     Instruction{ .opcode = .MEMDBG, .operand1 = 0, .operand2 = 200, .result_reg = 0 }, // stop program
    //     Instruction{ .opcode = .HALT, .operand1 = 0, .operand2 = 0, .result_reg = 0 }, // stop program
    // };

    // var stackTestProgram: [6]Instruction = .{
    //     Instruction{ .opcode = .LOAD, .operand1 = 72, .operand2 = 0, .result_reg = 0 },
    //     Instruction{ .opcode = .PUSH, .operand1 = 0, .operand2 = 0, .result_reg = 0 },
    //     Instruction{ .opcode = .LOAD, .operand1 = 0, .operand2 = 0, .result_reg = 0 },
    //     Instruction{ .opcode = .POP, .operand1 = 0, .operand2 = 0, .result_reg = 0 },
    //     Instruction{ .opcode = .REGDBG, .operand1 = 0, .operand2 = 0, .result_reg = 0 },

    //     Instruction{ .opcode = .HALT, .operand1 = 0, .operand2 = 0, .result_reg = 0 }, // stop program
    // };

    var callRetTest: [10]Instruction = .{
        Instruction{ .opcode = .LOAD, .operand1 = 665, .operand2 = 0, .result_reg = 0 }, // number 1
        Instruction{ .opcode = .LOAD, .operand1 = 672, .operand2 = 0, .result_reg = 1 }, // number 2
        Instruction{ .opcode = .LOAD, .operand1 = 1337, .operand2 = 0, .result_reg = 2 }, // expected result

        Instruction{ .opcode = .CALL, .operand1 = 5, .operand2 = 0, .result_reg = 0 }, // call function that adds 2 numbers together
        Instruction{ .opcode = .CMP, .operand1 = 3, .operand2 = 2, .result_reg = 0 },
        Instruction{ .opcode = .JEQ, .operand1 = 8, .operand2 = 0, .result_reg = 0 },


        Instruction{ .opcode = .ADD, .operand1 = 0, .operand2 = 1, .result_reg = 3 },
        Instruction{ .opcode = .RET, .operand1 = 0, .operand2 = 0, .result_reg = 0 },

        Instruction{ .opcode = .REGDBG, .operand1 = 0, .operand2 = 0, .result_reg = 0 },
        Instruction{ .opcode = .HALT, .operand1 = 0, .operand2 = 0, .result_reg = 0 }, // stop program
    };
    var arena_alloc = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena_alloc.deinit();

    const vm = try VM.init(arena_alloc.allocator());
    vm.loadProgram(&callRetTest);
    vm.execute();

    std.debug.print("The result is {d}.\n", .{vm.registers[1]});
}
