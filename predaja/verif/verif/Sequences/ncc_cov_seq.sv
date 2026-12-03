class ncc_cov_seq extends ncc_base_seq;

   `uvm_object_utils(ncc_cov_seq)

   function new(string name = "ncc_cov_seq");
      super.new(name);
   endfunction

   task body();
      bit [31 : 0] img[], tmp[], b[], rd[], old_val[], new_val[];
      bit [31 : 0] status;
      bit          ok;
      int unsigned iw[19], tw[19];

      // Scenario 1 : Upis 0 ne sme da pokrene jezgro
      reg_write(REG_CTRL, 0, ORDER_SIMUL);
      reg_read(REG_STATUS, status);
      if (status[1] == 1)
         `uvm_error("COV", "writing 0 to CTRL started the core")

      // Scenario 2 : 400 reči se deli na 256 + 144 i isti sablon se upisuje u sva tri redosleda
      img = new[400];
      foreach (img[i]) img[i] = (i * 37 + 11) % 256;
      mem_write(REGION_IMAGE, 0, img, ORDER_W_FIRST);

      tmp = new[64];
      foreach (tmp[i]) tmp[i] = (i * 53 + 7) % 256;
      mem_write(REGION_TEMPLATE, 0, tmp, ORDER_W_FIRST);
      mem_write(REGION_TEMPLATE, 0, tmp, ORDER_SIMUL);
      mem_write(REGION_TEMPLATE, 0, tmp, ORDER_AW_FIRST);

      // Scenario 3 : Šablon se ponavlja na svakih 1024 reči
      mem_read(REGION_TEMPLATE, TMP_WORDS, 4, rd);
      foreach (rd[i])
         if (rd[i] !== tmp[i])
            `uvm_error("COV", $sformatf("template word %0d: expected 0x%08x, got 0x%08x",
                                        TMP_WORDS + i, tmp[i], rd[i]))

      // Scenario 4 : Upisuje se samo donji bajt
      b = new[1];
      b[0] = 32'hABCD_EF5A;
      mem_write(REGION_IMAGE, 350, b, ORDER_AW_FIRST);
      mem_read(REGION_IMAGE, 350, 1, rd);
      if (rd[0] !== 32'h0000_005A)
         `uvm_error("COV", $sformatf("image: expected 0x0000005a, got 0x%08x", rd[0]))

      // Scenario 5 : Duzine brusta su 1,2,3 i 16
      b = new[1];  b[0] = 8'h11;                  mem_write(REGION_IMAGE, 300, b, ORDER_W_FIRST);
      b = new[2];  foreach (b[i]) b[i] = i + 1;   mem_write(REGION_IMAGE, 310, b, ORDER_SIMUL);
      b = new[3];  foreach (b[i]) b[i] = i + 1;   mem_write(REGION_IMAGE, 320, b, ORDER_AW_FIRST);
      b = new[16]; foreach (b[i]) b[i] = i + 1;   mem_write(REGION_IMAGE, 330, b, ORDER_W_FIRST);

      // Pogađaju se bin-ovi b1, b3 i b9 u cp_strb
      b = new[1];
      b[0] = 8'h5A; mem_write(REGION_IMAGE, 340, b, ORDER_AW_FIRST, 4'h1);
      b[0] = 8'h5B; mem_write(REGION_IMAGE, 341, b, ORDER_W_FIRST,  4'h3);
      b[0] = 8'h5C; mem_write(REGION_IMAGE, 342, b, ORDER_SIMUL,    4'h9);
      mem_read(REGION_IMAGE, 343, 1, old_val);
      b[0] = 8'hA5; mem_write(REGION_IMAGE, 343, b, ORDER_AW_FIRST, 4'hE);
      mem_read(REGION_IMAGE, 343, 1, new_val);
      if (new_val[0] !== old_val[0])
         `uvm_error("COV", "WSTRB = 0xE changed the memory")

      // Scenario 6: Sve dozvoljene kombinacije širina
      iw = '{ 1, 20, 20, 20, 45, 45, 45, 45, 45, 60, 60, 60, 60, 60, 90, 90, 90, 90, 90 };
      tw = '{ 1,  1,  5, 15,  1,  5, 15, 20, 30,  1,  5, 15, 20, 30,  1,  5, 15, 20, 30 };
      foreach (iw[k]) run_job(iw[k], 1, tw[k], 1);

      // visine
      run_job( 1, 45,  1, 15);
      run_job( 1, 90,  1, 30);
      run_job( 2, 60,  2, 20);
      run_job(60,  2, 20,  2);

      // Scenario 7: Upis u CTRL dok jezgro radi
      reg_write(REG_IMG_W, 20, ORDER_AW_FIRST);
      reg_write(REG_IMG_H, 20, ORDER_W_FIRST);
      reg_write(REG_TMP_W, 5, ORDER_SIMUL);
      reg_write(REG_TMP_H, 5, ORDER_AW_FIRST);
      reg_write(REG_CTRL, 1, ORDER_W_FIRST);
      reg_read(REG_STATUS, status);
      if (status[1] == 0) `uvm_warning("COV", "the core is no longer busy -- T7 was missed")
      reg_write(REG_CTRL, 0, ORDER_AW_FIRST);
      reg_read(REG_STATUS, status);
      if (status[1] == 0) `uvm_warning("COV", "the core is no longer busy -- T7 was missed")
      reg_write(REG_CTRL, 1, ORDER_SIMUL);
      wait_done(ok);

      // Scenario 8 : Upis 0 posle zavrsenog posla ne brise DONE
      reg_write(REG_CTRL, 0, ORDER_W_FIRST);
      reg_read(REG_STATUS, status);
      if (status[0] == 0)
         `uvm_error("COV", "writing 0 to CTRL cleared done")

      // Scenario 9: Region rezultata i nemapirani region
      b = new[2]; b[0] = 32'hDEAD; b[1] = 32'hBEEF;
      mem_write(REGION_RESULT, 0, b, ORDER_AW_FIRST);
      mem_write(REGION_RESULT, 2, b, ORDER_W_FIRST);
      mem_write(REGION_RESULT, 4, b, ORDER_SIMUL);
      mem_write(REGION_UNMAPPED, 0, b, ORDER_AW_FIRST);
      mem_write(REGION_UNMAPPED, 2, b, ORDER_W_FIRST);
      mem_write(REGION_UNMAPPED, 4, b, ORDER_SIMUL);
      mem_read(REGION_UNMAPPED, 0, 2, rd);
      foreach (rd[i])
         if (rd[i] !== 0)
            `uvm_error("COV", $sformatf("unmapped region: expected 0, got 0x%08x", rd[i]))

      // Mapa rezultata mora biti ne promenjena, proverava se u scoreboard
      mem_read(REGION_RESULT, 0, 256, rd);
   endtask : body

endclass : ncc_cov_seq
