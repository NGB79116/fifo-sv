// ============================================================
// Module  : fifo
// Author  : Giap Bui
// Date    : 2026
// Description:
//   Synchronous FIFO with parameterizable depth and width.
//   Single clock domain. Circular buffer implementation
//   using read/write pointers with full/empty flag logic.
//
// Parameters:
//   DEPTH - Number of entries   (default: 16)
//   WIDTH - Bit width per entry (default: 8)
//
// Ports:
//   clk      - Clock (rising edge)
//   rst_n    - Active-low synchronous reset
//   wr_en    - Write enable
//   rd_en    - Read enable
//   wr_data  - Data input
//   rd_data  - Data output
//   full     - FIFO is full  (cannot write)
//   empty    - FIFO is empty (cannot read)
//   count    - Number of valid entries currently in FIFO
// ============================================================

module fifo #(
  parameter int DEPTH = 16,
  parameter int WIDTH = 8
)(
  input  logic             clk,
  input  logic             rst_n,

  // Write port
  input  logic             wr_en,
  input  logic [WIDTH-1:0] wr_data,

  // Read port
  input  logic             rd_en,
  output logic [WIDTH-1:0] rd_data,

  // Status flags
  output logic             full,
  output logic             empty,
  output logic [$clog2(DEPTH):0] count
);

  // ──────────────────────────────────────────────
  // Local parameters
  // ──────────────────────────────────────────────
  localparam int ADDR_W = $clog2(DEPTH);

  // ──────────────────────────────────────────────
  // Internal storage & pointers
  // ──────────────────────────────────────────────
  logic [WIDTH-1:0]  mem [0:DEPTH-1];
  logic [ADDR_W-1:0] wr_ptr;
  logic [ADDR_W-1:0] rd_ptr;
  logic [ADDR_W:0]   count_r;

  // ──────────────────────────────────────────────
  // Write pointer
  // ──────────────────────────────────────────────
  always_ff @(posedge clk) begin
    if (!rst_n)
      wr_ptr <= '0;
    else if (wr_en && !full)
      wr_ptr <= wr_ptr + 1'b1;
  end

  // ──────────────────────────────────────────────
  // Read pointer
  // ──────────────────────────────────────────────
  always_ff @(posedge clk) begin
    if (!rst_n)
      rd_ptr <= '0;
    else if (rd_en && !empty)
      rd_ptr <= rd_ptr + 1'b1;
  end

  // ──────────────────────────────────────────────
  // Memory write
  // ──────────────────────────────────────────────
  always_ff @(posedge clk) begin
    if (wr_en && !full)
      mem[wr_ptr] <= wr_data;
  end

  // ──────────────────────────────────────────────
  // Memory read (registered — 1 cycle latency)
  // ──────────────────────────────────────────────
  always_ff @(posedge clk) begin
    if (!rst_n)
      rd_data <= '0;
    else if (rd_en && !empty)
      rd_data <= mem[rd_ptr];
  end

  // ──────────────────────────────────────────────
  // Count register
  // ──────────────────────────────────────────────
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      count_r <= '0;
    end else begin
      case ({wr_en & ~full, rd_en & ~empty})
        2'b10:   count_r <= count_r + 1'b1;
        2'b01:   count_r <= count_r - 1'b1;
        default: count_r <= count_r;
      endcase
    end
  end

  // ──────────────────────────────────────────────
  // Output flags
  // ──────────────────────────────────────────────
  assign full  = (count_r == DEPTH);
  assign empty = (count_r == 0);
  assign count = count_r;

endmodule : fifo