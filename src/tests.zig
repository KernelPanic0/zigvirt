//! Unit tests for the VM. Run with: zig test src/tests.zig
//!
//! Each test runs a short program and checks the VM's state afterwards.

const std = @import("std");
const vm_mod = @import("vm.zig");
const VM = vm_mod.VM;
const Instruction = vm_mod.Instruction;
const OpCode = vm_mod.OpCode;

const expect = std.testing.expect;
const expectEqual = std.testing.expectEqual;

/// Shorthand for building an instruction.
fn op(opcode: OpCode, result_reg: u8, operand1: u32, operand2: u32) Instruction {
    return .{ .opcode = opcode, .result_reg = result_reg, .operand1 = operand1, .operand2 = operand2 };
}

/// Runs a program on a new VM. The arena owns all of the VM's memory.
fn run(arena: *std.heap.ArenaAllocator, program: []const Instruction) !*VM {
    const allocator = arena.allocator();
    const vm = try VM.init(allocator);
    vm.loadProgram(try allocator.dupe(Instruction, program));
    vm.execute();
    return vm;
}

fn newArena() std.heap.ArenaAllocator {
    return std.heap.ArenaAllocator.init(std.testing.allocator);
}

// --- VM state ---

test "a new VM starts with cleared state" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try VM.init(arena.allocator());

    for (vm.registers) |register| try expectEqual(0, register);
    try expectEqual(0, vm.pc);
    try expectEqual(0, vm.sp);
    try expectEqual(0, vm.stack.items.len);
    try expectEqual(64 * 1024, vm.memory.len);
    try expect(!vm.running);
}

test "HALT stops the program" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 0, 1, 0),
        op(.HALT, 0, 0, 0),
        op(.LOAD, 0, 2, 0), // must not run
    });

    try expectEqual(1, vm.registers[0]);
    try expect(!vm.running);
}

// --- Registers and arithmetic ---

test "LOAD writes only to the chosen register" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 15, 42, 0),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(42, vm.registers[15]);
    for (vm.registers[0..15]) |register| try expectEqual(0, register);
}

test "ADD, SUB, MUL and DIV" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 0, 20, 0),
        op(.LOAD, 1, 6, 0),
        op(.ADD, 2, 0, 1),
        op(.SUB, 3, 0, 1),
        op(.MUL, 4, 0, 1),
        op(.DIV, 5, 0, 1),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(26, vm.registers[2]);
    try expectEqual(14, vm.registers[3]);
    try expectEqual(120, vm.registers[4]);
    try expectEqual(3, vm.registers[5]); // the remainder is discarded
}

test "MUL overwrites the old value in its result register" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 0, 3, 0),
        op(.LOAD, 1, 4, 0),
        op(.LOAD, 2, 100, 0),
        op(.MUL, 2, 0, 1),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(12, vm.registers[2]);
}

test "DIV works when the quotient is larger than the divisor" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 0, 100, 0),
        op(.LOAD, 1, 2, 0),
        op(.DIV, 2, 0, 1),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(50, vm.registers[2]);
}

// --- Comparison and jumps ---

test "CMP sets the compare flag" {
    const cases = [_]struct { a: u32, b: u32, flag: i8 }{
        .{ .a = 1, .b = 2, .flag = -1 },
        .{ .a = 2, .b = 2, .flag = 0 },
        .{ .a = 3, .b = 2, .flag = 1 },
    };

    for (cases) |case| {
        var arena = newArena();
        defer arena.deinit();
        const vm = try run(&arena, &.{
            op(.LOAD, 0, case.a, 0),
            op(.LOAD, 1, case.b, 0),
            op(.CMP, 0, 0, 1),
            op(.HALT, 0, 0, 0),
        });
        try expectEqual(case.flag, vm.cmp_flag);
    }
}

test "jumps are taken only when their condition holds" {
    // Whether each jump should be taken when a < b, a == b and a > b.
    const cases = [_]struct { jump: OpCode, less: bool, equal: bool, greater: bool }{
        .{ .jump = .JMP, .less = true, .equal = true, .greater = true },
        .{ .jump = .JEQ, .less = false, .equal = true, .greater = false },
        .{ .jump = .JNE, .less = true, .equal = false, .greater = true },
        .{ .jump = .JGT, .less = false, .equal = false, .greater = true },
        .{ .jump = .JLT, .less = true, .equal = false, .greater = false },
        .{ .jump = .JGE, .less = false, .equal = true, .greater = true },
    };

    for (cases) |case| {
        const expected = [_]bool{ case.less, case.equal, case.greater };
        for ([_]u32{ 1, 2, 3 }, expected) |a, taken| {
            var arena = newArena();
            defer arena.deinit();
            const vm = try run(&arena, &.{
                op(.LOAD, 0, a, 0),
                op(.LOAD, 1, 2, 0),
                op(.CMP, 0, 0, 1),
                op(case.jump, 0, 5, 0),
                op(.LOAD, 2, 1, 0), // skipped if the jump is taken
                op(.HALT, 0, 0, 0),
            });
            try expectEqual(taken, vm.registers[2] == 0);
        }
    }
}

