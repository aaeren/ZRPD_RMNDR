*---------------------------------------------------------------------*
*    view related data declarations
*---------------------------------------------------------------------*
*...processing: ZRPD_RMNDR_T_CNF................................*
DATA:  BEGIN OF STATUS_ZRPD_RMNDR_T_CNF              .   "state vector
         INCLUDE STRUCTURE VIMSTATUS.
DATA:  END OF STATUS_ZRPD_RMNDR_T_CNF              .
CONTROLS: TCTRL_ZRPD_RMNDR_T_CNF
            TYPE TABLEVIEW USING SCREEN '0001'.
*...processing: ZRPD_RMNDR_T_LVE................................*
DATA:  BEGIN OF STATUS_ZRPD_RMNDR_T_LVE              .   "state vector
         INCLUDE STRUCTURE VIMSTATUS.
DATA:  END OF STATUS_ZRPD_RMNDR_T_LVE              .
CONTROLS: TCTRL_ZRPD_RMNDR_T_LVE
            TYPE TABLEVIEW USING SCREEN '0002'.
*.........table declarations:.................................*
TABLES: *ZRPD_RMNDR_T_CNF              .
TABLES: *ZRPD_RMNDR_T_LVE              .
TABLES: ZRPD_RMNDR_T_CNF               .
TABLES: ZRPD_RMNDR_T_LVE               .

* general table data declarations..............
  INCLUDE LSVIMTDT                                .
