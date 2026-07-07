// fusion_soc: Cheshire host + one external AXI subordinate (dummy for bring-up)
// SPDX-License-Identifier: SHL-0.51


module fusion_soc import cheshire_pkg::*; (
  input  logic       clk_i,
  input  logic       rst_ni,
  input  logic       test_mode_i,
  input  logic [1:0] boot_mode_i,
  input  logic       rtc_i,
  // JTAG (for loading programs in sim)
  input  logic       jtag_tck_i,
  input  logic       jtag_trst_ni,
  input  logic       jtag_tms_i,
  input  logic       jtag_tdi_i,
  output logic       jtag_tdo_o,
  // UART (to see output)
  output logic       uart_tx_o,
  input  logic       uart_rx_i
);

  // ---- 1. Configuration ----
  function automatic cheshire_cfg_t gen_fusion_cfg();
    cheshire_cfg_t ret = DefaultCfg;
    ret.AxiExtNumSlv         = 1;             // one external subordinate port (cuz one accelerator)
    ret.AxiExtRegionIdx[0]   = 0;             // region 0 -> external port 0
    ret.AxiExtRegionStart[0] = 'h2000_0000;   // start of the free CIE region
    ret.AxiExtRegionEnd[0]   = 'h4000_0000;   // generous window; covers CGRA's 512KB with margin
    return ret;
  endfunction

  localparam cheshire_cfg_t FusionCfg = gen_fusion_cfg();

  // ---- 2. Generate all interface types from the config ----
  `include "cheshire/typedef.svh"
  `include "axi/typedef.svh"
  `CHESHIRE_TYPEDEF_ALL(, FusionCfg)
  

  // ---- 3. Signals bridging Cheshire's external slave port to the dummy ----
  axi_slv_req_t ext_slv_req;
  axi_slv_rsp_t ext_slv_rsp;

  // LLC port must be tied even if unused (Cheshire drives it)
  axi_llc_req_t llc_req;
  axi_llc_rsp_t llc_rsp;

  // ---- 4. Cheshire instantiation ----
  cheshire_soc #(
    .Cfg                ( FusionCfg ),
    .ExtHartinfo        ( '0 ),
    .axi_ext_llc_req_t  ( axi_llc_req_t ),
    .axi_ext_llc_rsp_t  ( axi_llc_rsp_t ),
    .axi_ext_mst_req_t  ( axi_mst_req_t ),
    .axi_ext_mst_rsp_t  ( axi_mst_rsp_t ),
    .axi_ext_slv_req_t  ( axi_slv_req_t ),
    .axi_ext_slv_rsp_t  ( axi_slv_rsp_t ),
    .reg_ext_req_t      ( reg_req_t ),
    .reg_ext_rsp_t      ( reg_rsp_t )
  ) i_cheshire (
    .clk_i,
    .rst_ni,
    .test_mode_i,
    .boot_mode_i,
    .rtc_i,
    .axi_llc_mst_req_o  ( llc_req ),
    .axi_llc_mst_rsp_i  ( llc_rsp ),
    .axi_ext_mst_req_i  ( '0 ),
    .axi_ext_mst_rsp_o  ( ),
    .axi_ext_slv_req_o  ( ext_slv_req ),   // connects to external port signals
    .axi_ext_slv_rsp_i  ( ext_slv_rsp ),   // connects to external port signals
    .reg_ext_slv_req_o  ( ),
    .reg_ext_slv_rsp_i  ( '0 ),
    .intr_ext_i         ( '0 ),
    .intr_ext_o         ( ),
    .xeip_ext_o         ( ),
    .mtip_ext_o         ( ),
    .msip_ext_o         ( ),
    .dbg_active_o       ( ),
    .dbg_ext_req_o      ( ),
    .dbg_ext_unavail_i  ( '0 ),
    .jtag_tck_i,
    .jtag_trst_ni,
    .jtag_tms_i,
    .jtag_tdi_i,
    .jtag_tdo_o,
    .jtag_tdo_oe_o      ( ),
    .uart_tx_o,
    .uart_rx_i,
    .uart_rts_no        ( ),
    .uart_dtr_no        ( ),
    .uart_cts_ni        ( 1'b0 ),
    .uart_dsr_ni        ( 1'b0 ),
    .uart_dcd_ni        ( 1'b0 ),
    .uart_rin_ni        ( 1'b0 ),
    .i2c_sda_o          ( ),
    .i2c_sda_i          ( 1'b1 ),
    .i2c_sda_en_o       ( ),
    .i2c_scl_o          ( ),
    .i2c_scl_i          ( 1'b1 ),
    .i2c_scl_en_o       ( ),
    .spih_sck_o         ( ),
    .spih_sck_en_o      ( ),
    .spih_csb_o         ( ),
    .spih_csb_en_o      ( ),
    .spih_sd_o          ( ),
    .spih_sd_en_o       ( ),
    .spih_sd_i          ( '0 ),
    .gpio_i             ( '0 ),
    .gpio_o             ( ),
    .gpio_en_o          ( ),
    .slink_rcv_clk_i    ( '0 ),
    .slink_rcv_clk_o    ( ),
    .slink_i            ( '0 ),
    .slink_o            ( ),
    .vga_hsync_o        ( ),
    .vga_vsync_o        ( ),
    .vga_red_o          ( ),
    .vga_green_o        ( ),
    .vga_blue_o         ( ),
    .usb_clk_i          ( 1'b0 ),
    .usb_rst_ni         ( 1'b1 ),
    .usb_dm_i           ( '0 ),
    .usb_dm_o           ( ),
    .usb_dm_oe_o        ( ),
    .usb_dp_i           ( '0 ),
    .usb_dp_o           ( ),
    .usb_dp_oe_o        ( )
  );

  // ---- 5. Dummy subordinate: axi_sim_mem ----
  axi_sim_mem #(
    .AddrWidth ( FusionCfg.AddrWidth   ),
    .DataWidth ( FusionCfg.AxiDataWidth ),
    .IdWidth    ( $bits(axi_slv_id_t) ),
    .UserWidth ( FusionCfg.AxiUserWidth ),
    .NumPorts  ( 1 ),
    .axi_req_t ( axi_slv_req_t ),
    .axi_rsp_t ( axi_slv_rsp_t )
  ) i_dummy_mem (
    .clk_i,
    .rst_ni,
    .axi_req_i ( ext_slv_req ),   // connects to external port signals
    .axi_rsp_o ( ext_slv_rsp )    // connects to external port signals
  );

endmodule