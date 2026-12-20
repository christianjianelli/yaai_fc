CLASS ycl_aai_fc_ddic_tools_util DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    METHODS determine_data_type
      IMPORTING
        i_data_type TYPE csequence
      EXPORTING
        e_data_type TYPE datatype_d
        e_error     TYPE string.

    METHODS get_built_in_types_supported
      RETURNING VALUE(r_response) TYPE string.

    METHODS get_built_in_types_response
      RETURNING VALUE(r_response) TYPE string.

    "Errors and warnings of the last activation of a dictionary object, e.g. TABL or TTYP
    METHODS get_activation_log
      IMPORTING
                i_object          TYPE csequence
                i_object_name     TYPE csequence
      RETURNING VALUE(r_messages) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ycl_aai_fc_ddic_tools_util IMPLEMENTATION.

  METHOD get_built_in_types_supported.
    r_response = me->get_built_in_types_response( ).
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }The types: CHAR, NUMC, RAW and SSTRING require a length.|.
    r_response = |{ r_response }{ cl_abap_char_utilities=>newline }The types: DEC, DECFLOAT, D16D, QUAN and CURR require a length and decimals, where decimals can be zero.|.
  ENDMETHOD.

  METHOD get_built_in_types_response.
    r_response = 'The ABAP built-in types supported are: CHAR, STRING (STRG), SSTRING (SSTR), RAW, RAWSTRING (RSTR), INT1, INT2, INT4, INT8, DEC, DECFLOAT (D16D), NUMC, DATS, TIMS, QUAN, UNIT, CURR, CUKY, FLTP, LANG, CLNT.'.
  ENDMETHOD.

  METHOD determine_data_type.

    CLEAR: e_data_type,
           e_error.

    DATA(l_data_type) = condense( to_upper( i_data_type ) ).

    CASE l_data_type.

      WHEN 'CHAR' OR
           'STRG' OR
           'RAW'  OR
           'RSTR' OR
           'SSTR' OR
           'INT1' OR
           'INT2' OR
           'INT4' OR
           'INT8' OR
           'DEC'  OR
           'D16D' OR
           'NUMC' OR
           'QUAN' OR
           'UNIT' OR
           'CURR' OR
           'CUKY' OR
           'DATS' OR
           'TIMS' OR
           'FLTP' OR
           'LANG' OR
           'CLNT'.

        e_data_type = l_data_type.

      WHEN 'STRING'.

        e_data_type = 'STRG'.

      WHEN 'RAWSTRING'.

        e_data_type = 'RSTR'.

      WHEN 'SSTRING'.

        e_data_type = 'SSTR'.

      WHEN 'DECFLOAT'.

        e_data_type = 'D16D'.

      WHEN OTHERS.

        e_error = me->get_built_in_types_supported( ).

        e_error = 'The data type ' && l_data_type && ' is not supported. ' && cl_abap_char_utilities=>newline && e_error.

        RETURN.

    ENDCASE.

  ENDMETHOD.

  METHOD get_activation_log.

    DATA lt_lines TYPE STANDARD TABLE OF trlog.

    DATA l_log_name TYPE ddprh-protname.

    CLEAR r_messages.

    l_log_name = |ACT{ i_object }{ replace( val = i_object_name sub = '/' with = '-' occ = 0 ) }|.

    CALL FUNCTION 'TR_READ_LOG'
      EXPORTING
        iv_log_type   = 'DB'
        iv_logname_db = l_log_name
      TABLES
        et_lines      = lt_lines
      EXCEPTIONS
        invalid_input = 1
        access_error  = 2
        OTHERS        = 3.

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    LOOP AT lt_lines ASSIGNING FIELD-SYMBOL(<ls_line>)
      WHERE severity = 'A' OR severity = 'E' OR severity = 'W'.

      IF r_messages IS NOT INITIAL.
        r_messages = |{ r_messages }{ cl_abap_char_utilities=>newline }|.
      ENDIF.

      r_messages = |{ r_messages }{ COND string( WHEN <ls_line>-severity = 'W' THEN `Warning: ` ELSE `Error: ` ) }{ condense( <ls_line>-line ) }|.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
