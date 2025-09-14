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

pub const block_width = 4;
pub const block_height = 2;
pub const num_blocks_wide = 5;
pub const num_blocks_high = 5;

fn getMapSize() pix.PixelDims {
    // border adds 2 width + 1 width sidewalk - 1 since (n-1) crosswalks
    const width = (block_width + 3) * num_blocks_wide - 1;
    const height = (block_height + 3) * num_blocks_high - 1;

    return .{
        .width = width,
        .height = height,
    };
}

pub const map_size = getMapSize();
pub const map_size_with_border = .{
    .width = map_size.width + 2,
    .height = map_size.height + 2,
};

pub const game_map: [map_size.width * map_size.height]Cell = asn: {
    var arr: [map_size.width * map_size.height]Cell = [_]Cell{.{}} ** (map_size.width * map_size.height);
    arr[0] = .{ .cell_content = CellContent.walkway };
    break :asn arr;
};
