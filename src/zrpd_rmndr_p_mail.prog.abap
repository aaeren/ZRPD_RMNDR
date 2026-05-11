*&---------------------------------------------------------------------*
*& Report ZRPD_RMNDR_P_MAIL
*&---------------------------------------------------------------------*
*& Mail Reminder - Ana Program (Orkestrator)
*& Config tablosundan program/varyant/sablon bilgisini okur,
*& submit programi calistirir, donen veriyle mail gonderir.
*&---------------------------------------------------------------------*
REPORT zrpd_rmndr_p_mail.

TABLES pernr.

*----------------------------------------------------------------------*
* Selection Screen
*----------------------------------------------------------------------*
PARAMETERS p_cfgid TYPE zrpd_rmndr_de_cfgid OBLIGATORY.

SELECT-OPTIONS s_pernr FOR pernr-pernr.

PARAMETERS: p_begda TYPE sy-datum,
            p_endda TYPE sy-datum.

*----------------------------------------------------------------------*
* Constants
*----------------------------------------------------------------------*
CONSTANTS: gc_mem_receiver TYPE char30 VALUE 'ZRPD_RMNDR_RECEIVER',
           gc_mem_variable TYPE char30 VALUE 'ZRPD_RMNDR_VARIABLES',
           gc_mem_tables   TYPE char30 VALUE 'ZRPD_RMNDR_TABLES',
           gc_mem_attach   TYPE char30 VALUE 'ZRPD_RMNDR_ATTACH',
           gc_mem_subject  TYPE char30 VALUE 'ZRPD_RMNDR_SUBJECT',
           gc_mem_sender   TYPE char30 VALUE 'ZRPD_RMNDR_SENDER',
           gc_mem_noalv    TYPE char30 VALUE 'ZRPD_RMNDR_NOALV'.

*----------------------------------------------------------------------*
* Data
*----------------------------------------------------------------------*
DATA: gs_config       TYPE zrpd_rmndr_t_cnf,
      gt_receiver     TYPE zrpd_tt_reciever,
      gt_variable     TYPE zrpd_tt_mail_variables,
      gt_attach       TYPE zrpd_tt_mail_attachments,
      gv_subject      TYPE so_obj_des,
      gv_sender       TYPE ad_smtpadr,
      gv_template     TYPE w3objid,
      gt_return       TYPE tab_bapiret1,
      gv_dates_filled TYPE abap_bool.

*----------------------------------------------------------------------*
* START-OF-SELECTION
*----------------------------------------------------------------------*
START-OF-SELECTION.

  IF p_begda IS NOT INITIAL OR p_endda IS NOT INITIAL.
    gv_dates_filled = abap_true.
  ENDIF.

  IF p_begda IS INITIAL.
    p_begda = sy-datum.
  ENDIF.
  IF p_endda IS INITIAL.
    p_endda = sy-datum.
  ENDIF.

  PERFORM read_config.
  PERFORM run_submit.
  PERFORM import_data.
  PERFORM send_mail.
  PERFORM write_log.

*&---------------------------------------------------------------------*
*& Form READ_CONFIG
*&---------------------------------------------------------------------*
FORM read_config.
  SELECT SINGLE * FROM zrpd_rmndr_t_cnf
    INTO gs_config
    WHERE cfg_id = p_cfgid
      AND active = abap_true.

  IF sy-subrc <> 0.
    MESSAGE |Konfigurasyon { p_cfgid } bulunamadi veya aktif degil.| TYPE 'E'.
  ENDIF.

  IF gs_config-prog_name IS INITIAL.
    MESSAGE 'Program adi bos.' TYPE 'E'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form RUN_SUBMIT
