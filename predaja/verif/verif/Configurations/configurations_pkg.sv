package configurations_pkg;

   import uvm_pkg::*;
   `include "uvm_macros.svh"

   parameter bit [5 : 0] REG_IMG_W  = 6'h00;
   parameter bit [5 : 0] REG_IMG_H  = 6'h04;
   parameter bit [5 : 0] REG_TMP_W  = 6'h08;
   parameter bit [5 : 0] REG_TMP_H  = 6'h0C;
   parameter bit [5 : 0] REG_CTRL   = 6'h30;
   parameter bit [5 : 0] REG_STATUS = 6'h34;

   parameter int REGION_IMAGE    = 0;
   parameter int REGION_TEMPLATE = 1;
   parameter int REGION_RESULT   = 2;
   parameter int REGION_UNMAPPED = 3;

   parameter int TMP_WORDS = 1024;

   typedef enum {WRITE, READ} rw_e;
   typedef enum {ORDER_AW_FIRST, ORDER_W_FIRST, ORDER_SIMUL} order_e;

   `include "ncc_config.sv"

endpackage : configurations_pkg
