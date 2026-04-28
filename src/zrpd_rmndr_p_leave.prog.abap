*&---------------------------------------------------------------------*
*& Report ZRPD_RMNDR_P_LEAVE
*&---------------------------------------------------------------------*
*& Izin Hatirlatma - Submit Program (PNP)
*& Personel izin bitisi yaklasan calisanlari tespit eder,
*& mail alici ve degisken bilgilerini memory ile ana programa dondurur.
*&---------------------------------------------------------------------*
REPORT zrpd_rmndr_p_leave.

TABLES: pernr.

INFOTYPES: 0001, 0002, 0105, 2001.

*----------------------------------------------------------------------*
* Constants
*----------------------------------------------------------------------*
CONSTANTS: gc_mem_receiver TYPE char30 VALUE 'ZRPD_RMNDR_RECEIVER',
           gc_mem_variable TYPE char30 VALUE 'ZRPD_RMNDR_VARIABLES',
           gc_mem_noalv    TYPE char30 VALUE 'ZRPD_RMNDR_NOALV'.

*----------------------------------------------------------------------*
* Types
*----------------------------------------------------------------------*
TYPES: ty_mails TYPE STANDARD TABLE OF ad_smtpadr WITH DEFAULT KEY,
       BEGIN OF ty_result,
         pernr     TYPE persno,
         ename     TYPE emnam,
         bukrs     TYPE bukrs,
         werks     TYPE persa,
         btrtl     TYPE btrtl,
         orgeh     TYPE orgeh,
         awart     TYPE awart,
         begda     TYPE begda,
         endda     TYPE endda,
         beguz     TYPE beguz,
         enduz     TYPE enduz,
         stdaz     TYPE stdaz,
         abwtg     TYPE abwtg,
         kaltg     TYPE kaltg,
         abrst     TYPE abrst,
         abrtg     TYPE abrtg,
         difday    TYPE i,
         to_mails  TYPE ty_mails,
         cc_mails  TYPE ty_mails,
       END OF ty_result.

*----------------------------------------------------------------------*
* Data
*----------------------------------------------------------------------*
DATA: gt_config   TYPE TABLE OF zrpd_rmndr_t_lve,
      gs_config   TYPE zrpd_rmndr_t_lve,
      gt_result   TYPE TABLE OF ty_result,
      gs_result   TYPE ty_result,
      gt_receiver TYPE zrpd_tt_reciever,
      gt_variable TYPE zrpd_tt_mail_variables,
      gv_noalv    TYPE char1.

*----------------------------------------------------------------------*
* START-OF-SELECTION
*----------------------------------------------------------------------*
START-OF-SELECTION.

  PERFORM read_config.
  IMPORT lv_noalv = gv_noalv FROM MEMORY ID gc_mem_noalv.

GET pernr.

  PERFORM process_pernr.

END-OF-SELECTION.

  PERFORM build_mail_data.
  PERFORM export_to_memory.

  IF gv_noalv IS INITIAL.
    PERFORM display_alv.
  ENDIF.

*&---------------------------------------------------------------------*
*& Form READ_CONFIG
*&---------------------------------------------------------------------*
FORM read_config.
  SELECT * FROM zrpd_rmndr_t_lve INTO TABLE gt_config.
  IF gt_config IS INITIAL.
    MESSAGE 'Izin hatirlatma konfigurasyonu bulunamadi.' TYPE 'E'.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form FIND_CONFIG
*& BUKRS uyanlar arasinda PERSG/PERSK eslemesi:
*&   - PERSG bos config = tum PERSG'ler icin gecerli (wildcard)
*&   - PERSK bos config = tum PERSK'ler icin gecerli (wildcard)
*& Spesifik kayit oncelikli, sonra wildcard
*&---------------------------------------------------------------------*
FORM find_config
  USING iv_bukrs TYPE bukrs
        iv_persg TYPE persg
        iv_persk TYPE persk
  CHANGING cs_config TYPE zrpd_rmndr_t_lve
           cv_found  TYPE abap_bool.

  CLEAR: cs_config, cv_found.

  " Spesifiklik onceligi: PERSG+PERSK > PERSG > PERSK > wildcard
  LOOP AT gt_config INTO cs_config
    WHERE bukrs = iv_bukrs
      AND ( persg IS INITIAL OR persg = iv_persg )
      AND ( persk IS INITIAL OR persk = iv_persk ).

    cv_found = abap_true.
    " Tam eslesme bulundu mu?
    IF cs_config-persg = iv_persg AND cs_config-persk = iv_persk.
      RETURN.
    ENDIF.
  ENDLOOP.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form PROCESS_PERNR
