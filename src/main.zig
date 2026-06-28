const rl = @import("raylib");

const screen_width = 960;
const screen_height = 540;


pub fn main() !void {
    rl.initWindow(screen_width, screen_height, "pong");
    defer rl.closeWindow();

    rl.setTargetFPS(60);

    while (!rl.windowShouldClose()) {
        rl.beginDrawing();
        defer rl.endDrawing();

        rl.clearBackground(.black);
        rl.drawText("hi mom", 20, 20, 20, .ray_white);

        rl.drawLineDashed(rl.Vector2{ .x = @floatFromInt(screen_width / 2), .y = 0}, rl.Vector2{ .x = @floatFromInt(screen_width / 2), .y = @floatFromInt(screen_height) }, 10, 10, .ray_white);
    }
}

test "screen size is positive" {
    try @import("std").testing.expect(screen_width > 0 and screen_height > 0);
}
