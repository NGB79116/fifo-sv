// ============================================================
// Module  : fifo_tb
// Author  : Your Name
// Date    : 2026
// Description:
//   Testbench for synchronous FIFO.
//
//   TEST 1 - Reset behavior
//   TEST 2 - Basic write then read
//   TEST 3 - Fill to full (overflow guard)
//   TEST 4 - Drain to empty (underflow guard)
//   TEST 5 - Simultaneous read and write
//   TEST 6 - Reset mid-operation
//   TEST 7 - Randomized write/read stimulus
// ============================================================

`timescale 1ns/1ps

module fifo_tb;

  // ──────────────────────────────────────────────
  // Parameters
  // ──────────────────────────────────────────────
  localparam int DEPTH      = 16;
  localparam int WIDTH      = 8;
  localparam int CLK_PERIOD = 10;

  // ──────────────────────────────────────────────
  // DUT signals
  // ──────────────────────────────────────────────
  logic             clk;
  logic             rst_n;
  logic             wr_en;
  logic [WIDTH-1:0] wr_data;
  logic             rd_en;
  logic [WIDTH-1:0] rd_data;
  logic             full;
  logic             empty;
  logic [$clog2(DEPTH):0] count;

  // ──────────────────────────────────────────────
  // Testbench internals
  // ──────────────────────────────────────────────
  integer pass_count;
  integer fail_count;
  reg [WIDTH-1:0] expected_q [0:255];  // simple array as queue
  integer q_head, q_tail, q_size;

  // ──────────────────────────────────────────────
  // DUT instantiation
  // ──────────────────────────────────────────────
  fifo #(
    .DEPTH (DEPTH),
    .WIDTH (WIDTH)
  ) u_fifo (
    .clk     (clk),
    .rst_n   (rst_n),
    .wr_en   (wr_en),
    .wr_data (wr_data),
    .rd_en   (rd_en),
    .rd_data (rd_data),
    .full    (full),
    .empty   (empty),
    .count   (count)
  );

  // ──────────────────────────────────────────────
  // Clock generation
  // ──────────────────────────────────────────────
  initial clk = 0;
  always #(CLK_PERIOD/2) clk = ~clk;

  // ──────────────────────────────────────────────
  // Queue helpers (manual since Icarus has limits)
  // ──────────────────────────────────────────────
  task queue_push(input [WIDTH-1:0] data);
    expected_q[q_tail] = data;
    q_tail = q_tail + 1;
    q_size = q_size + 1;
  endtask

  task queue_clear;
    q_head = 0;
    q_tail = 0;
    q_size = 0;
  endtask

  // ──────────────────────────────────────────────
  // Helper tasks
  // ──────────────────────────────────────────────
  task apply_reset;
    input integer cycles;
    begin
      rst_n   = 0;
      wr_en   = 0;
      rd_en   = 0;
      wr_data = 0;
      repeat(cycles) @(posedge clk);
      #1;
      rst_n = 1;
      @(posedge clk);
    end
  endtask

  task write_one;
    input [WIDTH-1:0] data;
    begin
      @(posedge clk); #1;
      wr_en   = 1;
      wr_data = data;
      if (!full) queue_push(data);
      @(posedge clk); #1;
      wr_en = 0;
    end
  endtask

  task read_and_check;
    reg [WIDTH-1:0] exp;
    begin
      @(posedge clk); #1;
      rd_en = 1;
      @(posedge clk); #1;  // 1-cycle read latency
      rd_en = 0;
      if (q_size > 0) begin
        exp    = expected_q[q_head];
        q_head = q_head + 1;
        q_size = q_size - 1;
        if (rd_data === exp) begin
          $display("  [PASS] rd_data=0x%02h  expected=0x%02h", rd_data, exp);
          pass_count = pass_count + 1;
        end else begin
          $display("  [FAIL] rd_data=0x%02h  expected=0x%02h", rd_data, exp);
          fail_count = fail_count + 1;
        end
      end
    end
  endtask

  task check;
    input [127:0] label;
    input         condition;
    begin
      if (condition) begin
        $display("  [PASS] %s", label);
        pass_count = pass_count + 1;
      end else begin
        $display("  [FAIL] %s", label);
        fail_count = fail_count + 1;
      end
    end
  endtask

  // ──────────────────────────────────────────────
  // Inline assertion helper
  // (replaces concurrent SVA — Icarus compatible)
  // ──────────────────────────────────────────────
  task assert_check;
    input [127:0] label;
    input         condition;
    begin
      if (!condition) begin
        $display("  [ASSERT FAIL] %s at time %0t", label, $time);
        fail_count = fail_count + 1;
      end
    end
  endtask

  // ──────────────────────────────────────────────
  // Continuous assertion monitor (runs in parallel)
  // ──────────────────────────────────────────────
  always @(posedge clk) begin
    if (rst_n) begin
      // full and empty never both high
      if (full && empty) begin
        $display("  [ASSERT FAIL] full & empty both high at %0t", $time);
        fail_count = fail_count + 1;
      end
      // count never exceeds DEPTH
      if (count > DEPTH) begin
        $display("  [ASSERT FAIL] count=%0d exceeded DEPTH=%0d at %0t",
                 count, DEPTH, $time);
        fail_count = fail_count + 1;
      end
    end
  end

  // ──────────────────────────────────────────────
  // Main test sequence
  // ──────────────────────────────────────────────
  integer i;

  initial begin
    $dumpfile("fifo_tb.vcd");
    $dumpvars(0, fifo_tb);

    pass_count = 0;
    fail_count = 0;
    queue_clear();

    $display("========================================");
    $display("  FIFO Testbench (DEPTH=%0d, WIDTH=%0d)", DEPTH, WIDTH);
    $display("========================================");

    // ─────────────────────────────
    // TEST 1: Reset behavior
    // ─────────────────────────────
    $display("\n--- TEST 1: Reset Behavior ---");
    apply_reset(3);
    check("empty=1 after reset",  empty == 1'b1);
    check("full=0 after reset",   full  == 1'b0);
    check("count=0 after reset",  count == 0);

    // ─────────────────────────────
    // TEST 2: Basic write then read
    // ─────────────────────────────
    $display("\n--- TEST 2: Basic Write then Read ---");
    apply_reset(2);
    queue_clear();
    write_one(8'hAA);
    write_one(8'hBB);
    write_one(8'hCC);
    check("count=3 after 3 writes", count == 3);
    check("empty=0 after writes",   empty == 1'b0);
    read_and_check();  // expect AA
    read_and_check();  // expect BB
    read_and_check();  // expect CC
    @(posedge clk); #1;
    check("empty=1 after draining", empty == 1'b1);

    // ─────────────────────────────
    // TEST 3: Fill to full
    // ─────────────────────────────
    $display("\n--- TEST 3: Fill to Full ---");
    apply_reset(2);
    queue_clear();
    for (i = 0; i < DEPTH; i = i + 1)
      write_one(i[WIDTH-1:0]);
    check("full=1 after DEPTH writes",  full  == 1'b1);
    check("empty=0 when full",          empty == 1'b0);
    check("count=DEPTH when full",      count == DEPTH);

    // Write when full — should be ignored
    @(posedge clk); #1;
    wr_en   = 1;
    wr_data = 8'hFF;
    @(posedge clk); #1;
    wr_en = 0;
    check("count unchanged on write-when-full", count == DEPTH);

    // ─────────────────────────────
    // TEST 4: Drain to empty
    // ─────────────────────────────
    $display("\n--- TEST 4: Drain to Empty ---");
    for (i = 0; i < DEPTH; i = i + 1)
      read_and_check();
    @(posedge clk); #1;
    check("empty=1 after full drain",  empty == 1'b1);
    check("full=0 after full drain",   full  == 1'b0);
    check("count=0 after full drain",  count == 0);

    // Read when empty — should be ignored safely
    @(posedge clk); #1;
    rd_en = 1;
    @(posedge clk); #1;
    rd_en = 0;
    check("count=0 after read-when-empty", count == 0);

    // ─────────────────────────────
    // TEST 5: Simultaneous read & write
    // ─────────────────────────────
    $display("\n--- TEST 5: Simultaneous Read & Write ---");
    apply_reset(2);
    queue_clear();
    write_one(8'h10);
    write_one(8'h20);
    write_one(8'h30);
    write_one(8'h40);

    for (i = 0; i < 4; i = i + 1) begin
      @(posedge clk); #1;
      wr_en   = 1;
      rd_en   = 1;
      wr_data = 8'h50 + i[7:0];
      queue_push(8'h50 + i[7:0]);
      @(posedge clk); #1;
      wr_en = 0;
      rd_en = 0;
    end
    check("count stable during simultaneous R/W", count == 4);

    // ─────────────────────────────
    // TEST 6: Reset mid-operation
    // ─────────────────────────────
    $display("\n--- TEST 6: Reset Mid-Operation ---");
    apply_reset(2);
    queue_clear();
    write_one(8'hDE);
    write_one(8'hAD);
    write_one(8'hBE);
    check("count=3 before mid-reset", count == 3);
    apply_reset(2);
    check("empty=1 after mid-reset",  empty == 1'b1);
    check("count=0 after mid-reset",  count == 0);

    // ─────────────────────────────
    // TEST 7: Randomized stimulus
    // ─────────────────────────────
    $display("\n--- TEST 7: Randomized Write/Read ---");
    apply_reset(2);
    queue_clear();

    for (i = 0; i < 100; i = i + 1) begin
      if ($random % 2 && !full)
        write_one($random % 256);
      else if (!empty)
        read_and_check();
    end
    while (!empty)
      read_and_check();
    check("empty=1 after random drain", empty == 1'b1);

    // ─────────────────────────────
    // Final Report
    // ─────────────────────────────
    $display("\n========================================");
    $display("  RESULTS: %0d PASSED  |  %0d FAILED",
             pass_count, fail_count);
    $display("========================================");
    if (fail_count == 0)
      $display("  ** ALL TESTS PASSED **");
    else
      $display("  ** %0d TEST(S) FAILED **", fail_count);
    $display("========================================\n");

    $finish;
  end

  // ──────────────────────────────────────────────
  // Timeout watchdog
  // ──────────────────────────────────────────────
  initial begin
    #100000;
    $display("[TIMEOUT] Simulation exceeded limit!");
    $finish;
  end

endmodule : fifo_tb