*&---------------------------------------------------------------------*
FORM process_pernr.
  DATA: lv_endda_plus TYPE sy-datum,
        lv_diff       TYPE i,
        lv_mail       TYPE ad_smtpadr,
        lt_mgr_mails  TYPE ty_mails,
        lv_found      TYPE abap_bool.

  CHECK p0001[] IS NOT INITIAL.
  READ TABLE p0001 INDEX 1 INTO DATA(ls_0001).

  PERFORM find_config
    USING ls_0001-bukrs ls_0001-persg ls_0001-persk
    CHANGING gs_config lv_found.
  CHECK lv_found = abap_true.

  " IT0105 - mail adresi kontrol
  LOOP AT p0105 INTO DATA(ls_0105)
    WHERE subty = gs_config-subty_mail
      AND begda <= pn-endda
      AND endda >= pn-begda.
    lv_mail = ls_0105-usrid_long.
    EXIT.
  ENDLOOP.
  CHECK lv_mail IS NOT INITIAL.

  " PA2001 - izin kaydi
  LOOP AT p2001 INTO DATA(ls_2001)
    WHERE awart = gs_config-awart.

    lv_diff = ls_2001-endda - ls_2001-begda + 1.
    CHECK lv_diff >= gs_config-difday.

    lv_endda_plus = ls_2001-endda + 15.
    CHECK lv_endda_plus >= pn-begda AND lv_endda_plus <= pn-endda.

    " Tesis yoneticilerinin mailleri
    CLEAR lt_mgr_mails.
    IF gs_config-send_plant = abap_true.
      PERFORM get_plant_mgr_mails
        USING ls_0001-werks gs_config-subty_mail
        CHANGING lt_mgr_mails.
    ENDIF.

    READ TABLE p0002 INDEX 1 INTO DATA(ls_0002).
    gs_result-pernr  = pernr-pernr.
    gs_result-ename  = |{ ls_0002-vorna } { ls_0002-nachn }|.
    gs_result-bukrs  = ls_0001-bukrs.
    gs_result-werks  = ls_0001-werks.
    gs_result-btrtl  = ls_0001-btrtl.
    gs_result-orgeh  = ls_0001-orgeh.
    gs_result-awart  = ls_2001-awart.
    gs_result-begda  = ls_2001-begda.
    gs_result-endda  = ls_2001-endda.
    gs_result-beguz  = ls_2001-beguz.
    gs_result-enduz  = ls_2001-enduz.
    gs_result-stdaz  = ls_2001-stdaz.
    gs_result-abwtg  = ls_2001-abwtg.
    gs_result-kaltg  = ls_2001-kaltg.
    gs_result-abrst  = ls_2001-abrst.
    gs_result-abrtg  = ls_2001-abrtg.
    gs_result-difday = lv_diff.

    APPEND lv_mail TO gs_result-to_mails.
    gs_result-cc_mails = lt_mgr_mails.
    IF gs_config-cc_mail IS NOT INITIAL.
      APPEND gs_config-cc_mail TO gs_result-cc_mails.
    ENDIF.

    APPEND gs_result TO gt_result.
    CLEAR gs_result.
  ENDLOOP.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form GET_PLANT_MGR_MAILS
*&---------------------------------------------------------------------*
FORM get_plant_mgr_mails
  USING iv_werks      TYPE persa
        iv_subty_mail TYPE zrpd_rmndr_de_smail
  CHANGING ct_mails TYPE ty_mails.

  DATA: lt_usrid     TYPE TABLE OF t526-usrid,
        lv_mgr_pernr TYPE persno,
        lv_mail      TYPE ad_smtpadr.

  CLEAR ct_mails.

  SELECT usrid FROM t526
    INTO TABLE lt_usrid
    WHERE werks = iv_werks
      AND usrid <> ''.
  CHECK lt_usrid IS NOT INITIAL.

  LOOP AT lt_usrid INTO DATA(lv_usrid).
    SELECT SINGLE pernr FROM pa0105
      INTO lv_mgr_pernr
      WHERE subty = '0001'
        AND usrid = lv_usrid
        AND begda <= sy-datum
        AND endda >= sy-datum.
    CHECK sy-subrc = 0.

    CLEAR lv_mail.
    SELECT SINGLE usrid_long FROM pa0105
      INTO lv_mail
      WHERE pernr = lv_mgr_pernr
        AND subty = iv_subty_mail
        AND begda <= sy-datum
        AND endda >= sy-datum.

    IF lv_mail IS NOT INITIAL.
      APPEND lv_mail TO ct_mails.
    ENDIF.
  ENDLOOP.

  SORT ct_mails.
  DELETE ADJACENT DUPLICATES FROM ct_mails.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form FORMAT_DATE
*&---------------------------------------------------------------------*
FORM format_date USING iv_date TYPE sy-datum
                 CHANGING cv_text TYPE string.
  cv_text = iv_date+6(2) && '.' && iv_date+4(2) && '.' && iv_date(4).
ENDFORM.

