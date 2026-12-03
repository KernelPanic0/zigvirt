const std = @import("std");
const Instructions = @import("Operations.zig").Instructions;

pub const OpCode = enum { 
    HALT,
    LOAD,
    ADD,
    SUB,
    MUL,
    DIV,
    CMP,
    JMP,
    JEQ,
    JNE,
    JGT,
    JLT,
    JGE,
    STOREMEM,
    LOADMEM,
    PUSH,
    POP,
    CALL,
    RET,
    REGDBG,
    MEMDBG,
};

pub const Instruction = struct {
    opcode: OpCode,
    result_reg: u8,
    operand1: u32,
    operand2: u32,
};

fn decode(instruction: Instruction, vm: *VM) !void {
    switch (instruction.opcode) {
        .HALT => {
            vm.running = false;
        },

        .LOAD => {
            Instructions.load(vm.registers[0..],
            instruction.result_reg,
            instruction.operand1);
        },

        .ADD => {
            Instructions.add(vm.registers[0..],
            instruction.result_reg, @intCast(instruction.operand1),
            @intCast(instruction.operand2));
        },

        .SUB => {
            Instructions.sub(vm.registers[0..],
            instruction.result_reg,
            @intCast(instruction.operand1),
            @intCast(instruction.operand2));
        },

        .MUL => {
            Instructions.mul(vm.registers[0..],
            instruction.result_reg,
            @intCast(instruction.operand1),
            @intCast(instruction.operand2));
        },

        .DIV => {
            Instructions.div(vm.registers[0..],
            instruction.result_reg,
            @intCast(instruction.operand1),
            @intCast(instruction.operand2));
        },

        .CMP => {
            Instructions.cmp(vm.registers[0..],
            vm,
            @intCast(instruction.operand1),
            @intCast(instruction.operand2));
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

        .STOREMEM => {
            try Instructions.storemem(vm, @intCast(instruction.operand1), instruction.operand2);
        },

        .LOADMEM => {
            try Instructions.loadmem(vm, instruction.result_reg, instruction.operand1); // perhaps this is a bad convention..?
        },

        .PUSH => {
            try Instructions.push(vm, instruction.operand1);
        },

        .POP => {
            try Instructions.pop(vm, instruction.result_reg);
        },

        .CALL => {
            try Instructions.call(vm, instruction.operand1);
        },

        .RET => {
            try Instructions.ret(vm);
        },

        .REGDBG => {
            dumpRegisters(vm);
        },

        .MEMDBG => {
            dumpMemory(vm, @intCast(instruction.operand1), @intCast(instruction.operand2));
        },
    }
}

pub const VM = struct {
    registers: [16]u32,
    pc: usize,
    program: []Instruction,
    running: bool,
    cmp_flag: i8,
    stack: std.ArrayList(u32),
    sp: usize,
    memory: []u8,
    memory_size: usize,
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) !*VM {
        const vm = try allocator.create(VM);

        const memory_size = 1024 * 64;
        vm.* = VM{
            .registers = @splat(0),
            .pc = 0,
            .program = &[_]Instruction{},
            .running = false,
            .cmp_flag = 0,
            .stack = std.ArrayList(u32).empty,
            .sp = 0,
            .memory_size = memory_size,
            .memory = try allocator.alloc(u8, memory_size),
            .allocator = allocator,
        };

        std.log.info("VM initialised with {d}KB of memory", .{vm.memory_size / 1024});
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

            self.pc +%= 1;
        }
    }

    fn executeInstruction(self: *VM, instruction: Instruction) void {
        decode(instruction, self) catch |e| {
            std.log.err("Failed to decode instruction: {}", .{e});
        };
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
    log("PC:\t{d}\tHALT:\t{}", .{ vm.pc, !vm.running });
    log("CMP:\t{d}\tSP:\t{}", .{ vm.cmp_flag, vm.sp });

    dumpStack(vm);
}

fn dumpStack(vm: *const VM) void {
    const log = std.log.debug;
    const items = vm.stack.items;

    log("=============", .{});
    log("    STACK", .{});
    log("=============", .{});
    log("DEPTH:\t{d}\tSP:\t{d}", .{ items.len, vm.sp });
    log("=============", .{});

    if (items.len == 0) {
        log("(empty)", .{});
        return;
    }

    log("Index  Hex         Dec", .{});

    // Print top of stack first
    var i: usize = items.len;
    while (i > 0) {
        i -= 1;
        const marker = if (i == items.len - 1) "<- TOP" else "";
        log("{d:>5}  0x{X:0>8}  {d:>10}  {s}", .{ i, items[i], items[i], marker });
    }
}

fn dumpMemory(vm: *const VM, start: usize, len: usize) void {
    const log = std.log.debug;
    const row_size = 16;
    const end = @min(start + len, vm.memory.len);

    log("=============", .{});
    log("   MEMORY", .{});
    log("=============", .{});
    log("SIZE:\t{d} bytes", .{vm.memory.len});
    log("RANGE:\t0x{X:0>8} - 0x{X:0>8}", .{ start, end });
    log("=============", .{});
    log("Address   00 01 02 03 04 05 06 07  08 09 0A 0B 0C 0D 0E 0F  ASCII", .{});

    var addr = start & ~@as(usize, row_size - 1); // align down to a row boundary
    var prev_zero = false;
    var star_printed = false;

    while (addr < end) : (addr += row_size) {
        const row = vm.memory[addr..@min(addr + row_size, vm.memory.len)];

        // collapse consecutive all-zero rows into a single "*"
        const all_zero = std.mem.allEqual(u8, row, 0);
        if (all_zero and prev_zero) {
            if (!star_printed) {
                log("*", .{});
                star_printed = true;
            }
            continue;
        }
        prev_zero = all_zero;
        star_printed = false;

        var hex: [row_size * 3 + 1]u8 = undefined;
        @memset(&hex, ' ');
        var ascii: [row_size]u8 = undefined;
        @memset(&ascii, ' ');

        for (row, 0..) |b, j| {
            const col = j * 3 + @as(usize, if (j >= 8) 1 else 0); // extra gap after 8 bytes
            _ = std.fmt.bufPrint(hex[col..], "{X:0>2}", .{b}) catch unreachable;
            ascii[j] = if (std.ascii.isPrint(b)) b else '.';
        }

        log("{X:0>8}  {s} |{s}|", .{ addr, hex[0..], ascii[0..row.len] });
    }
}
