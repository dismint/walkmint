const std = @import("std");

const dismint = @import("person/dismint.zig");
const basemint = @import("person/basemint.zig");
const dumbfuck = @import("person/dumbfuck.zig");
const randomfuck = @import("person/randomfuck.zig");
const person_i = @import("person/person_i.zig");

pub var persons: []person_i.Person = undefined;

pub fn initPersons(allocator: std.mem.Allocator) !void {
    var arr = try allocator.alloc(person_i.Person, 4);

    var dismint_t = try allocator.create(dismint.Dismint);
    dismint_t.* = dismint.Dismint{};
    var basemint_t = try allocator.create(basemint.Basemint);
    basemint_t.* = basemint.Basemint{};
    var dumbfuck_t = try allocator.create(dumbfuck.DumbFuck);
    dumbfuck_t.* = dumbfuck.DumbFuck{};
    var randomfuck_t = try allocator.create(randomfuck.RandomFuck);
    randomfuck_t.* = randomfuck.RandomFuck{};

    arr[3] = dismint_t.person();
    arr[1] = basemint_t.person();
    arr[2] = dumbfuck_t.person();
    arr[0] = randomfuck_t.person();

    persons = arr;
}
