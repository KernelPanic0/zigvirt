const std = @import("std");
const Instructions = @import("Operations.zig").Instructions;

pub const OpCode = enum { HALT, LOAD, ADD, SUB, MUL, DIV, CMP, JMP, JEQ, JNE, JGT, JLT, JGE, DBG };
pub const Instruction = struct {
    opcode: OpCode,
    result_reg: u8,
    operand1: u32,
    operand2: u32,
};

fn decode(instruction: Instruction, vm: *VM) void {
    switch (instruction.opcode) {
        .HALT => {
            vm.running = false;
        },

        .LOAD => {
            Instructions.load(vm.registers[0..], instruction.result_reg, instruction.operand1);
        },

        .ADD => {
            Instructions.add(vm.registers[0..], instruction.result_reg, @intCast(instruction.operand1), @intCast(instruction.operand2));
        },

        .SUB => {
            Instructions.sub(vm.registers[0..], instruction.result_reg, @intCast(instruction.operand1), @intCast(instruction.operand2));
        },

        .MUL => {
            Instructions.mul(vm.registers[0..], instruction.result_reg, @intCast(instruction.operand1), @intCast(instruction.operand2));
        },

        .DIV => {
            Instructions.div(vm.registers[0..], instruction.result_reg, @intCast(instruction.operand1), @intCast(instruction.operand2));
        },

        .CMP => {
            Instructions.cmp(vm.registers[0..], vm, @intCast(instruction.operand1), @intCast(instruction.operand2));
        },

        .JMP => {
            Instructions.jmp(vm, @intCast(instruction.operand1));
        },

        .JEQ => {
            Instructions.jeq(vm, @intCast(instruction.operand1));
        },

        .JNE => {
            Instructions.jne(vm, @intCast(instruction.operand1));
        },

        .JGT => {
            Instructions.jgt(vm, @intCast(instruction.operand1));
        },

        .JLT => {
            Instructions.jlt(vm, @intCast(instruction.operand1));
        },

        .JGE => {
            Instructions.jge(vm, @intCast(instruction.operand1));
        },

        .DBG => {
            dumpRegisters(vm);
        },
    }
}

pub const VM = struct {
    registers: [16]u32,
    pc: usize,
    program: []Instruction,
    running: bool,
    cmp_flag: i8,

    pub fn init(allocator: std.mem.Allocator) !*VM {
        const vm = try allocator.create(VM);
        vm.* = VM{
            .registers = @splat(0),
            .pc = 0,
            .program = &[_]Instruction{},
            .running = false,
            .cmp_flag = 0,
        };

        std.log.info("VM initialised", .{});
        return vm;
    }

    pub fn loadProgram(self: *VM, program: []Instruction) void {
        self.program = program;
        std.log.info("Program loaded", .{});
    }

    pub fn execute(self: *VM) void {
        self.running = true;

        while (self.running and self.pc < self.program.len) {
            const current_inst = self.program[self.pc];
            executeInstruction(self, current_inst);

            self.pc += 1;
        }
    }

    fn executeInstruction(self: *VM, instruction: Instruction) void {
        decode(instruction, self);
    }
};

fn dumpRegisters(vm: *const VM) void {
    const log = std.log.debug;

    log("=============", .{});
    log("  REGISTERS", .{});
    log("=============", .{});

    var i: usize = 0;
    while (i < vm.registers.len) : (i += 2) {
        log("R{d}:\t{d}\tR{d}:\t{d}", .{
            i,     vm.registers[i],
            i + 1, vm.registers[i + 1],
        });
    }

    log("=============", .{});
    log("    OTHER", .{});
    log("=============", .{});
    log("PC:\t{d}\tRUNNING:\t{}", .{ vm.pc, vm.running });
    log("CMP:\t{d}", .{vm.cmp_flag});
}