*&---------------------------------------------------------------------*
FORM run_submit.
  DATA: lv_noalv TYPE char1 VALUE 'X',
        lt_rspar TYPE STANDARD TABLE OF rsparams WITH EMPTY KEY,
        ls_rspar TYPE rsparams.

  FREE MEMORY ID gc_mem_receiver.
  FREE MEMORY ID gc_mem_variable.
  FREE MEMORY ID gc_mem_tables.
  FREE MEMORY ID gc_mem_attach.
  FREE MEMORY ID gc_mem_subject.
  FREE MEMORY ID gc_mem_sender.

  " Submit programa ALV gosterme sinyali gonder
  EXPORT lv_noalv = lv_noalv TO MEMORY ID gc_mem_noalv.

  " Sicil select-options (bos ise tum personel)
  LOOP AT s_pernr.
    CLEAR ls_rspar.
    ls_rspar-selname = 'PNPPERNR'.
    ls_rspar-kind    = 'S'.
    ls_rspar-sign    = s_pernr-sign.
    ls_rspar-option  = s_pernr-option.
    ls_rspar-low     = s_pernr-low.
    ls_rspar-high    = s_pernr-high.
    APPEND ls_rspar TO lt_rspar.
  ENDLOOP.

  " Tarih radio butonlari: dolu ise PNPTIMR6 (diger donem), bos ise PNPTIMR1 (bugun)
  CLEAR ls_rspar.
  ls_rspar-kind = 'P'.
  ls_rspar-low  = 'X'.
  IF gv_dates_filled = abap_true.
    ls_rspar-selname = 'PNPTIMR6'.
  ELSE.
    ls_rspar-selname = 'PNPTIMR1'.
  ENDIF.
  APPEND ls_rspar TO lt_rspar.

  " Tarih alanlari (bos ise sy-datum START-OF-SELECTION'da atandi)
  CLEAR ls_rspar.
  ls_rspar-selname = 'PNPBEGDA'.
  ls_rspar-kind    = 'P'.
  ls_rspar-low     = p_begda.
  APPEND ls_rspar TO lt_rspar.

  CLEAR ls_rspar.
  ls_rspar-selname = 'PNPENDDA'.
  ls_rspar-kind    = 'P'.
  ls_rspar-low     = p_endda.
  APPEND ls_rspar TO lt_rspar.

  IF gs_config-variant IS NOT INITIAL.
    SUBMIT (gs_config-prog_name)
      USING SELECTION-SET gs_config-variant
      WITH SELECTION-TABLE lt_rspar
      AND RETURN.
  ELSE.
    SUBMIT (gs_config-prog_name)
      WITH SELECTION-TABLE lt_rspar
      AND RETURN.
  ENDIF.

  FREE MEMORY ID gc_mem_noalv.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form IMPORT_DATA
*&---------------------------------------------------------------------*
FORM import_data.
  IMPORT gt_receiver = gt_receiver FROM MEMORY ID gc_mem_receiver.
  IMPORT gt_variable = gt_variable FROM MEMORY ID gc_mem_variable.
  IMPORT gt_attach   = gt_attach   FROM MEMORY ID gc_mem_attach.

  IMPORT gv_subject = gv_subject FROM MEMORY ID gc_mem_subject.
  IF gv_subject IS INITIAL.
    gv_subject = gs_config-mail_subject.
  ENDIF.

  IMPORT gv_sender = gv_sender FROM MEMORY ID gc_mem_sender.
  IF gv_sender IS INITIAL.
    gv_sender = gs_config-sender.
  ENDIF.

  gv_template = gs_config-mail_template.

  IF gt_receiver IS INITIAL.
    MESSAGE 'Submit programdan alici bilgisi donmedi.' TYPE 'E'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form SEND_MAIL
*&---------------------------------------------------------------------*
FORM send_mail.
  gt_return = zcl_rpd_send_email=>send_email(
    iv_template    = gv_template
    iv_subject     = gv_subject
    iv_sender      = gv_sender
    it_receiver    = gt_receiver
    it_variables   = gt_variable
    it_attachments = gt_attach ).
ENDFORM.

*&---------------------------------------------------------------------*
*& Form WRITE_LOG
*&---------------------------------------------------------------------*
FORM write_log.
  IF gt_return IS INITIAL.
    WRITE: / 'Mail basariyla gonderildi.'.
    WRITE: / |Konfigurasyon: { p_cfgid }|.
    WRITE: / |Program: { gs_config-prog_name }|.
    WRITE: / |Alici sayisi: { lines( gt_receiver ) }|.
  ELSE.
    WRITE: / 'Mail gonderim sonucu:'.
    LOOP AT gt_return INTO DATA(ls_return).
      WRITE: / |{ ls_return-type }: { ls_return-message }|.
    ENDLOOP.
  ENDIF.
ENDFORM.
