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

    var fibonacciProgram: [11]Instruction = .{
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
        Instruction{ .opcode = .DBG, .operand1 = 0, .operand2 = 0, .result_reg = 0 }, // print debug information
        Instruction{ .opcode = .JLT, .operand1 = 5, .operand2 = 0, .result_reg = 0 }, // jump to instruction 5 if not
    };

    var arena_alloc = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena_alloc.deinit();

    const vm = try VM.init(arena_alloc.allocator());
    vm.loadProgram(&fibonacciProgram);
    vm.execute();

    std.debug.print("The result is {d}.\n", .{vm.registers[1]});
}
