*---------------------------------------------------------------------*
*    program for:   TABLEFRAME_ZRPD_RMNDR_FG_01
*---------------------------------------------------------------------*
FUNCTION TABLEFRAME_ZRPD_RMNDR_FG_01   .

  PERFORM TABLEFRAME TABLES X_HEADER X_NAMTAB DBA_SELLIST DPL_SELLIST
                            EXCL_CUA_FUNCT
                     USING  CORR_NUMBER VIEW_ACTION VIEW_NAME.

ENDFUNCTION.
