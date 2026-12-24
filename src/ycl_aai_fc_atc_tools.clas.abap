CLASS ycl_aai_fc_atc_tools DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS c_error TYPE string VALUE 'Error while creating the ATC Run'.

    "Executes an ATC check for the objects of a transport request or task and returns the findings
    METHODS run
      IMPORTING
                i_transport_request TYPE yde_aai_fc_transport_request
                i_check_variant     TYPE sci_chkv OPTIONAL
      RETURNING VALUE(r_response)   TYPE string.

    "Returns the findings of the latest ATC check of the current user, executed with the method run
    METHODS get_results
      IMPORTING
                i_transport_request TYPE yde_aai_fc_transport_request
      RETURNING VALUE(r_response)   TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    TYPES: BEGIN OF ty_result_s,
             display_id       TYPE satc_ac_resulth-display_id,
             title            TYPE satc_ac_resulth-title,
             chk_profile_name TYPE satc_ac_resulth-chk_profile_name,
             scheduled_on_ts  TYPE satc_ac_resulth-scheduled_on_ts,
             is_complete      TYPE satc_ac_resulth-is_complete,
             count_plnerr     TYPE satc_ac_resulth-count_plnerr,
           END OF ty_result_s,

           BEGIN OF ty_sorted_finding_s,
             severity TYPE i,
             objtype  TYPE scir_rest-objtype,
             objname  TYPE scir_rest-objname,
             sobjname TYPE scir_rest-sobjname,
             line     TYPE scir_rest-line,
             index    TYPE i,
           END OF ty_sorted_finding_s,

           ty_sorted_finding_t TYPE STANDARD TABLE OF ty_sorted_finding_s WITH EMPTY KEY.

    CONSTANTS: mc_default_variant TYPE sci_chkv VALUE 'DEFAULT' ##NO_TEXT,
               mc_max_findings    TYPE i VALUE 200,
               mc_max_failures    TYPE i VALUE 50,
               mc_severity_error  TYPE i VALUE 1,
               mc_severity_warn   TYPE i VALUE 2,
               mc_severity_other  TYPE i VALUE 3.

    "Source code of the include read last
    DATA: _source_include TYPE progname,
          _t_source       TYPE string_table.

    METHODS _get_default_variant
      IMPORTING
                i_o_factory      TYPE REF TO cl_satc_api_factory
                i_o_object_set   TYPE REF TO if_satc_object_set
      RETURNING VALUE(r_variant) TYPE sci_chkv.

    METHODS _get_response
      IMPORTING
                i_o_result_access TYPE REF TO if_satc_result_access
      RETURNING VALUE(r_response) TYPE string
      RAISING   cx_satc_failure.

    METHODS _get_findings_text
      IMPORTING
                i_t_findings           TYPE scit_rest
                i_t_findings_extension TYPE satc_ci_findings_extension
                i_t_sorted_findings    TYPE ty_sorted_finding_t
                i_date                 TYPE d
                i_time                 TYPE t
      RETURNING VALUE(r_text)          TYPE string.

    METHODS _get_failures_text
      IMPORTING
                i_display_id  TYPE satc_ac_resulth-display_id
      RETURNING VALUE(r_text) TYPE string.

    METHODS _get_position_text
      IMPORTING
                i_s_finding            TYPE scir_rest
      RETURNING VALUE(r_position_text) TYPE string.

    METHODS _get_source_line
      IMPORTING
                i_s_finding          TYPE scir_rest
                i_date               TYPE d
                i_time               TYPE t
      RETURNING VALUE(r_source_line) TYPE string.

    "Converts a UTC time stamp to the date and time of the system (sy-datum, sy-uzeit)
    METHODS _convert_timestamp
      IMPORTING
        i_timestamp TYPE satc_ac_resulth-scheduled_on_ts
      EXPORTING
        e_date      TYPE d
        e_time      TYPE t.

ENDCLASS.



