# Asynchronous FIFO (Gray-Code Pointer Synchronization) — Architecture

A parameterizable, dual-clock FIFO for safely passing data between two
independent clock domains, using the classic Sung/Cummings **Gray-coded
pointer + 2-flip-flop synchronizer** technique to make full/empty detection
metastability-safe across the clock-domain crossing (CDC).

## Block Diagram

```
        WRITE DOMAIN (w_clk)                    READ DOMAIN (r_clk)
   ┌───────────────────────────┐          ┌───────────────────────────┐
   │                           │          │                           │
   │  FIFO_wptr_full           │          │  FIFO_rptr_empty          │
   │  ┌─────────────────────┐  │          │  ┌─────────────────────┐  │
   │  │ write_addr (binary) │  │          │  │ read_addr (binary)  │  │
   │  │        │            │  │          │  │        │            │  │
   │  │  binary_to_gray     │  │          │  │  binary_to_gray     │  │
   │  │        │            │  │          │  │        │            │  │
   │  │   write_ptr (gray) ─┼──┼───┐  ┌────┼──┼─▶ compare = empty   │  │
   │  │        │            │  │   │  │    │  │        ▲           │  │
   │  │  full = f(wptr,rptr)│  │   │  │    │  │   read_ptr (gray)  │  │
   │  └─────────────────────┘  │   │  │    │  └─────────┼──────────┘  │
   │           ▲                │   │  │    │            │             │
   └───────────┼────────────────┘   │  │    └────────────┼─────────────┘
               │                    │  │                 │
        two_ff_sync (r2w)           │  │          two_ff_sync (w2r)
        [r_clk domain ──────────────┘  └────────────────── w_clk domain]
               │                                            │
   ┌───────────┴────────────────────────────────────────────┴─────────┐
   │                        FIFO_memory (dual-port RAM)                │
   │      write side: wclk, waddr, wdata      read side: raddr, rdata  │
   └─────────────────────────────────────────────────────────────────┘
```

Two independent pointer state machines (write side, read side) each
maintain a **binary address** (for indexing the memory) and a **Gray-coded
version of the same pointer** (for crossing into the other clock domain).
Only the Gray-coded pointers ever cross domains, and only through a 2-stage
flip-flop synchronizer — this is what makes full/empty detection safe even
though `w_clk` and `r_clk` are asynchronous to each other.

## Why Gray Code

A binary counter can have multiple bits change simultaneously when it
increments (e.g. `011 → 100`). If that multi-bit value is sampled by an
unrelated clock mid-transition, different bits can be caught on different
sides of the edge, producing a wildly wrong intermediate value. Gray code
guarantees **only one bit changes per increment**, so a synchronizer
sampling it mid-transition can only ever read either the old or the new
value — never a bogus one. This is the standard technique for CDC-safe
pointer comparison in asynchronous FIFOs.

## Module-by-Module Design

### `binary_to_gray.v`
Pure combinational binary→Gray converter: `gray[MSB] = binary[MSB]`, and
each lower bit is `binary[i+1] ^ binary[i]`. Instantiated once per pointer
domain (write side and read side).

### `FIFO_wptr_full.v` — write-pointer & full-flag logic
- Maintains `write_addr`, a binary counter in the `w_clk` domain, incrementing
  on `winc` as long as the FIFO isn't full.
- Converts `write_addr` to Gray code (`write_ptr`) via `binary_to_gray`.
- Computes `full` by comparing `write_ptr` against the **synchronized read
  pointer** (`read_ptr`, already domain-crossed into `w_clk`): full is
  detected when the write pointer's Gray code equals the read pointer's
  Gray code with the two MSBs inverted — the standard Gray-code
  wrap-around comparison (top two bits flipped means the write pointer has
  lapped the read pointer by exactly one full cycle; remaining bits equal
  means it's caught up to it).

### `FIFO_rptr_empty.v` — read-pointer & empty-flag logic
- Mirrors `FIFO_wptr_full`, but simpler: maintains `read_addr` (binary,
  `r_clk` domain), converts to Gray (`read_ptr`), and increments on `rinc`
  as long as not empty.
- `empty` is asserted directly when the read pointer's Gray code equals
  the **synchronized write pointer's** Gray code (no MSB inversion needed —
  unlike `full`, `empty` just means "pointers coincide," which is also the
  reset condition).

