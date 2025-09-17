const constants = @import("constants.zig");
const pix = @import("pix.zig");

const CellContent = enum {
    crosswalk,
    building,
    walkway,
    road,
};

const Cell = struct {
    cell_content: CellContent = CellContent.road,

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
    @setEvalBranchQuota(map_size.width * map_size.height * 10);

    var arr: [map_size.width * map_size.height]Cell = [_]Cell{.{}} ** (map_size.width * map_size.height);
    var offset_y: u16 = walkway_width;
    while (offset_y < map_size.height) : (offset_y += block_size.height + padding) {
        var offset_x: u16 = walkway_width;
        while (offset_x < map_size.width) : (offset_x += block_size.width + padding) {
            // fill buildings
            for (offset_y..offset_y + block_size.height) |y| {
                for (offset_x..offset_x + block_size.width) |x| {
                    arr[y * map_size.width + x] = .{
                        .cell_content = CellContent.building,
                    };
                }
            }

            // fill walkways
            for (offset_y - walkway_width..offset_y + block_size.height + walkway_width) |y| {
                for (offset_x - walkway_width..offset_x + block_size.width + walkway_width) |x| {
                    if (arr[y * map_size.width + x].cell_content == CellContent.building) continue;
                    arr[y * map_size.width + x] = .{
                        .cell_content = CellContent.walkway,
                    };
                }
            }

            // fill crosswalks
            if (offset_y + block_size.height + padding < map_size.height) {
                const left_crosswalk =
                    (offset_y + block_size.height + walkway_width) *
                    map_size.width +
                    offset_x - 1;
                arr[left_crosswalk] = .{
                    .cell_content = CellContent.crosswalk,
                };
                arr[left_crosswalk + block_size.width + walkway_width] = .{
                    .cell_content = CellContent.crosswalk,
                };
            }
            if (offset_x + block_size.width + padding < map_size.width) {
                const top_crosswalk =
                    (offset_y - 1) * map_size.width +
                    offset_x +
                    block_size.width +
                    walkway_width;
                arr[top_crosswalk] = .{
                    .cell_content = CellContent.crosswalk,
                };
                arr[top_crosswalk + (block_size.height + walkway_width) * map_size.width] = .{
                    .cell_content = CellContent.crosswalk,
                };
            }
        }
    }
    break :asn arr;
};