*&---------------------------------------------------------------------*
*& Form BUILD_MAIL_DATA
*&---------------------------------------------------------------------*
FORM build_mail_data.
  DATA: ls_receiver TYPE zrpd_s_reciever,
        lv_begda    TYPE string,
        lv_endda    TYPE string.

  CHECK gt_result IS NOT INITIAL.

  LOOP AT gt_result INTO gs_result.
    LOOP AT gs_result-to_mails INTO DATA(lv_to).
      ls_receiver-receiver = lv_to.
      ls_receiver-rec_type = '1'.
      APPEND ls_receiver TO gt_receiver.
      CLEAR ls_receiver.
    ENDLOOP.

    LOOP AT gs_result-cc_mails INTO DATA(lv_cc).
      ls_receiver-receiver = lv_cc.
      ls_receiver-rec_type = '2'.
      APPEND ls_receiver TO gt_receiver.
      CLEAR ls_receiver.
    ENDLOOP.

    PERFORM format_date USING gs_result-begda CHANGING lv_begda.
    PERFORM format_date USING gs_result-endda CHANGING lv_endda.

    APPEND VALUE #( fieldname = '!PERNR!'  value = gs_result-pernr )  TO gt_variable.
    APPEND VALUE #( fieldname = '!ENAME!'  value = gs_result-ename )  TO gt_variable.
    APPEND VALUE #( fieldname = '!BUKRS!'  value = gs_result-bukrs )  TO gt_variable.
    APPEND VALUE #( fieldname = '!WERKS!'  value = gs_result-werks )  TO gt_variable.
    APPEND VALUE #( fieldname = '!ORGEH!'  value = gs_result-orgeh )  TO gt_variable.
    APPEND VALUE #( fieldname = '!AWART!'  value = gs_result-awart )  TO gt_variable.
    APPEND VALUE #( fieldname = '!BEGDA!'  value = lv_begda )         TO gt_variable.
    APPEND VALUE #( fieldname = '!ENDDA!'  value = lv_endda )         TO gt_variable.
    APPEND VALUE #( fieldname = '!BEGUZ!'  value = gs_result-beguz )  TO gt_variable.
    APPEND VALUE #( fieldname = '!ENDUZ!'  value = gs_result-enduz )  TO gt_variable.
    APPEND VALUE #( fieldname = '!STDAZ!'  value = gs_result-stdaz )  TO gt_variable.
    APPEND VALUE #( fieldname = '!ABWTG!'  value = gs_result-abwtg )  TO gt_variable.
    APPEND VALUE #( fieldname = '!KALTG!'  value = gs_result-kaltg )  TO gt_variable.
    APPEND VALUE #( fieldname = '!ABRST!'  value = gs_result-abrst )  TO gt_variable.
    APPEND VALUE #( fieldname = '!ABRTG!'  value = gs_result-abrtg )  TO gt_variable.
    APPEND VALUE #( fieldname = '!DIFDAY!' value = gs_result-difday ) TO gt_variable.
  ENDLOOP.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form EXPORT_TO_MEMORY
*&---------------------------------------------------------------------*
FORM export_to_memory.
  EXPORT gt_receiver = gt_receiver TO MEMORY ID gc_mem_receiver.
  EXPORT gt_variable = gt_variable TO MEMORY ID gc_mem_variable.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form DISPLAY_ALV
*&---------------------------------------------------------------------*
FORM display_alv.
  DATA: lt_fcat   TYPE slis_t_fieldcat_alv,
        ls_fcat   TYPE slis_fieldcat_alv,
        ls_layout TYPE slis_layout_alv.

  DEFINE add_field.
    CLEAR ls_fcat.
    ls_fcat-fieldname = &1.
    ls_fcat-seltext_m = &2.
    ls_fcat-col_pos   = &3.
    APPEND ls_fcat TO lt_fcat.
  END-OF-DEFINITION.

  add_field 'PERNR'  'Personel No'    1.
  add_field 'ENAME'  'Ad Soyad'       2.
  add_field 'BUKRS'  'Sirket Kodu'    3.
  add_field 'WERKS'  'Tesis'          4.
  add_field 'BTRTL'  'Alt Birim'      5.
  add_field 'ORGEH'  'Org. Birimi'    6.
  add_field 'AWART'  'Izin Turu'      7.
  add_field 'BEGDA'  'Baslangic'      8.
  add_field 'ENDDA'  'Bitis'          9.
  add_field 'BEGUZ'  'Baslama Saati'  10.
  add_field 'ENDUZ'  'Bitis Saati'    11.
  add_field 'STDAZ'  'Saat Sayisi'    12.
  add_field 'ABWTG'  'Devamsizlik Gun' 13.
  add_field 'KALTG'  'Takvim Gunu'   14.
  add_field 'ABRST'  'Hesaplama Saat' 15.
  add_field 'ABRTG'  'Hesaplama Gun'  16.
  add_field 'DIFDAY' 'Izin Suresi'    17.

  ls_layout-colwidth_optimize = abap_true.
  ls_layout-zebra             = abap_true.

  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY'
    EXPORTING
      i_callback_program = sy-repid
      is_layout          = ls_layout
      it_fieldcat        = lt_fcat
    TABLES
      t_outtab           = gt_result
    EXCEPTIONS
      OTHERS             = 1.
ENDFORM.
