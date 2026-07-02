const std = @import("std");

const rl = @import("raylib");

const SCREEN_WIDTH = 960;
const SCREEN_HEIGHT = 540;

const GAME_TOP = 5;
const GAME_BOTTOM = SCREEN_HEIGHT - 30;

const Vector2 = @Vector(2, f32);

// Coordinates are always (x, y)...
const Ball = struct {
    const radius = 10.0;
    pos: Vector2 = .{ SCREEN_WIDTH / 2, SCREEN_HEIGHT / 2 },
    velocity: Vector2 = @splat(0), 
};

const PaddleSide = enum {
    left,
    right,
};

const Paddle = struct {
    length: f32 = 50,
    pos: Vector2 = .{0, SCREEN_HEIGHT / 2}, // the paddles are vertical, the pos is the middle point of the paddle. Important when drawing and in collission detection.
    side: PaddleSide,
    velocity: f32 = 0.0,
    acceleration: f32 = 0.25,

    pub fn draw(self: *Paddle) void {
        const start: Vector2 = .{self.pos[0], self.pos[1] - self.length / 2};
        const end: Vector2 = .{self.pos[0], self.pos[1] + self.length / 2};
        rl.drawLineEx(.initVec(start), .initVec(end), 4, .ray_white);
    }
};

pub fn main() !void {
    rl.initWindow(SCREEN_WIDTH, SCREEN_HEIGHT, "pong");
    defer rl.closeWindow();

    rl.setTargetFPS(60);

    var ball: Ball = .{};
    ball.velocity = Vector2{ 10.0, 1 };

    const paddle_offset_from_side = 50;
    var paddle1: Paddle = .{ .side = PaddleSide.left };
    paddle1.pos[0] = paddle_offset_from_side;

    var paddle2: Paddle = .{ .side = PaddleSide.right };
    paddle2.pos[0] = SCREEN_WIDTH - paddle_offset_from_side;

    while (!rl.windowShouldClose()) {

        drawEverything(&ball, &paddle1, &paddle2);

        updateAllPositionsBasedOnVelocity(&ball, &paddle1, &paddle2);

        checkAllCollissionsAndUpdate(&ball, &paddle1, &paddle2);

        handleUserInput(&paddle1, &paddle2);

        if (lost(&ball, &paddle1, &paddle2)) break;
    }
}

fn lost(ball: *Ball, paddle1: *Paddle, paddle2: *Paddle) bool {
    return ball.pos[0] < paddle1.pos[0] or ball.pos[0] > paddle2.pos[0];
}

fn handleUserInput(paddle1: *Paddle, paddle2: *Paddle) void {
    if (rl.isKeyDown(.s)) {
        // paddle1.pos[1] += paddle1.velocity;
        paddle1.velocity = @max(0, paddle1.velocity);
        paddle1.velocity += paddle1.acceleration;
    } else if (rl.isKeyDown(.w)) {
        // paddle1.pos[1] -= paddle1.velocity;
        paddle1.velocity = @min(0, paddle1.velocity);
        paddle1.velocity -= paddle1.acceleration;
    } else {
        paddle1.velocity *= 0.7;
    }

    if (rl.isKeyDown(.down)) {
        // paddle2.pos[1] += paddle2.velocity;
        paddle2.velocity = @max(0, paddle2.velocity);
        paddle2.velocity += paddle2.acceleration; 
    } else if (rl.isKeyDown(.up)) {
        // paddle2.pos[1] -= paddle2.velocity;
        paddle2.velocity = @min(0, paddle2.velocity);
        paddle2.velocity -= paddle2.acceleration; 
    } else {
        paddle2.velocity *= 0.7;
    }
}

fn drawEverything(ball: *Ball, paddle1: *Paddle, paddle2: *Paddle) void {
    rl.beginDrawing();
    defer rl.endDrawing();

    rl.clearBackground(.black);
    rl.drawText("PONG", 20, 20, 20, .ray_white);

    rl.drawLineEx(rl.Vector2{ .x = 0, .y = GAME_TOP }, rl.Vector2{ .x = SCREEN_WIDTH, .y = GAME_TOP }, 10, .ray_white);
    rl.drawLineEx(rl.Vector2{ .x = 0, .y = GAME_BOTTOM }, rl.Vector2{ .x = SCREEN_WIDTH, .y = GAME_BOTTOM }, 10, .ray_white);

    rl.drawLineDashed(rl.Vector2{ .x = SCREEN_WIDTH / 2, .y = 0}, rl.Vector2{ .x = SCREEN_WIDTH / 2, .y = SCREEN_HEIGHT }, 10, 10, .ray_white);

    rl.drawCircleV(.initVec(ball.pos), Ball.radius, .ray_white);

    paddle1.draw();
    paddle2.draw();
}