### `FIFO_memory.v` — dual-port storage
- A `DEPTH × WIDTH` register array with one write port (clocked on `wclk`,
  gated by `winc && !wfull`) and one asynchronous read port (`rdata`
  combinationally follows `mem[raddr]`).
- Addressed by the **binary** (not Gray) versions of the pointers — Gray
  code is only needed for the flag-comparison logic, not for memory
  indexing.

### `FIFO.v` — top-level integration
Wires the two pointer-domain controllers to the shared memory and inserts
the two CDC synchronizers:
- `sync_w2r`: synchronizes the write pointer into the `r_clk` domain (feeds
  `FIFO_rptr_empty`'s `write_ptr` input) — a 2-flip-flop synchronizer
  instantiated as `two_ff_sync`.
- `sync_r2w`: synchronizes the read pointer into the `w_clk` domain (feeds
  `FIFO_wptr_full`'s `read_ptr` input), same technique.

Each pointer bus is `ADDR+1` bits wide (`ADDR = $clog2(DEPTH)`) — one bit
wider than needed to index memory, which is what lets `full` and `empty`
be told apart from an all-Gray-zero comparison alone.

### `FIFO_tb.v` — testbench
Drives independent write (`w_clk`, period 4) and read (`r_clk`, period 10)
clocks to exercise real asynchronous operation, resets both domains,
writes 10 random words, switches to draining 10 words on the read side,
then interleaves further random writes. Does not self-check output
values — it's a functional/waveform-inspection testbench rather than a
pass/fail scoreboard.

## Parameters

| Parameter | Where | Meaning |
|---|---|---|
| `WIDTH` | `FIFO`, `FIFO_memory` | Data word width (default 16) |
| `DEPTH` | `FIFO`, `FIFO_memory` | Number of entries (default 1024; testbench overrides to 8) |
| `ADDR` (localparam) | `FIFO`, `FIFO_memory` | `$clog2(DEPTH)`, derived automatically |
| `ADDR` | `FIFO_wptr_full`, `FIFO_rptr_empty`, `binary_to_gray` (as `WIDTH=ADDR+1`) | Pointer width, passed down explicitly from `FIFO` |

### `two_ff_sync.v` — CDC synchronizer
A generic, bit-parallel 2-flip-flop synchronizer: each bit of `sig_in` is
sampled through two back-to-back registers (`q1`, `q2`) clocked on
`clk_dst`, with `sig_out = q2`. This is the standard first line of defense
against metastability when a signal crosses into a new clock domain — by
the time a value reaches `q2`, any metastable state from the first stage
has had a full clock period to resolve. `FIFO.v` instantiates one copy per
direction (`sync_w2r`, `sync_r2w`), each `ADDR+1` bits wide, to move the
Gray-coded pointers between domains.

## Module Map

| File | Role |
|---|---|
| `FIFO.v` | Top-level: wires memory, both pointer controllers, and both synchronizers |
| `FIFO_memory.v` | Dual-port RAM, binary-addressed |
| `FIFO_wptr_full.v` | Write-domain pointer counter + Gray conversion + `full` detection |
| `FIFO_rptr_empty.v` | Read-domain pointer counter + Gray conversion + `empty` detection |
| `binary_to_gray.v` | Combinational binary-to-Gray converter (shared by both pointer domains) |
| `two_ff_sync.v` | Generic 2-flip-flop CDC synchronizer, one instance per pointer direction |
| `FIFO_tb.v` | Dual-clock testbench exercising write/read/interleaved operation |