CLASS ycl_aai_fc_atc_tools IMPLEMENTATION.

  METHOD run.

    DATA: lo_result_access    TYPE REF TO if_satc_result_access,
          lo_exception        TYPE REF TO cx_root,
          l_transport_request TYPE trkorr,
          l_check_variant     TYPE sci_chkv,
          l_description       TYPE satc_d_description.

    CLEAR r_response.

    l_transport_request = to_upper( condense( i_transport_request ) ).
    l_check_variant = to_upper( condense( i_check_variant ) ).

    IF l_transport_request IS INITIAL.
      r_response = 'The transport request is mandatory.'.
      RETURN.
    ENDIF.

    TRY.

        DATA(lo_factory) = NEW cl_satc_api_factory( ).

        DATA(lo_object_set) = cl_satc_object_set_factory=>create_for_transport( i_transport = l_transport_request ).

        "In function calls of agents, omitted parameters are passed with initial values
        IF l_check_variant IS INITIAL.
          l_check_variant = me->_get_default_variant( i_o_factory    = lo_factory
                                                      i_o_object_set = lo_object_set ).
        ENDIF.

        DATA(lo_variant) = lo_factory->get_repository( )->load_ci_check_variant( i_name = l_check_variant ).

        "The method get_results finds the result by this description
        l_description = l_transport_request.

        DATA(lo_configuration) = lo_factory->create_run_config_with_chk_var( i_object_set    = lo_object_set
                                                                             i_check_variant = lo_variant
                                                                             i_description   = l_description ).

        lo_configuration->set_pragma_option( i_option = if_satc_run_configuration=>c_pragma_option-suppress_findings ).

        lo_factory->create_run_controller( lo_configuration )->run( IMPORTING e_result_access = lo_result_access ).

        r_response = me->_get_response( lo_result_access ).

      CATCH cx_satc_empty_object_set.

        r_response = |The transport request { l_transport_request } contains no objects that can be checked.|.

      CATCH cx_satc_api_failure_static
            cx_satc_api_failure_no_check
            cx_sca_ds_failure INTO lo_exception.

        r_response = |{ c_error }: { lo_exception->get_text( ) }|.

    ENDTRY.

  ENDMETHOD.

  METHOD get_results.

    DATA: lt_results          TYPE STANDARD TABLE OF ty_result_s WITH EMPTY KEY,
          lo_exception        TYPE REF TO cx_root,
          l_transport_request TYPE trkorr.

    CLEAR r_response.

    l_transport_request = to_upper( condense( i_transport_request ) ).

    IF l_transport_request IS INITIAL.
      r_response = 'The transport request is mandatory.'.
      RETURN.
    ENDIF.

    SELECT display_id, title, chk_profile_name, scheduled_on_ts, is_complete, count_plnerr
      FROM satc_ac_resulth
      WHERE scheduled_by = @sy-uname
        AND title = @l_transport_request
      INTO CORRESPONDING FIELDS OF TABLE @lt_results.   "#EC CI_GENBUFF

    IF lt_results IS INITIAL.

      r_response = |No ATC result found for transport request { l_transport_request } and user { sy-uname }. | &&
                   |Only checks executed with the ATC tools are found, and old results are deleted regularly.|.

      RETURN.

    ENDIF.

    SORT lt_results BY scheduled_on_ts DESCENDING.

    READ TABLE lt_results ASSIGNING FIELD-SYMBOL(<ls_result>) WITH KEY is_complete = abap_true.

    IF sy-subrc <> 0.

      r_response = |The ATC check of transport request { l_transport_request } is not complete. It is still running or was terminated.|.

      RETURN.

    ENDIF.

    DATA(l_index) = sy-tabix.

    TRY.

        r_response = me->_get_response( NEW cl_satc_api_factory( )->create_result_access( i_result_id = <ls_result>-display_id ) ).

      CATCH cx_satc_api_failure_static
            cx_satc_api_failure_no_check INTO lo_exception.

        r_response = |Error while reading the ATC result: { lo_exception->get_text( ) }|.

        RETURN.

    ENDTRY.

    IF l_index > 1.
      r_response = |NOTE: A newer ATC check is not complete. It is still running or was terminated. | &&
                   |This is an older result.{ cl_abap_char_utilities=>newline }{ r_response }|.
    ENDIF.

  ENDMETHOD.

  METHOD _get_default_variant.

    "The configuration without check variant contains the default variant of the system
    DATA(lo_variant) = i_o_factory->create_run_configuration( i_object_set = i_o_object_set )->get_check_variant( ).

    IF lo_variant IS INSTANCE OF cl_satc_ci_check_variant.
      r_variant = CAST cl_satc_ci_check_variant( lo_variant )->name.
    ENDIF.

    IF r_variant IS INITIAL.
      r_variant = mc_default_variant.
    ENDIF.

  ENDMETHOD.

  METHOD _get_response.

    DATA: ls_result          TYPE ty_result_s,
          lt_sorted_findings TYPE ty_sorted_finding_t,
          l_errors           TYPE i,
          l_warnings         TYPE i,
          l_others           TYPE i,
          l_information      TYPE i,
          l_severity         TYPE i.

    DATA(l_newline) = cl_abap_char_utilities=>newline.

    i_o_result_access->get_findings(
      EXPORTING
        i_ext_field_list     = VALUE #( description_lines = abap_true )
      IMPORTING
        e_findings           = DATA(lt_findings)
        e_findings_extension = DATA(lt_findings_extension) ).

    SELECT SINGLE display_id, title, chk_profile_name, scheduled_on_ts, is_complete, count_plnerr
      FROM satc_ac_resulth
      WHERE display_id = @i_o_result_access->result_id
      INTO CORRESPONDING FIELDS OF @ls_result.

    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE cx_satc_failure
        EXPORTING
          i_error_message = 'The result of the check was not found.' ##NO_TEXT.
    ENDIF.

    LOOP AT lt_findings ASSIGNING FIELD-SYMBOL(<ls_finding>).

      DATA(l_index) = sy-tabix.

      CASE <ls_finding>-kind.
        WHEN 'E'.
          l_errors = l_errors + 1.
          l_severity = mc_severity_error.
        WHEN 'W'.
          l_warnings = l_warnings + 1.
          l_severity = mc_severity_warn.
        WHEN 'N'.
          "Information messages are only counted
          l_information = l_information + 1.
          CONTINUE.
        WHEN OTHERS.
          l_others = l_others + 1.
          l_severity = mc_severity_other.
      ENDCASE.

      APPEND VALUE #( severity = l_severity
                      objtype  = <ls_finding>-objtype
                      objname  = <ls_finding>-objname
                      sobjname = <ls_finding>-sobjname
                      line     = <ls_finding>-line
                      index    = l_index ) TO lt_sorted_findings.

    ENDLOOP.

    SORT lt_sorted_findings BY severity objtype objname sobjname line index.

    me->_convert_timestamp(
      EXPORTING
        i_timestamp = ls_result-scheduled_on_ts
      IMPORTING
        e_date      = DATA(l_date)
        e_time      = DATA(l_time) ).

    r_response = |ATC check of transport request { ls_result-title }{ l_newline }| &&
                 |Check variant: { ls_result-chk_profile_name }{ l_newline }| &&
                 |Executed on: { l_date DATE = ISO } { l_time TIME = ISO }{ l_newline }| &&
                 |Current system date and time: { sy-datum DATE = ISO } { sy-uzeit TIME = ISO }{ l_newline }| &&
                 |Errors: { l_errors }, warnings: { l_warnings }, information messages (not listed): { l_information }|.

    IF l_others > 0.
      r_response = |{ r_response }, other messages: { l_others }|.
    ENDIF.

    r_response = |{ r_response }, failed checks: { ls_result-count_plnerr }{ l_newline }|.

    IF ls_result-count_plnerr > 0.
      r_response = r_response && me->_get_failures_text( ls_result-display_id ).
    ENDIF.

    IF lt_sorted_findings IS INITIAL.

      r_response = |{ r_response }{ l_newline }No errors or warnings found.|.

      RETURN.

    ENDIF.

    IF lines( lt_sorted_findings ) > mc_max_findings.

      r_response = |{ r_response }{ l_newline }Only the first { mc_max_findings } of { lines( lt_sorted_findings ) } findings are listed, errors first.{ l_newline }|.

      DELETE lt_sorted_findings FROM mc_max_findings + 1.

    ENDIF.

    r_response = r_response && me->_get_findings_text( i_t_findings           = lt_findings
                                                       i_t_findings_extension = lt_findings_extension
                                                       i_t_sorted_findings    = lt_sorted_findings
                                                       i_date                 = l_date
                                                       i_time                 = l_time ).

  ENDMETHOD.

  METHOD _get_findings_text.

    DATA: ls_previous   TYPE ty_sorted_finding_s,
          l_description TYPE string.

    DATA(l_newline) = cl_abap_char_utilities=>newline.

    LOOP AT i_t_sorted_findings ASSIGNING FIELD-SYMBOL(<ls_sorted_finding>).

      READ TABLE i_t_findings ASSIGNING FIELD-SYMBOL(<ls_finding>) INDEX <ls_sorted_finding>-index.

      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      IF <ls_sorted_finding>-severity <> ls_previous-severity.

        r_text = r_text && l_newline && SWITCH string( <ls_sorted_finding>-severity
                                                       WHEN mc_severity_error THEN `ERRORS`
                                                       WHEN mc_severity_warn  THEN `WARNINGS`
                                                       ELSE `OTHER MESSAGES` ) && l_newline.

      ENDIF.

      IF <ls_sorted_finding>-severity <> ls_previous-severity
        OR <ls_sorted_finding>-objtype <> ls_previous-objtype
        OR <ls_sorted_finding>-objname <> ls_previous-objname.

        r_text = |{ r_text }{ l_newline }{ <ls_finding>-objtype } { <ls_finding>-objname } (responsible: { <ls_finding>-ciuser }){ l_newline }|.

      ENDIF.

      ls_previous = <ls_sorted_finding>.

      CLEAR l_description.

      "Both tables have the same order
      READ TABLE i_t_findings_extension ASSIGNING FIELD-SYMBOL(<ls_extension>) INDEX <ls_sorted_finding>-index.

      IF sy-subrc = 0.
        l_description = condense( concat_lines_of( table = <ls_extension>-description_lines sep = ` ` ) ).
      ENDIF.

      r_text = |{ r_text } - { me->_get_position_text( <ls_finding> ) }: { l_description } [{ <ls_finding>-test } { <ls_finding>-code }]{ l_newline }|.

      DATA(l_source_line) = me->_get_source_line( i_s_finding = <ls_finding>
                                                  i_date      = i_date
                                                  i_time      = i_time ).

      IF l_source_line IS NOT INITIAL.
        r_text = |{ r_text }   Source: { l_source_line }{ l_newline }|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_failures_text.

    DATA(l_newline) = cl_abap_char_utilities=>newline.

    r_text = |{ l_newline }WARNING: Some checks could not be executed, the result is incomplete:{ l_newline }|.

    SELECT DISTINCT obj_type, obj_name, failure_sub_type
      FROM satc_ac_resultp
      WHERE display_id = @i_display_id
      ORDER BY obj_type, obj_name, failure_sub_type
      INTO TABLE @DATA(lt_failures).

    LOOP AT lt_failures ASSIGNING FIELD-SYMBOL(<ls_failure>).

      IF sy-tabix > mc_max_failures.
        r_text = |{ r_text } - ({ lines( lt_failures ) - mc_max_failures } more are not listed){ l_newline }|.
        EXIT.
      ENDIF.

      r_text = |{ r_text } - { <ls_failure>-obj_type } { <ls_failure>-obj_name }: { <ls_failure>-failure_sub_type }{ l_newline }|.

    ENDLOOP.

  ENDMETHOD.

  METHOD _get_position_text.

    DATA: l_include    TYPE progname,
          l_method_key TYPE seocpdkey.

    l_include = i_s_finding-sobjname.

    IF l_include IS INITIAL.
      r_position_text = |Line { CONV i( i_s_finding-line ) }|.
      RETURN.
    ENDIF.

    IF i_s_finding-objtype = 'CLAS'.

      cl_oo_classname_service=>get_method_by_include(
        EXPORTING
          incname             = l_include
        RECEIVING
          mtdkey              = l_method_key
        EXCEPTIONS
          class_not_existing  = 1
          method_not_existing = 2
          OTHERS              = 3 ).

      IF sy-subrc = 0 AND l_method_key-cpdname IS NOT INITIAL.

        "The line number counts from the METHOD statement, not from the beginning of the class
        r_position_text = |Method { l_method_key-cpdname }, line { CONV i( i_s_finding-line ) } of the method|.

        RETURN.

      ENDIF.

      r_position_text = SWITCH #( l_include+30(10)
                                  WHEN 'CU'    THEN `Public section`
                                  WHEN 'CO'    THEN `Protected section`
                                  WHEN 'CI'    THEN `Private section`
                                  WHEN 'CCDEF' THEN `Local definitions`
                                  WHEN 'CCIMP' THEN `Local implementations`
                                  WHEN 'CCMAC' THEN `Macros`
                                  WHEN 'CCAU'  THEN `Test classes` ).

    ENDIF.

    IF r_position_text IS INITIAL.
      r_position_text = |{ i_s_finding-sobjtype } { l_include }|.
    ENDIF.

    r_position_text = |{ r_position_text }, line { CONV i( i_s_finding-line ) }|.

  ENDMETHOD.

  METHOD _get_source_line.

    DATA l_line TYPE i.

    l_line = i_s_finding-line.

    IF l_line = 0 OR i_s_finding-sobjname IS INITIAL.
      RETURN.
    ENDIF.

    IF i_s_finding-sobjtype <> 'PROG' AND i_s_finding-sobjtype <> 'INCL' AND i_s_finding-sobjtype <> 'REPS'.
      RETURN.
    ENDIF.

    IF i_s_finding-sobjname <> _source_include.

      _source_include = i_s_finding-sobjname.

      CLEAR _t_source.

      SELECT SINGLE udat, utime
        FROM reposrc
        WHERE progname = @_source_include
          AND r3state  = 'A'
        INTO @DATA(ls_changed).

      "If the source code was changed after the check, the line number may be wrong
      IF sy-subrc = 0 AND ( ls_changed-udat < i_date OR ( ls_changed-udat = i_date AND ls_changed-utime <= i_time ) ).
        READ REPORT _source_include INTO _t_source STATE 'A'.
      ENDIF.

    ENDIF.

    READ TABLE _t_source ASSIGNING FIELD-SYMBOL(<l_source>) INDEX l_line.

    IF sy-subrc = 0.
      r_source_line = condense( <l_source> ).
    ENDIF.

  ENDMETHOD.

  METHOD _convert_timestamp.

    DATA: l_now       TYPE timestamp,
          l_now_local TYPE timestamp,
          l_timestamp TYPE timestamp,
          l_offset    TYPE i.

    CLEAR: e_date, e_time.

    "The time zone in the customizing can differ from the clock of the system (sy-uzeit), which is also used
    "for the change time of the source code. Therefore the offset is calculated, rounded to 15 minutes
    GET TIME.
    GET TIME STAMP FIELD l_now.

    CONVERT DATE sy-datum TIME sy-uzeit INTO TIME STAMP l_now_local TIME ZONE 'UTC'.

    l_offset = cl_abap_tstmp=>subtract( tstmp1 = l_now_local
                                        tstmp2 = l_now ).

    l_offset = ( ( l_offset + 450 ) DIV 900 ) * 900.

    l_timestamp = cl_abap_tstmp=>move_to_short( cl_abap_tstmp=>add( tstmp = i_timestamp
                                                                    secs  = l_offset ) ).

    CONVERT TIME STAMP l_timestamp TIME ZONE 'UTC' INTO DATE e_date TIME e_time.

  ENDMETHOD.

ENDCLASS.

