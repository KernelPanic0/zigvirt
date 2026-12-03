const std = @import("std");
const VM = @import("vm.zig").VM;

pub const Instructions = struct {
    pub fn load(registers: []u32, result: u8, value: u32) void {
        registers[result] = value;
    }

    pub fn add(registers: []u32, result: u8, src1: u8, src2: u8) void {
        registers[result] = registers[src1] + registers[src2];
    }

    pub fn sub(registers: []u32, result: u8, src1: u8, src2: u8) void {
        registers[result] = registers[src1] - registers[src2];
    }

    pub fn mul(registers: []u32, result: u8, src1: u8, src2: u8) void {
        for (0..registers[src2]) |_| {
            registers[result] = registers[result] + registers[src1];
        }
    }

    // integer division
    pub fn div(registers: []u32, result: u8, src1: u8, src2: u8) void {
        var quotient: u32 = 0;
        registers[result] = registers[src1];

        for (0..registers[src2]) |_| {
            if (registers[result] < registers[src2]) break;
            registers[result] = registers[result] - registers[src2];
            quotient += 1;
        }

        registers[result] = quotient;
    }

    pub fn cmp(registers: []u32, vm: *VM, src1: u8, src2: u8) void {
        if (registers[src1] == registers[src2]) {
            vm.cmp_flag = 0;
        } else if (registers[src1] > registers[src2]) {
            vm.cmp_flag = 1;
        } else {
            vm.cmp_flag = -1;
        }
    }

    pub fn jmp(vm: *VM, target: u32) void {
        // pc is incremented after each instruction, so for target to be set to 0 it needs to be set to the max
        // and overflow.
        vm.pc = if (target == 0) std.math.maxInt(usize) else target - 1;
    }

    pub fn jeq(vm: *VM, target: u32) void {
        if (vm.cmp_flag == 0) {
            vm.pc = if (target == 0) std.math.maxInt(usize) else target - 1;
        }
    }

    pub fn jne(vm: *VM, target: u32) void {
        if (vm.cmp_flag != 0) {
            vm.pc = if (target == 0) std.math.maxInt(usize) else target - 1;
        }
    }

    pub fn jgt(vm: *VM, target: u32) void {
        if (vm.cmp_flag == 1) {
            vm.pc = if (target == 0) std.math.maxInt(usize) else target - 1;
        }
    }

    pub fn jlt(vm: *VM, target: u32) void {
        if (vm.cmp_flag == -1) {
            vm.pc = if (target == 0) std.math.maxInt(usize) else target - 1;
        }
    }

    pub fn jge(vm: *VM, target: u32) void {
        if (vm.cmp_flag >= 0) {
            vm.pc = if (target == 0) std.math.maxInt(usize) else target - 1;
        }
    }

    pub fn storemem(vm: *VM, register: u8, address: u32) !void {
        @memcpy(vm.memory[address..][0..4], std.mem.asBytes(&vm.registers[register]));
    }

    pub fn loadmem(vm: *VM, register: u8, address: u32) !void {
        @memcpy(std.mem.asBytes(&vm.registers[register]), vm.memory[address..][0..4]);
    }

    pub fn push(vm: *VM, src: u32) !void {
        try vm.stack.append(vm.allocator, vm.registers[src]);
        vm.sp += 1;
    }

    pub fn pop(vm: *VM, dest: u32) !void {
        if (vm.sp > 0) {
            const popped = vm.stack.pop();
            vm.sp -= 1;

            if (@TypeOf(popped) == ?u32) {
                vm.registers[dest] = popped orelse unreachable;
            } else {
                vm.registers[dest] = popped;
            }
        }
    }

    pub fn call(vm: *VM, address: u32) !void {
        try vm.stack.append(vm.allocator, @intCast(vm.pc + 1));
        vm.pc = if (address == 0) std.math.maxInt(usize) else address - 1;
    }

    pub fn ret(vm: *VM) !void {
        const address = vm.stack.pop() orelse unreachable;
        vm.pc = address - 1;
    }
};