fn updateAllPositionsBasedOnVelocity(ball: *Ball, paddle1: *Paddle, paddle2: *Paddle) void {
    ball.pos += ball.velocity;

    paddle1.pos[1] += paddle1.velocity;
    paddle2.pos[1] += paddle2.velocity;
}

fn checkAllCollissionsAndUpdate(ball: *Ball, paddle1: *Paddle, paddle2: *Paddle) void {
    checkPaddleCollissionAndUpdate(ball, paddle1);
    checkPaddleCollissionAndUpdate(ball, paddle2);
    checkWallCollissionAndUpdate(ball);
}

fn checkWallCollissionAndUpdate(ball: *Ball) void {
    // Collission if;
    // 1. The ball is overlapping the y-coordinate and
    // 2. going toward the wall with the overlapping y-coordinate.

    const ball_top = ball.pos[1] - Ball.radius;
    const ball_bottom = ball.pos[1] + Ball.radius;

    const hit_upper_wall = ball.velocity[1] < 0 and ball_top <= GAME_TOP;
    const hit_lower_wall = ball.velocity[1] > 0 and ball_bottom >= GAME_BOTTOM;

    std.debug.assert(!(hit_lower_wall and hit_upper_wall));
    if (hit_upper_wall or hit_lower_wall) {
        ball.velocity[1] *= -1;
    }
}


fn checkPaddleCollissionAndUpdate(ball: *Ball, paddle: *const Paddle) void {
    // Collission if all the following criteria are fulfilled:
    // 1. The ball is overlapping the paddles x-coord.
    // 2. The ball is overlapping the paddles y-coord.
    // 3. The ball is travelling toward the paddle.
    
    const ball_left = ball.pos[0] - Ball.radius;
    const ball_right = ball.pos[0] + Ball.radius;

    const paddle_x_coord = paddle.pos[0];

    const overlap_x_direction = switch (paddle.side) {
        .left => ball_left <= paddle_x_coord,
        .right => ball_right >= paddle_x_coord,
    };

    const paddle_top = paddle.pos[1] - paddle.length / 2;
    const paddle_bottom = paddle.pos[1] + paddle.length / 2;

    const ball_top = ball.pos[1] - Ball.radius;
    const ball_bottom = ball.pos[1] + Ball.radius;

    const overlap_y_direction = ball_top <= paddle_bottom and ball_bottom >= paddle_top;

    const traveling_in_the_direction_of_paddle = switch(paddle.side) {
        .left => ball.velocity[0] < 0,
        .right => ball.velocity[0] > 0,
    };

    // std.debug.print("paddle side: {s}\n", .{@tagName(paddle.side)});
    // std.debug.print("overlap_x_direction: {}\n", .{overlap_x_direction});
    // std.debug.print("overlap_y_direction: {}\n", .{overlap_y_direction});
    // std.debug.print("traveling_in_the_direction_of_paddle: {}\n\n", .{traveling_in_the_direction_of_paddle});

    const collission = overlap_x_direction and overlap_y_direction and traveling_in_the_direction_of_paddle;

    if (collission) {
        std.debug.print("collission!\n", .{});
        ball.velocity[0] = -ball.velocity[0];

        // We need to figure out the part of the paddle it hit
        const normalized_score = (paddle.pos[1] - ball.pos[1]) / (paddle.length + 2 * Ball.radius);

        std.debug.print("normalized_score: {d}\n", .{normalized_score});

        if (normalized_score >= 0.4) {
            ball.velocity[1] = 7;
        } else if (normalized_score >= 0.15) {
            ball.velocity[1] = 4;
        } else if (normalized_score >= -0.15) {
            ball.velocity[1] = 0;
        } else if (normalized_score >= -0.4) {
            ball.velocity[1] = -4;
        } else if (normalized_score >= -0.5) {
            ball.velocity[1] = -7;
        } else {
            std.debug.assert(false);
        }
    }
}

test "screen size is positive" {
    try @import("std").testing.expect(SCREEN_WIDTH > 0 and SCREEN_HEIGHT > 0);
}
