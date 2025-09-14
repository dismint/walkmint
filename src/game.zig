const constants = @import("constants.zig");
const pix = @import("pix.zig");

const CellContent = enum {
    crosswalk,
    building,
    walkway,
    road,
};

const Cell = struct {
    cell_content: CellContent = CellContent.building,

    pub fn getColor(self: Cell) [3]u8 {
        return switch (self.cell_content) {
            .crosswalk => constants.colors.crosswalk,
            .building => constants.colors.building,
            .walkway => constants.colors.walkway,
            .road => constants.colors.road,
        };
    }
};

const block_size = pix.PixelDims{
    .width = 4,
    .height = 2,
};
pub const num_blocks_wide = 5;
pub const num_blocks_high = 5;
pub const walkway_width = 1;
pub const road_width = 1;
pub const padding = walkway_width * 2 + road_width;

fn getMapSize() pix.PixelDims {
    const width = (block_size.width + padding) * num_blocks_wide - 1;
    const height = (block_size.height + padding) * num_blocks_high - 1;

    return .{
        .width = width,
        .height = height,
    };
}

pub const map_size = getMapSize();

pub const game_map: [map_size.width * map_size.height]Cell = asn: {
    var arr: [map_size.width * map_size.height]Cell = [_]Cell{.{}} ** (map_size.width * map_size.height);
    var offset_y: u16 = 0;
    while (offset_y < map_size.height) : (offset_y += block_size.height + padding) {
        var offset_x: u16 = 0;
        while (offset_x < map_size.width) : (offset_x += block_size.width + padding) {
        // something
        const a = 3;
    }
    arr[0] = .{ .cell_content = CellContent.walkway };
    break :asn arr;
};
