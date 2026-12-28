// atari_pad.v : the Atari 2600 controls from a Sega Genesis pad (genesis_pad.v)
// or an Atari stick. All active high.
//   B fire, C jump (same as up), A Game Select, Start Game Reset
//   Y / Z tap (on release, alone): left / right difficulty, shown 2 s
//   X held 0.4 s: menu;  Y + Z or S2 held 2 s: leave the core
// In the menu C, X, Y and Z do nothing and the difficulty goes back to B.
module atari_pad #(
  parameter MENU_HOLD = 11475000,      // 0.4 s at 28.6875 MHz
  parameter EXIT_HOLD = 57375000,      // 2 s
  parameter OSD_TIME  = 57375000       // 2 s
)(
  input            clk, menu,
  input            up, down, left, right, b, c, a, start, x, y, z,
  input            board_select, board_reset, s2,
  output     [4:0] joy,                // 0 up 1 down 2 left 3 right 4 fire
  output           sw_select, sw_reset,
  output reg [1:0] diff = 0,           // {right, left}, 1 = A
  output           osd,
  output           to_menu,            // level, while X stays down
  output reg       leave = 0
);
  wire u = up | (c & !menu);
  // opposite directions together are ignored (C with down: down wins nothing)
  assign joy = {b, right & !left, left & !right, down & !u, u & !down};
  assign sw_select = a | board_select;
  assign sw_reset  = start | board_reset;

  reg [25:0] mc = 0, ec = 0, sc = 0, oc = 0;
  reg        yd = 0, zd = 0, ya = 0, za = 0;    // held, and pressed alone
  assign to_menu = mc == MENU_HOLD;
  assign osd     = oc != 0 && !menu;

  always @(posedge clk) begin
    if (!x || menu) mc <= 0; else if (mc != MENU_HOLD) mc <= mc + 1'b1;
    if (!(y && z)) ec <= 0; else if (ec != EXIT_HOLD) ec <= ec + 1'b1;
    if (!s2) sc <= 0; else if (sc != EXIT_HOLD) sc <= sc + 1'b1;
    if (ec == EXIT_HOLD || sc == EXIT_HOLD) leave <= 1;

    yd <= y; zd <= z;
    if (!yd && y) ya <= !z; else if (z) ya <= 0;
    if (!zd && z) za <= !y; else if (y) za <= 0;
    if (oc != 0) oc <= oc - 1'b1;
    if (menu) begin diff <= 0; oc <= 0; end
    else begin
      if (yd && !y && ya) begin diff[0] <= !diff[0]; oc <= OSD_TIME; end
      if (zd && !z && za) begin diff[1] <= !diff[1]; oc <= OSD_TIME; end
    end
  end
endmodule
