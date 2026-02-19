const std = @import("std");

const constants = @import("constants.zig");
const game = @import("game.zig");
const persons = @import("persons.zig");
const term = @import("term.zig");

pub const PixelDims = struct {
    width: usize,
    height: usize,

    pub fn fromTermDims(term_dims: term.TermDims) PixelDims {
        return PixelDims{
            .width = term_dims.width,
            .height = term_dims.height * 2,
        };
    }
};

var stdout_buffer: [1024]u8 = undefined;
var stdout_writer = std.fs.File.stdout().writer(&stdout_buffer);
pub const stdout = &stdout_writer.interface;

pub var winsize: PixelDims = undefined;
pub var offset: term.TermDims = undefined;

pub fn clearRow(row: usize) !void {
    try stdout.print("\x1b[{};1H\x1b[0K", .{row});
}

pub fn moveCursor(col: usize, row: usize) !void {
    try stdout.print("\x1b[{};{}H", .{ row, col });
}

pub fn init(
    current_winsize: PixelDims,
) !void {
    winsize = current_winsize;
    offset = term.TermDims{
        .width = (current_winsize.width - game.map_size.width) / 2,
        .height = (current_winsize.height - game.map_size.height) / 4,
    };
}

pub fn printFgBgStrAt(col: usize, row: usize, print_string: []const u8, fg: [3]u8, bg: [3]u8) !void {
    try stdout.print(
        "\x1b[{};{}H\x1b[38;2;{};{};{}m\x1b[48;2;{};{};{}m{s}\x1b[0m",
        .{
            row,
            col,
            fg[0],
            fg[1],
            fg[2],
            bg[0],
            bg[1],
            bg[2],
            print_string,
        },
    );
}

pub fn printFgStrAt(col: usize, row: usize, print_string: []const u8, fg: [3]u8) !void {
    try stdout.print(
        "\x1b[{};{}H\x1b[38;2;{};{};{}m{s}\x1b[0m",
        .{
            row,
            col,
            fg[0],
            fg[1],
            fg[2],
            print_string,
        },
    );
}

pub fn display() !void {
    var y: usize = 0;
    while (y < game.map_size.height) : (y += 2) {
        var x: usize = 0;
        while (x < game.map_size.width) : (x += 1) {
            var top_color = game.game_map[y * game.map_size.width + x].getColor();
            var bot_color = asn: {
                if (y + 1 < game.map_size.height) {
                    break :asn game.game_map[(y + 1) * game.map_size.width + x].getColor();
                } else {
                    break :asn null;
                }
            };

            for (persons.persons) |person| {
                if (person.x == x) {
                    if (person.y == y) {
                        top_color = person.color;
                    } else if (person.y == y + 1) {
                        bot_color = person.color;
                    }
                }
            }

            if (bot_color == null) {
                try printFgStrAt(
                    offset.width + x,
                    offset.height + (y / 2),
                    "▀",
                    top_color,
                );
            } else {
                try printFgBgStrAt(
                    offset.width + x,
                    offset.height + (y / 2),
                    "▀",
                    top_color,
                    bot_color.?,
                );
            }
        }
    }
}