test "a backwards jump makes a loop (sum of 1 to 10)" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 1, 1, 0), // step
        op(.LOAD, 2, 10, 0), // limit
        op(.ADD, 0, 0, 1), // counter += 1
        op(.ADD, 3, 3, 0), // sum += counter
        op(.CMP, 0, 0, 2),
        op(.JLT, 0, 2, 0),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(55, vm.registers[3]);
}

test "jumping to instruction 0 restarts the program" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 1, 1, 0),
        op(.LOAD, 2, 3, 0),
        op(.ADD, 0, 0, 1),
        op(.CMP, 0, 0, 2),
        op(.JLT, 0, 0, 0),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(3, vm.registers[0]);
}

// --- Memory ---

test "STOREMEM and LOADMEM round trip without disturbing neighbours" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 0, 0xDEADBEEF, 0),
        op(.LOAD, 1, 1234, 0),
        op(.STOREMEM, 0, 0, 0), // R0 -> address 0
        op(.STOREMEM, 0, 1, 4), // R1 -> address 4
        op(.LOADMEM, 2, 0, 0),
        op(.LOADMEM, 3, 4, 0),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(0xDEADBEEF, vm.registers[2]);
    try expectEqual(1234, vm.registers[3]);
}

test "the last 4 bytes of memory are usable" {
    var arena = newArena();
    defer arena.deinit();
    const last = 64 * 1024 - 4;
    const vm = try run(&arena, &.{
        op(.LOAD, 0, 99, 0),
        op(.STOREMEM, 0, 0, last),
        op(.LOADMEM, 1, last, 0),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(99, vm.registers[1]);
}

// --- Stack and function calls ---

test "PUSH and POP are last-in, first-out" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 0, 10, 0),
        op(.LOAD, 1, 20, 0),
        op(.PUSH, 0, 0, 0),
        op(.PUSH, 0, 1, 0),
        op(.POP, 2, 0, 0),
        op(.POP, 3, 0, 0),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(20, vm.registers[2]);
    try expectEqual(10, vm.registers[3]);
    try expectEqual(0, vm.sp);
}

test "PUSH increments SP" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.PUSH, 0, 0, 0),
        op(.PUSH, 0, 0, 0),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(2, vm.sp);
    try expectEqual(2, vm.stack.items.len);
}

test "POP on an empty stack changes nothing" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 0, 7, 0),
        op(.POP, 0, 0, 0),
        op(.HALT, 0, 0, 0),
    });

    try expectEqual(7, vm.registers[0]);
    try expectEqual(0, vm.sp);
}

test "CALL runs a function and RET resumes after the call" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.LOAD, 0, 665, 0),
        op(.LOAD, 1, 672, 0),
        op(.CALL, 0, 5, 0),
        op(.LOAD, 4, 1, 0), // runs after RET
        op(.HALT, 0, 0, 0),
        op(.ADD, 3, 0, 1), // function
        op(.RET, 0, 0, 0),
    });

    try expectEqual(1337, vm.registers[3]);
    try expectEqual(1, vm.registers[4]);
    try expectEqual(0, vm.stack.items.len);
}

test "nested calls return in the right order" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.CALL, 0, 3, 0),
        op(.LOAD, 2, 3, 0),
        op(.HALT, 0, 0, 0),
        op(.CALL, 0, 6, 0), // outer function
        op(.LOAD, 1, 2, 0),
        op(.RET, 0, 0, 0),
        op(.LOAD, 0, 1, 0), // inner function
        op(.RET, 0, 0, 0),
    });

    try expectEqual(1, vm.registers[0]);
    try expectEqual(2, vm.registers[1]);
    try expectEqual(3, vm.registers[2]);
}

test "CALL increments SP, because it pushes the return address" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.CALL, 0, 2, 0),
        op(.HALT, 0, 0, 0),
        op(.HALT, 0, 0, 0), // stop inside the function
    });

    try expectEqual(1, vm.stack.items.len);
    try expectEqual(1, vm.sp);
}

test "RET decrements SP" {
    var arena = newArena();
    defer arena.deinit();
    const vm = try run(&arena, &.{
        op(.CALL, 0, 2, 0),
        op(.HALT, 0, 0, 0),
        op(.RET, 0, 0, 0),
    });

    try expectEqual(0, vm.sp);
}
